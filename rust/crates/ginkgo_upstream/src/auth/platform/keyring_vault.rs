//! Desktop platform credential vaults:
//! - Windows: Windows Credential Manager via `keyring` (`KeyringVault`).
//! - macOS: App-sandboxed owner-only (`0600`) Encrypt-then-MAC local file vault
//!   (`MacosFileVault`, AES-256-CFB + HMAC-SHA256) with zero Keychain prompts.
use crate::{
    auth::{vault::sanitized, CredentialSource, CredentialVault, Credentials},
    AppError,
};
use std::sync::Mutex;

const INDEX: &str = "__ginkgo_accounts__";

fn validate_account(account: &str) -> Result<(), AppError> {
    if account.is_empty() || account == INDEX {
        return Err(AppError::invalid());
    }
    Ok(())
}

// ============================================================================
// Windows: Windows Credential Manager (unchanged)
// ============================================================================

#[cfg(target_os = "windows")]
mod windows_impl {
    use super::*;
    use keyring::{Entry, Error as KeyringError};

    const SERVICE: &str = "cn.edu.buaa.ginkgo.mirror";

    /// Process-wide lock so multiple short-lived `KeyringVault` instances (e.g.
    /// `ginkgo_runtime` cold checks + foreground `SchoolClient`) never race on
    /// the shared `__ginkgo_accounts__` index entry.
    static INDEX_LOCK: Mutex<()> = Mutex::new(());

    pub struct KeyringVault;

    impl KeyringVault {
        pub fn new() -> Result<Self, AppError> {
            Ok(Self)
        }

        fn entry(account: &str) -> Result<Entry, AppError> {
            validate_account(account)?;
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
            let payload =
                serde_json::to_string(accounts).map_err(|_| AppError::credential_store())?;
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
            validate_account(account)?;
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
            validate_account(account)?;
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
}

#[cfg(target_os = "windows")]
pub use windows_impl::KeyringVault;

// ============================================================================
// macOS: App-Sandboxed Encrypted Local File Vault (No Keychain Prompts)
// ============================================================================

#[cfg(target_os = "macos")]
mod macos_impl {
    use super::*;
    use aes::Aes256;
    use cfb_mode::{Decryptor, Encryptor};
    use cipher::{AsyncStreamCipher, KeyIvInit};
    use rand::{rngs::OsRng, RngCore};
    use serde::{Deserialize, Serialize};
    use std::{
        collections::BTreeMap,
        fs::{self, DirBuilder, OpenOptions},
        io::{ErrorKind, Read, Write},
        os::unix::fs::{DirBuilderExt, OpenOptionsExt, PermissionsExt},
        path::{Path, PathBuf},
        sync::atomic::{AtomicU64, Ordering},
    };

    type Aes256CfbEnc = Encryptor<Aes256>;
    type Aes256CfbDec = Decryptor<Aes256>;

    const BUNDLE_DIR: &str = "cn.edu.buaa.ginkgo.mirror";
    const VAULT_SUBDIR: &str = "vault";
    const KEY_FILE: &str = "vault.key";
    const DATA_FILE: &str = "credentials.v1.enc";
    const MAGIC: &[u8; 4] = b"GKV1";
    const KEY_BYTES: usize = 64; // 32B AES-256 key + 32B HMAC-SHA256 key
    const IV_BYTES: usize = 16;
    const TAG_BYTES: usize = 32;
    const MAX_VAULT_BYTES: usize = 256 * 1024;
    const SCHEMA_VERSION: u8 = 1;

    static FILE_LOCK: Mutex<()> = Mutex::new(());
    static TEMP_SEQ: AtomicU64 = AtomicU64::new(0);

    #[derive(Debug, Default, Serialize, Deserialize)]
    #[serde(deny_unknown_fields)]
    struct StoredVault {
        version: u8,
        accounts: Vec<String>,
        entries: BTreeMap<String, Credentials>,
    }

    pub struct MacosFileVault {
        dir: PathBuf,
    }

    impl MacosFileVault {
        pub fn new() -> Result<Self, AppError> {
            let home = std::env::var_os("HOME").ok_or_else(AppError::credential_store)?;
            let home_path = PathBuf::from(home);
            if !home_path.is_absolute() {
                return Err(AppError::credential_store());
            }
            let dir = home_path
                .join("Library")
                .join("Application Support")
                .join(BUNDLE_DIR)
                .join(VAULT_SUBDIR);
            Ok(Self { dir })
        }

        #[cfg(test)]
        pub(super) fn with_dir(dir: PathBuf) -> Self {
            Self { dir }
        }

        fn key_path(&self) -> PathBuf {
            self.dir.join(KEY_FILE)
        }

        fn data_path(&self) -> PathBuf {
            self.dir.join(DATA_FILE)
        }

        fn ensure_vault_dir(&self) -> Result<(), AppError> {
            if let Ok(meta) = fs::symlink_metadata(&self.dir) {
                if meta.file_type().is_symlink() || !meta.is_dir() {
                    return Err(AppError::credential_store());
                }
                let _ = fs::set_permissions(&self.dir, fs::Permissions::from_mode(0o700));
                return Ok(());
            }
            DirBuilder::new()
                .recursive(true)
                .mode(0o700)
                .create(&self.dir)
                .map_err(|_| AppError::credential_store())?;
            let meta = fs::symlink_metadata(&self.dir).map_err(|_| AppError::credential_store())?;
            if meta.file_type().is_symlink() || !meta.is_dir() {
                return Err(AppError::credential_store());
            }
            let _ = fs::set_permissions(&self.dir, fs::Permissions::from_mode(0o700));
            Ok(())
        }

        fn read_regular_file(path: &Path, max_bytes: usize) -> Result<Option<Vec<u8>>, AppError> {
            let meta = match fs::symlink_metadata(path) {
                Ok(meta) => meta,
                Err(error) if error.kind() == ErrorKind::NotFound => return Ok(None),
                Err(_) => return Err(AppError::credential_store()),
            };
            if meta.file_type().is_symlink() || !meta.is_file() {
                return Err(AppError::credential_store());
            }
            if meta.len() > max_bytes as u64 {
                return Err(AppError::credential_store());
            }
            let file = fs::File::open(path).map_err(|_| AppError::credential_store())?;
            let mut bytes = Vec::with_capacity(meta.len() as usize);
            file.take((max_bytes as u64) + 1)
                .read_to_end(&mut bytes)
                .map_err(|_| AppError::credential_store())?;
            if bytes.len() > max_bytes {
                return Err(AppError::credential_store());
            }
            Ok(Some(bytes))
        }

        fn load_existing_key(&self) -> Result<([u8; 32], [u8; 32]), AppError> {
            let bytes = Self::read_regular_file(&self.key_path(), KEY_BYTES)?
                .ok_or_else(AppError::credential_store)?;
            split_key_material(&bytes)
        }

        fn load_or_create_key(&self) -> Result<([u8; 32], [u8; 32]), AppError> {
            self.ensure_vault_dir()?;
            let key_path = self.key_path();
            if let Some(bytes) = Self::read_regular_file(&key_path, KEY_BYTES)? {
                return split_key_material(&bytes);
            }
            let mut material = [0u8; KEY_BYTES];
            OsRng.fill_bytes(&mut material);
            match OpenOptions::new()
                .write(true)
                .create_new(true)
                .mode(0o600)
                .open(&key_path)
            {
                Ok(mut file) => {
                    file.write_all(&material)
                        .and_then(|()| file.sync_all())
                        .map_err(|_| AppError::credential_store())?;
                    split_key_material(&material)
                }
                Err(error) if error.kind() == ErrorKind::AlreadyExists => self.load_existing_key(),
                Err(_) => Err(AppError::credential_store()),
            }
        }

        fn read_vault_locked(&self) -> Result<StoredVault, AppError> {
            let Some(blob) = Self::read_regular_file(&self.data_path(), MAX_VAULT_BYTES)? else {
                return Ok(StoredVault {
                    version: SCHEMA_VERSION,
                    accounts: Vec::new(),
                    entries: BTreeMap::new(),
                });
            };
            let (enc_key, mac_key) = self.load_existing_key()?;
            let plaintext = unseal_envelope(&enc_key, &mac_key, &blob)?;
            let vault: StoredVault =
                serde_json::from_slice(&plaintext).map_err(|_| AppError::credential_store())?;
            if vault.version != SCHEMA_VERSION {
                return Err(AppError::credential_store());
            }
            Ok(vault)
        }

        fn write_vault_locked(&self, vault: &StoredVault) -> Result<(), AppError> {
            if vault.accounts.is_empty() && vault.entries.is_empty() {
                match fs::remove_file(self.data_path()) {
                    Ok(()) => return Ok(()),
                    Err(error) if error.kind() == ErrorKind::NotFound => return Ok(()),
                    Err(_) => return Err(AppError::credential_store()),
                }
            }
            let (enc_key, mac_key) = self.load_or_create_key()?;
            let plaintext = serde_json::to_vec(vault).map_err(|_| AppError::credential_store())?;
            if plaintext.len() > MAX_VAULT_BYTES - MAGIC.len() - IV_BYTES - TAG_BYTES {
                return Err(AppError::credential_store());
            }
            let blob = seal_envelope(&enc_key, &mac_key, &plaintext);
            let seq = TEMP_SEQ.fetch_add(1, Ordering::Relaxed);
            let tmp_path = self
                .dir
                .join(format!("{DATA_FILE}.tmp.{}.{seq}", std::process::id()));
            let write_result = (|| -> std::io::Result<()> {
                let mut file = OpenOptions::new()
                    .write(true)
                    .create_new(true)
                    .mode(0o600)
                    .open(&tmp_path)?;
                file.write_all(&blob)?;
                file.sync_all()?;
                fs::rename(&tmp_path, self.data_path())
            })();
            if write_result.is_err() {
                let _ = fs::remove_file(&tmp_path);
                return Err(AppError::credential_store());
            }
            Ok(())
        }
    }

    impl CredentialSource for MacosFileVault {
        fn load(&self, account: &str) -> Result<Option<Credentials>, AppError> {
            validate_account(account)?;
            let _guard = FILE_LOCK.lock().map_err(|_| AppError::credential_store())?;
            let vault = self.read_vault_locked()?;
            Ok(vault.entries.get(account).cloned())
        }
    }

    impl CredentialVault for MacosFileVault {
        fn supports_session_persistence(&self) -> bool {
            false
        }

        fn save(&self, account: &str, credentials: &Credentials) -> Result<(), AppError> {
            validate_account(account)?;
            let clean = sanitized(credentials);
            let _guard = FILE_LOCK.lock().map_err(|_| AppError::credential_store())?;
            let mut vault = self.read_vault_locked()?;
            vault.version = SCHEMA_VERSION;
            if !vault.accounts.iter().any(|saved| saved == account) {
                vault.accounts.push(account.to_owned());
            }
            vault.entries.insert(account.to_owned(), clean);
            self.write_vault_locked(&vault)
        }

        fn delete(&self, account: &str) -> Result<(), AppError> {
            validate_account(account)?;
            let _guard = FILE_LOCK.lock().map_err(|_| AppError::credential_store())?;
            let mut vault = self.read_vault_locked()?;
            let removed_entry = vault.entries.remove(account).is_some();
            let before = vault.accounts.len();
            vault.accounts.retain(|saved| saved != account);
            if removed_entry || vault.accounts.len() != before {
                self.write_vault_locked(&vault)?;
            }
            Ok(())
        }

        fn accounts(&self) -> Result<Vec<String>, AppError> {
            let _guard = FILE_LOCK.lock().map_err(|_| AppError::credential_store())?;
            let vault = self.read_vault_locked()?;
            Ok(vault.accounts)
        }
    }

    fn split_key_material(bytes: &[u8]) -> Result<([u8; 32], [u8; 32]), AppError> {
        if bytes.len() != KEY_BYTES {
            return Err(AppError::credential_store());
        }
        let mut enc_key = [0u8; 32];
        let mut mac_key = [0u8; 32];
        enc_key.copy_from_slice(&bytes[..32]);
        mac_key.copy_from_slice(&bytes[32..64]);
        Ok((enc_key, mac_key))
    }

    fn seal_envelope(enc_key: &[u8; 32], mac_key: &[u8; 32], plaintext: &[u8]) -> Vec<u8> {
        let mut iv = [0u8; IV_BYTES];
        OsRng.fill_bytes(&mut iv);
        let mut ciphertext = plaintext.to_vec();
        Aes256CfbEnc::new(enc_key.into(), (&iv).into()).encrypt(&mut ciphertext);
        let mut out = Vec::with_capacity(MAGIC.len() + IV_BYTES + ciphertext.len() + TAG_BYTES);
        out.extend_from_slice(MAGIC);
        out.extend_from_slice(&iv);
        out.extend_from_slice(&ciphertext);
        let tag = hmac_sha256(mac_key, &out);
        out.extend_from_slice(&tag);
        out
    }

    fn unseal_envelope(
        enc_key: &[u8; 32],
        mac_key: &[u8; 32],
        blob: &[u8],
    ) -> Result<Vec<u8>, AppError> {
        let min_len = MAGIC.len() + IV_BYTES + TAG_BYTES;
        if blob.len() < min_len || &blob[..MAGIC.len()] != MAGIC {
            return Err(AppError::credential_store());
        }
        let body_end = blob.len() - TAG_BYTES;
        let expected_tag = hmac_sha256(mac_key, &blob[..body_end]);
        if !ct_eq(&expected_tag, &blob[body_end..]) {
            return Err(AppError::credential_store());
        }
        let iv_start = MAGIC.len();
        let iv_end = iv_start + IV_BYTES;
        let mut iv = [0u8; IV_BYTES];
        iv.copy_from_slice(&blob[iv_start..iv_end]);
        let mut plaintext = blob[iv_end..body_end].to_vec();
        Aes256CfbDec::new(enc_key.into(), (&iv).into()).decrypt(&mut plaintext);
        Ok(plaintext)
    }

    fn ct_eq(a: &[u8], b: &[u8]) -> bool {
        if a.len() != b.len() {
            return false;
        }
        let mut diff = 0u8;
        for (&lhs, &rhs) in a.iter().zip(b.iter()) {
            diff |= lhs ^ rhs;
        }
        diff == 0
    }

    /// Pure-Rust FIPS 180-4 SHA-256 (avoids adding external Cargo dependencies).
    pub(super) fn sha256(data: &[u8]) -> [u8; 32] {
        const K: [u32; 64] = [
            0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4,
            0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe,
            0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f,
            0x4a7484aa, 0x5cb0a9dc, 0x76f988da, 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7,
            0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc,
            0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
            0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070, 0x19a4c116,
            0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
            0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7,
            0xc67178f2,
        ];
        let mut h: [u32; 8] = [
            0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab,
            0x5be0cd19,
        ];
        let bit_len = (data.len() as u64).wrapping_mul(8);
        let pad_len = (64 - ((data.len() + 9) % 64)) % 64;
        let mut padded = Vec::with_capacity(data.len() + 1 + pad_len + 8);
        padded.extend_from_slice(data);
        padded.push(0x80);
        padded.resize(padded.len() + pad_len, 0);
        padded.extend_from_slice(&bit_len.to_be_bytes());

        for chunk in padded.as_chunks::<64>().0 {
            let mut w = [0u32; 64];
            for (i, word) in chunk.as_chunks::<4>().0.iter().enumerate() {
                w[i] = u32::from_be_bytes(*word);
            }
            for i in 16..64 {
                let s0 = w[i - 15].rotate_right(7) ^ w[i - 15].rotate_right(18) ^ (w[i - 15] >> 3);
                let s1 = w[i - 2].rotate_right(17) ^ w[i - 2].rotate_right(19) ^ (w[i - 2] >> 10);
                w[i] = w[i - 16]
                    .wrapping_add(s0)
                    .wrapping_add(w[i - 7])
                    .wrapping_add(s1);
            }
            let [mut a, mut b, mut c, mut d, mut e, mut f, mut g, mut hh] = h;
            for i in 0..64 {
                let s1 = e.rotate_right(6) ^ e.rotate_right(11) ^ e.rotate_right(25);
                let ch = (e & f) ^ ((!e) & g);
                let temp1 = hh
                    .wrapping_add(s1)
                    .wrapping_add(ch)
                    .wrapping_add(K[i])
                    .wrapping_add(w[i]);
                let s0 = a.rotate_right(2) ^ a.rotate_right(13) ^ a.rotate_right(22);
                let maj = (a & b) ^ (a & c) ^ (b & c);
                let temp2 = s0.wrapping_add(maj);

                hh = g;
                g = f;
                f = e;
                e = d.wrapping_add(temp1);
                d = c;
                c = b;
                b = a;
                a = temp1.wrapping_add(temp2);
            }
            h[0] = h[0].wrapping_add(a);
            h[1] = h[1].wrapping_add(b);
            h[2] = h[2].wrapping_add(c);
            h[3] = h[3].wrapping_add(d);
            h[4] = h[4].wrapping_add(e);
            h[5] = h[5].wrapping_add(f);
            h[6] = h[6].wrapping_add(g);
            h[7] = h[7].wrapping_add(hh);
        }
        let mut digest = [0u8; 32];
        for (i, word) in h.iter().enumerate() {
            digest[i * 4..(i + 1) * 4].copy_from_slice(&word.to_be_bytes());
        }
        digest
    }

    /// Pure-Rust RFC 2104 HMAC-SHA256.
    pub(super) fn hmac_sha256(key: &[u8], msg: &[u8]) -> [u8; 32] {
        let mut block_key = [0u8; 64];
        if key.len() > 64 {
            let hashed = sha256(key);
            block_key[..32].copy_from_slice(&hashed);
        } else {
            block_key[..key.len()].copy_from_slice(key);
        }
        let mut inner = Vec::with_capacity(64 + msg.len());
        for byte in block_key {
            inner.push(byte ^ 0x36);
        }
        inner.extend_from_slice(msg);
        let inner_hash = sha256(&inner);

        let mut outer = [0u8; 96];
        for (i, byte) in block_key.iter().enumerate() {
            outer[i] = byte ^ 0x5c;
        }
        outer[64..96].copy_from_slice(&inner_hash);
        sha256(&outer)
    }
}

#[cfg(target_os = "macos")]
pub use macos_impl::MacosFileVault;

#[cfg(test)]
mod tests {
    use super::*;
    use crate::ErrorCode;

    #[cfg(target_os = "windows")]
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

    #[cfg(target_os = "macos")]
    mod macos_tests {
        use super::*;
        use crate::auth::vault::verify_vault_round_trip;
        use std::os::unix::fs::{symlink, PermissionsExt};

        fn temp_vault_dir(tag: &str) -> std::path::PathBuf {
            std::env::temp_dir().join(format!(
                "ginkgo-macos-vault-{tag}-{:032x}",
                rand::random::<u128>()
            ))
        }

        fn hex(bytes: &[u8]) -> String {
            bytes.iter().map(|b| format!("{b:02x}")).collect()
        }

        #[test]
        fn sha256_and_hmac_sha256_match_rfc_test_vectors() {
            assert_eq!(
                hex(&macos_impl::sha256(b"")),
                "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
            );
            assert_eq!(
                hex(&macos_impl::sha256(b"abc")),
                "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
            );
            // RFC 4231 Test Case 2: key = "Jefe", data = "what do ya want for nothing?"
            assert_eq!(
                hex(&macos_impl::hmac_sha256(
                    b"Jefe",
                    b"what do ya want for nothing?"
                )),
                "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843"
            );
        }

        #[test]
        fn reserved_index_and_empty_account_names_are_rejected_without_disk_io() {
            let dir = temp_vault_dir("invalid");
            let vault = MacosFileVault::with_dir(dir.clone());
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
            assert!(!dir.exists());
        }

        #[test]
        fn encrypted_round_trip_permissions_and_cleanup_without_keychain() {
            let dir = temp_vault_dir("roundtrip");
            let vault = MacosFileVault::with_dir(dir.clone());

            // Reading empty vault leaves disk untouched.
            assert!(vault.accounts().unwrap().is_empty());
            assert!(vault.load("sy2501001").unwrap().is_none());
            assert!(!dir.exists());

            let secret = "SyntheticPass#2026!";
            vault
                .save(
                    "sy2501001",
                    &Credentials {
                        username: "sy2501001".into(),
                        password: secret.into(),
                        captcha_text: Some("discarded".into()),
                    },
                )
                .unwrap();

            // Verify 0700 dir, 0600 files, and zero plaintext password on disk.
            assert_eq!(
                std::fs::metadata(&dir).unwrap().permissions().mode() & 0o777,
                0o700
            );
            let enc_path = dir.join("credentials.v1.enc");
            let key_path = dir.join("vault.key");
            assert_eq!(
                std::fs::metadata(&enc_path).unwrap().permissions().mode() & 0o777,
                0o600
            );
            assert_eq!(
                std::fs::metadata(&key_path).unwrap().permissions().mode() & 0o777,
                0o600
            );
            let raw = std::fs::read(&enc_path).unwrap();
            assert!(!raw.windows(secret.len()).any(|w| w == secret.as_bytes()));
            assert!(!raw.windows(9).any(|w| w == b"sy2501001"));

            let loaded = vault.load("sy2501001").unwrap().unwrap();
            assert_eq!(loaded.username, "sy2501001");
            assert_eq!(loaded.password, secret);
            assert!(loaded.captcha_text.is_none());
            assert_eq!(vault.accounts().unwrap(), vec!["sy2501001"]);

            // Diagnostics helper round-trip also succeeds without touching Keychain.
            assert!(verify_vault_round_trip(
                &vault,
                "__ginkgo_vault_test__macos",
                "probe-secret"
            ));

            // Deleting last account removes the encrypted credentials file.
            vault.delete("sy2501001").unwrap();
            assert!(vault.accounts().unwrap().is_empty());
            assert!(!enc_path.exists());

            let _ = std::fs::remove_dir_all(&dir);
        }

        #[test]
        fn tampered_ciphertext_and_symlinks_fail_closed() {
            let dir = temp_vault_dir("tamper");
            let vault = MacosFileVault::with_dir(dir.clone());
            vault
                .save(
                    "sy2501001",
                    &Credentials {
                        username: "sy2501001".into(),
                        password: "secret".into(),
                        captcha_text: None,
                    },
                )
                .unwrap();

            let enc_path = dir.join("credentials.v1.enc");
            let mut raw = std::fs::read(&enc_path).unwrap();
            let last = raw.len() - 1;
            raw[last] ^= 0x01;
            std::fs::write(&enc_path, &raw).unwrap();
            assert_eq!(
                vault.load("sy2501001").unwrap_err().code,
                ErrorCode::CredentialStore
            );
            assert_eq!(
                vault.accounts().unwrap_err().code,
                ErrorCode::CredentialStore
            );

            // Symlinked vault file must also fail closed.
            let target = dir.join("decoy");
            std::fs::write(&target, b"decoy").unwrap();
            std::fs::remove_file(&enc_path).unwrap();
            symlink(&target, &enc_path).unwrap();
            assert_eq!(
                vault.load("sy2501001").unwrap_err().code,
                ErrorCode::CredentialStore
            );

            let _ = std::fs::remove_dir_all(&dir);
        }
    }
}
