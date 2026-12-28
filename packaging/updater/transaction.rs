//! A replacement never edits the running bundle in place. A failed restore
//! retains the backup directory rather than deleting the last known good copy.
use std::{fs, io, path::Path};

pub fn replace(
    root: &Path,
    backup: &Path,
    managed: &[String],
    install: impl FnOnce() -> io::Result<()>,
    health: impl FnOnce() -> io::Result<()>,
) -> io::Result<()> {
    fs::create_dir(backup)?;
    let mut saved = Vec::new();
    let mut staged = false;
    let attempt = (|| {
        for item in managed {
            let source = root.join(item);
            if source.try_exists()? {
                if fs::symlink_metadata(&source)?.is_symlink() {
                    return Err(io::Error::other("unexpected link"));
                }
                fs::rename(&source, backup.join(item))?;
                saved.push(item);
            }
        }
        staged = true;
        install()?;
        health()
    })();
    if let Err(error) = attempt {
        // Never delete unowned content. Move failed new files aside so a
        // partial failure is recoverable even if another process locks a DLL.
        let failed = backup.join("failed");
        if staged {
            fs::create_dir(&failed)?;
            for item in managed {
                let new = root.join(item);
                if new.try_exists()? {
                    fs::rename(&new, failed.join(item))?;
                }
            }
        }
        for item in saved.iter().rev() {
            fs::rename(backup.join(item), root.join(item))?;
        }
        let _ = fs::remove_dir_all(backup);
        return Err(error);
    }
    let _ = fs::remove_dir_all(backup);
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    fn scenario(mode: &str) {
        let root = std::env::temp_dir().join(format!("ginkgo-swap-{}-{mode}", std::process::id()));
        fs::create_dir(&root).unwrap();
        let backup = root.join("backup");
        let old = root.join("Ginkgo.app");
        fs::create_dir(&old).unwrap();
        fs::write(old.join("binary"), "v1").unwrap();
        fs::write(root.join("personal"), "not owned").unwrap();
        let result = replace(
            &root,
            &backup,
            &["Ginkgo.app".into(), "new.dll".into()],
            || {
                fs::create_dir(&old)?;
                fs::write(root.join("new.dll"), "new")?;
                if mode == "install" {
                    return Err(io::Error::other("disk full"));
                }
                fs::write(old.join("binary"), "v2")
            },
            || {
                if mode == "launch" {
                    Err(io::Error::other("no first frame"))
                } else {
                    Ok(())
                }
            },
        );
        assert_eq!(result.is_ok(), mode == "ok");
        assert_eq!(
            fs::read_to_string(old.join("binary")).unwrap(),
            if mode == "ok" { "v2" } else { "v1" }
        );
        assert_eq!(root.join("new.dll").exists(), mode == "ok");
        assert_eq!(
            fs::read_to_string(root.join("personal")).unwrap(),
            "not owned"
        );
        assert!(!backup.exists());
        fs::remove_dir_all(root).unwrap();
    }
    #[test]
    fn successful_first_frame_commits() {
        scenario("ok")
    }
    #[test]
    fn failed_install_rolls_back_partial_files() {
        scenario("install")
    }
    #[test]
    fn failed_launch_rolls_back_installed_bundle() {
        scenario("launch")
    }
    #[test]
    fn partial_backup_does_not_erase_unsaved_files() {
        let root = std::env::temp_dir().join(format!("ginkgo-partial-{}", std::process::id()));
        fs::create_dir(&root).unwrap();
        fs::write(root.join("a"), "old").unwrap();
        fs::write(root.join("b"), "old").unwrap();
        let outcome = replace(
            &root,
            &root.join("backup"),
            &["a".into(), "b".into(), "b".repeat(350)],
            || unreachable!(),
            || unreachable!(),
        );
        assert!(outcome.is_err());
        for file in ["a", "b"] {
            assert_eq!(fs::read_to_string(root.join(file)).unwrap(), "old");
        }
        fs::remove_dir_all(root).unwrap();
    }
}
