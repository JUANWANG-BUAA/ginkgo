//! Private application-support storage; hashed account namespace, atomic replacement.
use crate::{
    features::tasks::{self, Document, Task},
    AppError,
};
use sha1::{Digest, Sha1};
use std::{
    io::{Read, Write},
    path::{Path, PathBuf},
    sync::Mutex,
};

/// Upper bound on a single account's local task document (2 MiB).
pub(crate) const MAX_TASKS_FILE_BYTES: u64 = 2 * 1024 * 1024;

static STORAGE: Mutex<()> = Mutex::new(());

fn path(root: &Path, account: &str) -> PathBuf {
    root.join(format!("tasks-{:x}.json", Sha1::digest(account.as_bytes())))
}

pub fn transact(
    root: &Path,
    account: &str,
    change: impl FnOnce(&mut Vec<Task>) -> Result<(), AppError>,
) -> Result<Vec<Task>, AppError> {
    if !root.is_absolute() || account.trim().is_empty() {
        return Err(AppError::invalid());
    }
    let _lock = STORAGE.lock().map_err(|_| AppError::unavailable())?;
    std::fs::create_dir_all(root).map_err(|_| AppError::unavailable())?;
    let file = path(root, account);
    let mut tasks = match std::fs::symlink_metadata(&file) {
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => Vec::new(),
        Err(_) => return Err(AppError::unavailable()),
        Ok(meta) => {
            if meta.file_type().is_symlink() || !meta.is_file() {
                return Err(AppError::unavailable());
            }
            if meta.len() > MAX_TASKS_FILE_BYTES {
                return Err(AppError::changed());
            }
            let mut bytes = Vec::with_capacity(meta.len() as usize);
            std::fs::File::open(&file)
                .and_then(|f| f.take(MAX_TASKS_FILE_BYTES + 1).read_to_end(&mut bytes))
                .map_err(|_| AppError::unavailable())?;
            if (bytes.len() as u64) > MAX_TASKS_FILE_BYTES {
                return Err(AppError::changed());
            }
            tasks::parse_bytes(&bytes)?
        }
    };
    let previous = tasks.clone();
    change(&mut tasks)?;
    if tasks != previous {
        let bytes = serde_json::to_vec(&Document {
            // Valid v1 documents migrate only after a successful local change.
            version: 2,
            tasks: tasks.clone(),
        })
        .map_err(|_| AppError::changed())?;
        if (bytes.len() as u64) > MAX_TASKS_FILE_BYTES {
            return Err(AppError::invalid());
        }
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
    tasks.sort_by(|a, b| {
        a.completed
            .cmp(&b.completed)
            .then_with(|| tasks::compare_due(&a.due, &b.due))
            .then(a.id.cmp(&b.id))
    });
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
    fn rejects_relative_root_and_blank_account() {
        let dir = TempDir::new();
        assert_eq!(
            transact(Path::new("relative/tasks"), "synthetic-a", |_| Ok(())),
            Err(AppError::invalid())
        );
        assert_eq!(
            transact(Path::new(""), "synthetic-a", |_| Ok(())),
            Err(AppError::invalid())
        );
        assert_eq!(transact(&dir.0, "", |_| Ok(())), Err(AppError::invalid()));
        assert_eq!(
            transact(&dir.0, "   \t\n ", |_| Ok(())),
            Err(AppError::invalid())
        );
    }

    #[test]
    fn rejects_oversized_task_file_without_overwriting() {
        let dir = TempDir::new();
        let file = path(&dir.0, "synthetic-a");
        let payload = vec![b' '; (MAX_TASKS_FILE_BYTES + 1) as usize];
        std::fs::write(&file, &payload).expect("write oversized file");
        assert_eq!(
            transact(&dir.0, "synthetic-a", |tasks| {
                tasks.push(Task {
                    id: "1".into(),
                    title: "should not write".into(),
                    due: String::new(),
                    completed: false,
                    source: None,
                });
                Ok(())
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
        assert_eq!(
            transact(&dir.0, "synthetic-a", |_| Ok(())),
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
                Ok(())
            }),
            Err(AppError::unavailable())
        );
        assert_eq!(std::fs::read(&target).expect("target untouched"), original);
        assert!(!file.exists());
    }
}
