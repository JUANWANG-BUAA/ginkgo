//! Separate, unprivileged desktop installer. Built by the release scripts with
//! rustc; no HTTP client, school credentials or dependency on the Flutter DLL.
#![cfg_attr(
    all(target_os = "windows", not(update_test_console)),
    windows_subsystem = "windows"
)]
mod transaction;
use std::{
    env, fs,
    io::{self, Error},
    path::{Path, PathBuf},
    process::Command,
    thread,
    time::Duration,
};

fn require(condition: bool) -> io::Result<()> {
    if condition {
        Ok(())
    } else {
        Err(Error::other("update precondition failed"))
    }
}
fn run(cmd: &mut Command) -> io::Result<()> {
    require(cmd.status()?.success())
}

fn main() {
    if let Err(error) = update() {
        eprintln!("Update failed: {error}");
        std::process::exit(1);
    }
}
fn update() -> io::Result<()> {
    let args: Vec<_> = env::args_os().skip(1).collect();
    require(args.len() == 6)?;
    let app = PathBuf::from(&args[0]);
    let package = PathBuf::from(&args[1]);
    let text = |n: usize| {
        args[n]
            .to_str()
            .ok_or_else(|| Error::other("invalid argument"))
    };
    let (hash, version, token) = (text(2)?, text(3)?, text(4)?);
    let pid: u32 = text(5)?.parse().map_err(Error::other)?;
    require(pid > 1 && token.len() == 32 && token.bytes().all(|b| b.is_ascii_hexdigit()))?;
    require(hash.len() == 64 && hash.bytes().all(|b| b.is_ascii_hexdigit()))?;
    require(
        !version.is_empty()
            && version
                .bytes()
                .all(|b| b.is_ascii_alphanumeric() || b".-".contains(&b)),
    )?;
    let ext = package.extension().and_then(|v| v.to_str()).unwrap_or("");
    require(
        app.is_absolute()
            && package.is_absolute()
            && package.file_stem() == Some(hash.as_ref())
            && !package.is_symlink()
            && !app.is_symlink(),
    )?;
    let cache = package
        .parent()
        .ok_or_else(|| Error::other("missing cache"))?;
    require(cache.ends_with("updates"))?;
    let signal = cache.join(format!("ready-{token}"));
    let health = cache.join(format!("healthy-{token}"));
    require(!signal.try_exists()? && !health.try_exists()?)?;
    let mac = cfg!(target_os = "macos");
    let setup = ext == "exe";
    let root = if mac {
        app.parent()
            .ok_or_else(|| Error::other("missing app folder"))?
    } else {
        app.as_path()
    };
    let exe = if mac {
        app.join("Contents/MacOS/Ginkgo")
    } else {
        app.join("ginkgo_mirror.exe")
    };
    let stage = root.join(format!(".ginkgo-stage-{token}"));
    let backup = root.join(format!(".ginkgo-backup-{token}"));
    let lock = fs::File::options()
        .write(true)
        .create(true)
        .truncate(false)
        .open(cache.join("installer.lock"))?;
    if lock.try_lock().is_err() {
        fs::write(signal, "failed")?;
        return Err(Error::other("another installation is running"));
    }
    let mut cleanup = None;
    let prepare = (|| {
        require(exe.is_file() && !exe.is_symlink())?;
        require(if mac {
            ext == "dmg" && app.ends_with("Ginkgo.app") && env::current_exe()?.starts_with(&app)
        } else {
            cfg!(windows)
                && matches!(ext, "zip" | "exe")
                && root.join("ginkgo_flutter_bridge.dll").is_file()
                && root.join("data/app.so").is_file()
                && setup == root.join("unins000.exe").is_file()
        })?;
        verify(&package, hash, mac)?;
        fs::create_dir(&stage)?;
        cleanup = Some(Cleanup(stage.clone()));
        if mac {
            prepare_mac(&package, &stage)?;
        } else if !setup {
            run(powershell()?.env("GINKGO_SOURCE",&package).env("GINKGO_DEST",&stage)
                .arg("$ErrorActionPreference='Stop'; Expand-Archive -LiteralPath $env:GINKGO_SOURCE -DestinationPath $env:GINKGO_DEST -Force"))?;
            require(
                stage.join("ginkgo_mirror.exe").is_file() && stage.join("data/app.so").is_file(),
            )?;
        }
        if mac {
            Ok(vec!["Ginkgo.app".into()])
        } else {
            windows_files(root, &stage, setup)
        }
    })();
    let managed = match prepare {
        Ok(names) => names,
        Err(error) => {
            let _ = fs::write(
                signal,
                if error.kind() == io::ErrorKind::PermissionDenied {
                    "notWritable"
                } else {
                    "failed"
                },
            );
            return Err(error);
        }
    };
    fs::write(&signal, "ok")?;
    if mac {
        for _ in 0..150 {
            if !Command::new("/bin/kill")
                .args(["-0", &pid.to_string()])
                .output()?
                .status
                .success()
            {
                break;
            }
            thread::sleep(Duration::from_millis(200));
        }
        require(
            !Command::new("/bin/kill")
                .args(["-0", &pid.to_string()])
                .output()?
                .status
                .success(),
        )?;
    } else {
        // The parent can already be gone before PowerShell starts. An
        // unmatched Get-Process sets $? to false even with SilentlyContinue,
        // making powershell.exe -Command report a failed handoff.
        let status = powershell()?
            .env("GINKGO_PARENT", pid.to_string())
            .arg(
                r#"
                $ErrorActionPreference = 'Stop'
                try {
                    $parent = [System.Diagnostics.Process]::GetProcessById([int]$env:GINKGO_PARENT)
                    if (-not $parent.WaitForExit(30000)) { exit 1 }
                } catch [System.ArgumentException] {
                    # GetProcessById throws for an already exited PID.
                    exit 0
                }
                exit 0
            "#,
            )
            .status()?;
        if !status.success() {
            return Err(Error::other("could not confirm parent exit"));
        }
    }
    let outcome = transaction::replace(
        root,
        &backup,
        &managed,
        || {
            if setup {
                verify(&package, hash, false)?;
                run(Command::new(&package)
                    .args([
                        "/VERYSILENT",
                        "/SUPPRESSMSGBOXES",
                        "/NORESTART",
                        "/NOCLOSEAPPLICATIONS",
                        "/SP-",
                    ])
                    .arg(format!("/DIR={}", root.display())))?;
            } else {
                for item in &managed {
                    let file = stage.join(item);
                    if file.try_exists()? {
                        fs::rename(file, root.join(item))?;
                    }
                }
            }
            Ok(())
        },
        || launch_checked(&exe, root, token, &health, version),
    );
    if outcome.is_err() && !backup.exists() && exe.is_file() {
        Command::new(&exe)
            .current_dir(root)
            .env("GINKGO_UPDATE_RESTORED", "1")
            .spawn()?;
    }
    outcome
}

fn launch_checked(
    exe: &Path,
    root: &Path,
    token: &str,
    health: &Path,
    version: &str,
) -> io::Result<()> {
    let mut child = Command::new(exe)
        .current_dir(root)
        .env("GINKGO_UPDATE_TOKEN", token)
        .spawn()?;
    for _ in 0..240 {
        if child.try_wait()?.is_some() {
            return Err(Error::other("exited before startup"));
        }
        if fs::read_to_string(health).as_deref().ok() == Some(version) {
            let _ = fs::remove_file(health);
            return Ok(());
        }
        thread::sleep(Duration::from_millis(250));
    }
    child.kill()?;
    child.wait()?;
    Err(Error::other("startup timeout"))
}

struct Cleanup(PathBuf);
impl Drop for Cleanup {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.0);
    }
}

fn powershell() -> io::Result<Command> {
    let win = env::var_os("SystemRoot").ok_or_else(|| Error::other("SystemRoot"))?;
    let mut cmd =
        Command::new(PathBuf::from(win).join("System32/WindowsPowerShell/v1.0/powershell.exe"));
    cmd.args(["-NoProfile", "-NonInteractive", "-Command"]);
    Ok(cmd)
}
fn verify(file: &Path, hash: &str, mac: bool) -> io::Result<()> {
    let out = if mac {
        Command::new("/usr/bin/shasum")
            .args(["-a", "256"])
            .arg(file)
            .output()?
    } else {
        powershell()?
            .env("GINKGO_SOURCE", file)
            .arg("(Get-FileHash -Algorithm SHA256 -LiteralPath $env:GINKGO_SOURCE).Hash")
            .output()?
    };
    require(
        out.status.success()
            && String::from_utf8_lossy(&out.stdout)
                .split_whitespace()
                .next()
                .is_some_and(|v| v.eq_ignore_ascii_case(hash)),
    )
}

fn prepare_mac(package: &Path, stage: &Path) -> io::Result<()> {
    let mount = stage.join("image");
    fs::create_dir(&mount)?;
    run(Command::new("/usr/bin/hdiutil")
        .arg("attach")
        .arg(package)
        .args(["-readonly", "-nobrowse", "-noautoopen", "-mountpoint"])
        .arg(&mount))?;
    let bundle = stage.join("Ginkgo.app");
    let result = run(Command::new("/usr/bin/ditto")
        .arg(mount.join("Ginkgo.app"))
        .arg(&bundle));
    run(Command::new("/usr/bin/hdiutil").arg("detach").arg(&mount))?;
    result?;
    require(!bundle.is_symlink() && bundle.join("Contents/MacOS/Ginkgo").is_file())?;
    run(Command::new("/usr/bin/codesign")
        .args([
            "--verify",
            "--strict",
            "--deep",
            "-R=identifier \"cn.edu.buaa.ginkgo.mirror\"",
        ])
        .arg(bundle))
}

fn windows_files(root: &Path, stage: &Path, setup: bool) -> io::Result<Vec<String>> {
    let mut names = vec![
        "ginkgo_mirror.exe".to_string(),
        "ginkgo_updater.exe".into(),
        "data".into(),
        "LICENSE".into(),
    ];
    if setup {
        names.extend(["unins000.exe".into(), "unins000.dat".into()]);
    }
    // Don't move arbitrary DLLs from a directory the user selected. All
    // current Windows bundles have exactly these runtime components.
    for dll in [
        "flutter_windows.dll",
        "ginkgo_flutter_bridge.dll",
        "file_selector_windows_plugin.dll",
        "url_launcher_windows_plugin.dll",
    ] {
        names.push(dll.to_string());
    }
    require(root.join("data/app.so").is_file())?;
    if !setup {
        for item in fs::read_dir(stage)? {
            let item = item?;
            let name = item
                .file_name()
                .into_string()
                .map_err(|_| Error::other("invalid filename"))?;
            require(!item.file_type()?.is_symlink() && names.contains(&name))?;
        }
        for name in &names {
            require(stage.join(name).exists())?;
        }
    }
    Ok(names)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[cfg(unix)]
    #[test]
    fn actual_process_exit_and_wrong_receipt_restore_the_old_executable() {
        use std::os::unix::fs::PermissionsExt;
        for (test, script) in [
            ("crash", "exit 2"),
            ("wrong", "printf wrong > receipt; sleep 0.4; exit 1"),
            (
                "ok",
                "test \"$GINKGO_UPDATE_TOKEN\" = nonce && printf v2 > receipt; sleep 0.8",
            ),
        ] {
            let root =
                env::temp_dir().join(format!("ginkgo-process-{}-{test}", std::process::id()));
            fs::create_dir(&root).unwrap();
            let binary = root.join("probe");
            fs::write(&binary, b"original").unwrap();
            let result = transaction::replace(
                &root,
                &root.join("backup"),
                &["probe".into()],
                || {
                    fs::write(&binary, format!("#!/bin/sh\n{script}\n"))?;
                    fs::set_permissions(&binary, fs::Permissions::from_mode(0o700))
                },
                || launch_checked(&binary, &root, "nonce", &root.join("receipt"), "v2"),
            );
            assert_eq!(result.is_ok(), test == "ok");
            assert_eq!(fs::read(&binary).unwrap() == b"original", test != "ok");
            fs::remove_dir_all(root).unwrap();
        }
    }

    #[test]
    fn installation_leaves_unrelated_files_in_place() {
        let base = env::temp_dir().join(format!("ginkgo-windows-{}", std::process::id()));
        fs::create_dir_all(base.join("data")).unwrap();
        fs::write(base.join("data/app.so"), "old").unwrap();
        fs::write(base.join("personal.dll"), "user file").unwrap();
        let stage = base.join("stage");
        fs::create_dir(&stage).unwrap();
        let setup = windows_files(&base, &stage, true).unwrap();
        assert!(!setup.contains(&"personal.dll".to_string()));
        assert!(windows_files(&base, &stage, false).is_err());
        for name in setup.iter().filter(|name| !name.starts_with("unins")) {
            fs::write(stage.join(name), "new").unwrap();
        }
        assert!(windows_files(&base, &stage, false).is_ok());
        fs::write(stage.join("other.exe"), "unknown").unwrap();
        assert!(windows_files(&base, &stage, false).is_err());
        fs::remove_dir_all(base).unwrap();
    }
}
