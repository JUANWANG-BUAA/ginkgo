//! Windows Credential Manager / macOS Keychain adapter.
//!
//! The credential blob is JSON; the account list is stored in a separate
//! keychain entry so restore can find a saved account without scanning or
//! persisting student IDs elsewhere.
use crate::{
    auth::{vault::sanitized, CredentialSource, CredentialVault, Credentials},
    AppError,
};
use keyring::{Entry, Error as KeyringError};
use std::sync::Mutex;

const SERVICE: &str = "cn.edu.buaa.ginkgo.mirror";
const INDEX: &str = "__ginkgo_accounts__";

/// Process-wide lock so multiple short-lived `KeyringVault` instances (e.g.
/// `ginkgo_runtime` cold checks + foreground `SchoolClient`) never race on
/// the shared `__ginkgo_accounts__` index entry.
static INDEX_LOCK: Mutex<()> = Mutex::new(());

pub struct KeyringVault;

impl KeyringVault {
    pub fn new() -> Result<Self, AppError> {
        Ok(Self)
    }

    fn validate_account(account: &str) -> Result<(), AppError> {
        if account.is_empty() || account == INDEX {
            return Err(AppError::invalid());
        }
        Ok(())
    }

    fn entry(account: &str) -> Result<Entry, AppError> {
        Self::validate_account(account)?;
        Entry::new(SERVICE, account).map_err(|_| AppError::credential_store())
    }

    fn index_entry() -> Result<Entry, AppError> {
        Entry::new(SERVICE, INDEX).map_err(|_| AppError::credential_store())
    }

    fn read_index_locked() -> Result<Vec<String>, AppError> {
        match Self::index_entry()?.get_password() {
            Ok(payload) => serde_json::from_str::<Vec<String>>(&payload)
                .map_err(|_| AppError::credential_store()),
            Err(KeyringError::NoEntry) => Ok(Vec::new()),
            Err(_) => Err(AppError::credential_store()),
        }
    }

    fn write_index_locked(accounts: &[String]) -> Result<(), AppError> {
        let payload = serde_json::to_string(accounts).map_err(|_| AppError::credential_store())?;
        Self::index_entry()?
            .set_password(&payload)
            .map_err(|_| AppError::credential_store())
    }
}

impl CredentialSource for KeyringVault {
    fn load(&self, account: &str) -> Result<Option<Credentials>, AppError> {
        let _guard = INDEX_LOCK
            .lock()
            .map_err(|_| AppError::credential_store())?;
        match Self::entry(account)?.get_password() {
            Ok(payload) => serde_json::from_str(&payload)
                .map(Some)
                .map_err(|_| AppError::credential_store()),
            Err(KeyringError::NoEntry) => Ok(None),
            Err(_) => Err(AppError::credential_store()),
        }
    }
}

impl CredentialVault for KeyringVault {
    fn supports_session_persistence(&self) -> bool {
        false
    }

    fn save(&self, account: &str, credentials: &Credentials) -> Result<(), AppError> {
        Self::validate_account(account)?;
        let payload = serde_json::to_string(&sanitized(credentials))
            .map_err(|_| AppError::credential_store())?;
        let _guard = INDEX_LOCK
            .lock()
            .map_err(|_| AppError::credential_store())?;
        // Read the index BEFORE writing the secret so a locked/corrupt index
        // cannot leave an orphaned password invisible to `accounts()` / logout.
        let mut accounts = Self::read_index_locked()?;
        let newly_added = !accounts.iter().any(|saved| saved == account);
        Self::entry(account)?
            .set_password(&payload)
            .map_err(|_| AppError::credential_store())?;
        if newly_added {
            accounts.push(account.to_owned());
            if let Err(error) = Self::write_index_locked(&accounts) {
                // Roll back the newly created entry so it is never orphaned.
                let _ = Self::entry(account).and_then(|entry| {
                    entry
                        .delete_credential()
                        .map_err(|_| AppError::credential_store())
                });
                return Err(error);
            }
        }
        Ok(())
    }

    fn delete(&self, account: &str) -> Result<(), AppError> {
        Self::validate_account(account)?;
        let _guard = INDEX_LOCK
            .lock()
            .map_err(|_| AppError::credential_store())?;
        match Self::entry(account)?.delete_credential() {
            Ok(()) | Err(KeyringError::NoEntry) => {}
            Err(_) => return Err(AppError::credential_store()),
        }
        let mut accounts = Self::read_index_locked()?;
        if accounts.iter().any(|saved| saved == account) {
            accounts.retain(|saved| saved != account);
            Self::write_index_locked(&accounts)?;
        }
        Ok(())
    }

    fn accounts(&self) -> Result<Vec<String>, AppError> {
        let _guard = INDEX_LOCK
            .lock()
            .map_err(|_| AppError::credential_store())?;
        Self::read_index_locked()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::ErrorCode;

    #[test]
    fn reserved_index_and_empty_account_names_are_rejected_before_keychain_io() {
        let vault = KeyringVault::new().unwrap();
        let creds = Credentials {
            username: INDEX.into(),
            password: "synthetic".into(),
            captcha_text: None,
        };
        for invalid in ["", INDEX] {
            assert_eq!(
                vault.save(invalid, &creds).unwrap_err().code,
                ErrorCode::InvalidRequest
            );
            assert_eq!(
                vault.load(invalid).unwrap_err().code,
                ErrorCode::InvalidRequest
            );
            assert_eq!(
                vault.delete(invalid).unwrap_err().code,
                ErrorCode::InvalidRequest
            );
        }
    }
}
