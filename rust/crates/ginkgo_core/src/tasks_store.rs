//! Private application-support storage; hashed account namespace, atomic replacement.
use crate::{
    features::tasks::{self, Document, Task},
    AppError,
};
use sha1::{Digest, Sha1};
use std::{
    io::{Read, Write},
    path::{Path, PathBuf},
    sync::{Arc, Mutex, OnceLock, Weak},
};

/// Upper bound on a single account's local task document (2 MiB).
pub(crate) const MAX_TASKS_FILE_BYTES: u64 = 2 * 1024 * 1024;

// One joinable read at most. The weak reference never retains a task or
// file buffer after its callers finish. A mutation always breaks the batch.
type ReadSlot = Option<(PathBuf, Weak<PendingRead>)>;
static STORAGE: Mutex<ReadSlot> = Mutex::new(None);

struct PendingRead {
    bytes: Vec<u8>,
    result: OnceLock<Mutex<Result<Vec<Task>, AppError>>>,
}

impl PendingRead {
    fn finish(self: Arc<Self>) -> Result<Vec<Task>, AppError> {
        self.result.get_or_init(|| {
            let mut tasks = tasks::parse_bytes(&self.bytes);
            if let Ok(rows) = &mut tasks {
                tasks::sort_for_display(rows);
            }
            Mutex::new(tasks)
        });
        // The bridge needs owned rows. A solo reader moves them. When several
        // readers join, serialize their copies to limit peak allocation.
        match Arc::try_unwrap(self) {
            Ok(read) => read
                .result
                .into_inner()
                .ok_or_else(AppError::unavailable)?
                .into_inner()
                .map_err(|_| AppError::unavailable())?,
            Err(read) => read
                .result
                .get()
                .ok_or_else(AppError::unavailable)?
                .lock()
                .map_err(|_| AppError::unavailable())?
                .clone(),
        }
    }
}

fn path(root: &Path, account: &str) -> PathBuf {
    root.join(format!("tasks-{:x}.json", Sha1::digest(account.as_bytes())))
}

fn checked_path(root: &Path, account: &str) -> Result<PathBuf, AppError> {
    if !root.is_absolute() || account.trim().is_empty() {
        return Err(AppError::invalid());
    }
    Ok(path(root, account))
}

// Call with STORAGE held. A missing document is different from an empty,
// corrupted file. Close the handle before allowing another atomic replacement.
fn read_bytes(file: &Path) -> Result<Option<Vec<u8>>, AppError> {
    match std::fs::symlink_metadata(file) {
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => Ok(None),
        Err(_) => Err(AppError::unavailable()),
        Ok(meta) => {
            if meta.file_type().is_symlink() || !meta.is_file() {
                return Err(AppError::unavailable());
            }
            if meta.len() > MAX_TASKS_FILE_BYTES {
                return Err(AppError::changed());
            }
            let mut bytes = Vec::with_capacity(meta.len() as usize);
            std::fs::File::open(file)
                .and_then(|f| f.take(MAX_TASKS_FILE_BYTES + 1).read_to_end(&mut bytes))
                .map_err(|_| AppError::unavailable())?;
            if (bytes.len() as u64) > MAX_TASKS_FILE_BYTES {
                return Err(AppError::changed());
            }
            Ok(Some(bytes))
        }
    }
}

// No completed snapshot is reused, even if another caller still owns it.
fn begin_read(file: PathBuf, slot: &mut ReadSlot) -> Result<Option<Arc<PendingRead>>, AppError> {
    if let Some((current, pending)) = slot.as_ref()
        && current == &file
        && let Some(read) = pending.upgrade()
        && read.result.get().is_none()
    {
        return Ok(Some(read));
    }
    let Some(bytes) = read_bytes(&file)? else {
        return Ok(None);
    };
    let read = Arc::new(PendingRead {
        bytes,
        result: OnceLock::new(),
    });
    *slot = Some((file, Arc::downgrade(&read)));
    Ok(Some(read))
}

pub(super) fn load(root: &Path, account: &str) -> Result<Vec<Task>, AppError> {
    let file = checked_path(root, account)?;
    let pending = {
        let mut slot = STORAGE.lock().map_err(|_| AppError::unavailable())?;
        begin_read(file, &mut slot)?
    };
    match pending {
        Some(read) => read.finish(),
        None => Ok(Vec::new()),
    }
}

/// Keep the entire read-modify-replace sequence exclusive, including validation.
/// No-ops must not create storage, migrate legacy files, or copy the task list.
pub fn transact(
    root: &Path,
    account: &str,
    change: impl FnOnce(&mut Vec<Task>) -> Result<bool, AppError>,
) -> Result<Vec<Task>, AppError> {
    let file = checked_path(root, account)?;
    let mut lock = STORAGE.lock().map_err(|_| AppError::unavailable())?;
    *lock = None;
    let mut tasks = match read_bytes(&file)? {
        Some(bytes) => tasks::parse_bytes(&bytes)?,
        None => Vec::new(),
    };
    if change(&mut tasks)? {
        let document = Document { version: 2, tasks };
        let bytes = serde_json::to_vec(&document).map_err(|_| AppError::changed())?;
        tasks = document.tasks;
        if (bytes.len() as u64) > MAX_TASKS_FILE_BYTES {
            return Err(AppError::invalid());
        }
        std::fs::create_dir_all(root).map_err(|_| AppError::unavailable())?;
        let temporary = file.with_extension("tmp");
        match std::fs::symlink_metadata(&temporary) {
            Err(e) if e.kind() == std::io::ErrorKind::NotFound => {}
            Ok(meta) if meta.file_type().is_symlink() || !meta.is_file() => {
                return Err(AppError::unavailable());
            }
            Ok(_) => {
                std::fs::remove_file(&temporary).map_err(|_| AppError::unavailable())?;
            }
            Err(_) => return Err(AppError::unavailable()),
        }
        let mut options = std::fs::OpenOptions::new();
        options.write(true).create_new(true);
        #[cfg(unix)]
        {
            use std::os::unix::fs::OpenOptionsExt;
            options.mode(0o600);
        }
        let mut output = options
            .open(&temporary)
            .map_err(|_| AppError::unavailable())?;
        output
            .write_all(&bytes)
            .and_then(|_| output.sync_all())
            .map_err(|_| AppError::unavailable())?;
        // Close the temporary file handle before renaming so Windows does not
        // reject the rename with ERROR_SHARING_VIOLATION.
        drop(output);
        std::fs::rename(&temporary, &file).map_err(|_| AppError::unavailable())?;
    }
    drop(lock);
    tasks::sort_for_display(&mut tasks);
    Ok(tasks)
}

#[cfg(test)]
mod tests {
    use super::*;

    struct TempDir(PathBuf);
    impl TempDir {
        fn new() -> Self {
            let dir = std::env::temp_dir()
                .join(format!("ginkgo-tasks-store-{:x}", rand::random::<u64>()));
            std::fs::create_dir_all(&dir).expect("create temp dir");
            Self(dir)
        }
    }
    impl Drop for TempDir {
        fn drop(&mut self) {
            let _ = std::fs::remove_dir_all(&self.0);
        }
    }

    #[test]
    fn readers_only_join_unfinished_work_for_the_same_document() {
        let dir = TempDir::new();
        let file = path(&dir.0, "synthetic-a");
        std::fs::write(&file, br#"{"version":2,"tasks":[]}"#).unwrap();
        let mut slot = None;
        let first = begin_read(file.clone(), &mut slot).unwrap().unwrap();
        let joined = begin_read(file.clone(), &mut slot).unwrap().unwrap();
        assert!(Arc::ptr_eq(&first, &joined));
        assert!(begin_read(path(&dir.0, "synthetic-b"), &mut slot)
            .unwrap()
            .is_none());
        assert!(first.finish().unwrap().is_empty());
        std::fs::write(&file, b"broken").unwrap();
        let next = begin_read(file, &mut slot).unwrap().unwrap();
        assert!(!Arc::ptr_eq(&next, &joined));
        assert_eq!(next.finish(), Err(AppError::changed()));
        assert!(joined.finish().unwrap().is_empty());
    }

    #[test]
    fn a_write_separates_old_readers_from_the_next_snapshot() {
        let dir = TempDir::new();
        let account = "synthetic-a";
        let file = path(&dir.0, account);
        std::fs::write(&file, br#"{"version":1,"tasks":[]}"#).unwrap();
        let old = begin_read(file, &mut STORAGE.lock().unwrap())
            .unwrap()
            .unwrap();
        let updated = transact(&dir.0, account, |tasks| {
            tasks.push(Task {
                id: "task".into(),
                title: "after".into(),
                due: String::new(),
                completed: false,
                source: None,
            });
            Ok(true)
        })
        .unwrap();
        assert_eq!(load(&dir.0, account).unwrap(), updated);
        assert!(old.finish().unwrap().is_empty());
    }

    #[test]
    fn rejects_relative_root_and_blank_account() {
        let dir = TempDir::new();
        assert_eq!(
            transact(Path::new("relative/tasks"), "synthetic-a", |_| Ok(false)),
            Err(AppError::invalid())
        );
        assert_eq!(
            transact(Path::new(""), "synthetic-a", |_| Ok(false)),
            Err(AppError::invalid())
        );
        assert_eq!(
            transact(&dir.0, "", |_| Ok(false)),
            Err(AppError::invalid())
        );
        assert_eq!(
            transact(&dir.0, "   \t\n ", |_| Ok(false)),
            Err(AppError::invalid())
        );
    }

    #[test]
    fn rejects_oversized_task_file_without_overwriting() {
        let dir = TempDir::new();
        let file = path(&dir.0, "synthetic-a");
        let payload = vec![b' '; (MAX_TASKS_FILE_BYTES + 1) as usize];
        std::fs::write(&file, &payload).expect("write oversized file");
        assert_eq!(load(&dir.0, "synthetic-a"), Err(AppError::changed()));
        assert_eq!(
            transact(&dir.0, "synthetic-a", |tasks| {
                tasks.push(Task {
                    id: "1".into(),
                    title: "should not write".into(),
                    due: String::new(),
                    completed: false,
                    source: None,
                });
                Ok(true)
            }),
            Err(AppError::changed())
        );
        assert_eq!(
            std::fs::metadata(&file).expect("metadata").len(),
            MAX_TASKS_FILE_BYTES + 1
        );
    }

    #[cfg(unix)]
    #[test]
    fn rejects_symlinked_task_and_tmp_files_without_touching_targets() {
        let dir = TempDir::new();
        let target = dir.0.join("external-target.json");
        let original = br#"{"version":2,"tasks":[]}"#;
        std::fs::write(&target, original).expect("write target");

        let file = path(&dir.0, "synthetic-a");
        std::os::unix::fs::symlink(&target, &file).expect("symlink task file");
        assert_eq!(load(&dir.0, "synthetic-a"), Err(AppError::unavailable()));
        assert_eq!(
            transact(&dir.0, "synthetic-a", |_| Ok(false)),
            Err(AppError::unavailable())
        );
        assert_eq!(std::fs::read(&target).expect("target untouched"), original);
        std::fs::remove_file(&file).expect("remove task symlink");

        let tmp = file.with_extension("tmp");
        std::os::unix::fs::symlink(&target, &tmp).expect("symlink tmp file");
        assert_eq!(
            transact(&dir.0, "synthetic-a", |tasks| {
                tasks.push(Task {
                    id: "1".into(),
                    title: "do not follow tmp symlink".into(),
                    due: String::new(),
                    completed: false,
                    source: None,
                });
                Ok(true)
            }),
            Err(AppError::unavailable())
        );
        assert_eq!(std::fs::read(&target).expect("target untouched"), original);
        assert!(!file.exists());
    }
}
