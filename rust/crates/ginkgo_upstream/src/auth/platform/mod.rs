//! Platform credential-vault adapters.
//!
//! Android uses the Android Keystore through a small Kotlin bridge; Windows
//! uses Windows Credential Manager; macOS uses an app-sandboxed owner-only
//! (`0600`) encrypted local file vault (`AES-256-CFB + HMAC-SHA256`) so ad-hoc
//! local builds never trigger repeated system Keychain password prompts. Other
//! targets deliberately fail closed rather than falling back to a plaintext store.
#[cfg(not(any(target_os = "android", target_os = "windows", target_os = "macos")))]
use super::{CredentialSource, CredentialVault, Credentials};
use crate::AppError;

#[cfg(target_os = "android")]
mod android_vault;
#[cfg(any(target_os = "windows", target_os = "macos"))]
mod keyring_vault;

#[cfg(target_os = "android")]
pub use android_vault::{jni_on_load, AndroidVault as PlatformVault};
#[cfg(target_os = "windows")]
pub use keyring_vault::KeyringVault as PlatformVault;
#[cfg(target_os = "macos")]
pub use keyring_vault::MacosFileVault as PlatformVault;

#[cfg(not(any(target_os = "android", target_os = "windows", target_os = "macos")))]
pub use UnsupportedVault as PlatformVault;

/// Build the vault for the current platform. Android's JNI class handle is
/// installed during `JNI_OnLoad`; no per-call initialization is required.
pub fn platform_vault() -> Result<PlatformVault, AppError> {
    PlatformVault::new()
}

#[cfg(not(any(target_os = "android", target_os = "windows", target_os = "macos")))]
pub struct UnsupportedVault;

#[cfg(not(any(target_os = "android", target_os = "windows", target_os = "macos")))]
impl UnsupportedVault {
    fn new() -> Result<Self, AppError> {
        Err(AppError::credential_store())
    }
}

#[cfg(not(any(target_os = "android", target_os = "windows", target_os = "macos")))]
impl CredentialSource for UnsupportedVault {
    fn load(&self, _account: &str) -> Result<Option<Credentials>, AppError> {
        Err(AppError::credential_store())
    }
}

#[cfg(not(any(target_os = "android", target_os = "windows", target_os = "macos")))]
impl CredentialVault for UnsupportedVault {
    fn save(&self, _account: &str, _credentials: &Credentials) -> Result<(), AppError> {
        Err(AppError::credential_store())
    }

    fn delete(&self, _account: &str) -> Result<(), AppError> {
        Err(AppError::credential_store())
    }

    fn accounts(&self) -> Result<Vec<String>, AppError> {
        Err(AppError::credential_store())
    }

    fn save_session(&self, _session: &super::session::PersistedSession) -> Result<(), AppError> {
        Err(AppError::credential_store())
    }

    fn load_session(&self) -> Result<Option<super::session::PersistedSession>, AppError> {
        Err(AppError::credential_store())
    }

    fn delete_session(&self) -> Result<(), AppError> {
        Err(AppError::credential_store())
    }

    fn has_session(&self) -> Result<bool, AppError> {
        Err(AppError::credential_store())
    }

    fn supports_session_persistence(&self) -> bool {
        false
    }
}
