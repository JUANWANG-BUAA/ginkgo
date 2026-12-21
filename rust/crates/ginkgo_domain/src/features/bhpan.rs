//! Pure domain models, validation rules, share-link parsing, and upload
//! channel classification for BUAA Cloud Drive (AnyShare 7).
//!
//! No HTTP client, URL parser crate, or school host literal belongs here:
//! host policies are passed in by upstream adapters so domain rules remain
//! pure and deterministic.
use crate::{features::cloud_print::validate_cloud_print_file, AppError};
use serde::{Deserialize, Serialize};

/// Single-request upload ceiling before switching to 20 MiB multipart parts.
pub const BHPAN_SINGLE_UPLOAD_MAX_BYTES: u64 = 100 * 1024 * 1024;
/// Fixed multipart chunk size (20 MiB).
pub const BHPAN_MULTIPART_CHUNK_BYTES: u64 = 20 * 1024 * 1024;
/// Leading byte prefix hashed for `predupload` fast-upload probe (200 KiB).
pub const BHPAN_FAST_SLICE_BYTES: u64 = 200 * 1024;
/// Maximum file/folder display name length (255 Unicode scalar values).
pub const BHPAN_MAX_NAME_CHARS: usize = 255;
/// Maximum search query length in characters.
pub const BHPAN_MAX_SEARCH_QUERY_CHARS: usize = 128;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum BhpanRootKind {
    All,
    Personal,
    Shared,
    Department,
    Group,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum BhpanItemKind {
    Folder,
    File,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum BhpanScope {
    Personal,
    Shared,
    Department,
    Group,
    ReceivedShare,
    Recycle,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct BhpanQuota {
    pub allocated_bytes: u64,
    pub used_bytes: u64,
}

impl BhpanQuota {
    #[must_use]
    pub fn remaining_bytes(self) -> u64 {
        self.allocated_bytes.saturating_sub(self.used_bytes)
    }

    #[must_use]
    pub fn usage_ratio(self) -> f64 {
        if self.allocated_bytes == 0 {
            return 0.0;
        }
        let ratio = (self.used_bytes as f64) / (self.allocated_bytes as f64);
        ratio.clamp(0.0, 1.0)
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct BhpanItem {
    pub id: String,
    pub name: String,
    pub kind: BhpanItemKind,
    pub size_bytes: Option<u64>,
    pub created_at: Option<i64>,
    pub modified_at: Option<i64>,
    pub scope: BhpanScope,
    pub parent_path: Option<String>,
    pub rev: Option<String>,
}

impl BhpanItem {
    /// True only when this item is a non-empty file compatible with library
    /// cloud print (same format and 32 MiB ceiling as `cloud_print`).
    #[must_use]
    pub fn is_cloud_print_compatible(&self) -> bool {
        if self.kind != BhpanItemKind::File {
            return false;
        }
        let Some(size) = self.size_bytes else {
            return false;
        };
        let Ok(size_usize) = usize::try_from(size) else {
            return false;
        };
        validate_cloud_print_file(&self.name, size_usize).is_ok()
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct BhpanDirListing {
    pub items: Vec<BhpanItem>,
    pub complete: bool,
    pub total_hint: Option<u64>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct BhpanDirSize {
    pub folders: u64,
    pub files: u64,
    pub total_bytes: u64,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct BhpanSearchHit {
    pub item: BhpanItem,
    pub parent_path: String,
    pub highlight_name: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct BhpanSearchResult {
    pub hits: Vec<BhpanSearchHit>,
    pub total: u64,
    pub has_more: bool,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct BhpanReceivedShare {
    pub share_id: String,
    pub title: String,
    pub root: BhpanItem,
    pub password_required: bool,
    pub can_download: bool,
    pub can_save: bool,
    pub can_upload: bool,
    pub expires_at: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BhpanParsedShareInput {
    pub share_id: String,
    pub extracted_password: Option<String>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum BhpanUploadChannel {
    FastUpload,
    SingleUpload,
    MultipartUpload { part_count: u64 },
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BhpanDownloadBytes {
    pub name: String,
    pub bytes: Vec<u8>,
}

/// Validates a file or folder name for AnyShare / cross-platform safety.
pub fn validate_bhpan_name(name: &str) -> Result<(), AppError> {
    let trimmed = name.trim();
    if trimmed.is_empty()
        || trimmed != name
        || trimmed == "."
        || trimmed == ".."
        || trimmed.chars().count() > BHPAN_MAX_NAME_CHARS
        || trimmed.ends_with('.')
    {
        return Err(AppError::invalid());
    }
    if trimmed.chars().any(|c| {
        c.is_control() || matches!(c, '/' | '\\' | ':' | '*' | '?' | '"' | '<' | '>' | '|')
    }) {
        return Err(AppError::invalid());
    }
    Ok(())
}

/// Validates an opaque AnyShare document/folder identifier (`gns://...` or synthetic handle).
pub fn validate_bhpan_doc_id(id: &str) -> Result<(), AppError> {
    if id.is_empty()
        || id.len() > 512
        || id.chars().any(|c| c.is_control() || c.is_whitespace())
        || id.split('/').any(|segment| segment == "..")
    {
        return Err(AppError::invalid());
    }
    Ok(())
}

/// Validates and trims a full-disk search keyword.
pub fn validate_bhpan_search_query(query: &str) -> Result<&str, AppError> {
    let trimmed = query.trim();
    if trimmed.is_empty()
        || trimmed.chars().count() > BHPAN_MAX_SEARCH_QUERY_CHARS
        || trimmed.chars().any(char::is_control)
    {
        return Err(AppError::invalid());
    }
    Ok(trimmed)
}

/// Validates a bare AnyShare anonymous share link identifier.
pub fn validate_bhpan_share_id(id: &str) -> Result<&str, AppError> {
    if id.is_empty()
        || id.len() > 128
        || !id
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || matches!(b, b'-' | b'_'))
    {
        return Err(AppError::invalid());
    }
    Ok(id)
}

/// Parses a bare share ID, an `https://<allowed_host>/link/<id>` URL, or a
/// pasted share message containing that URL plus an optional Chinese extraction
/// code (`提取码：xxxx` / `密码：xxxx`).
pub fn parse_bhpan_share_input(
    raw: &str,
    allowed_host: &str,
) -> Result<BhpanParsedShareInput, AppError> {
    let text = raw.trim();
    if text.is_empty() || allowed_host.is_empty() {
        return Err(AppError::invalid());
    }

    // 1. Bare share ID (single token without scheme/whitespace).
    if !text.contains("://") && !text.chars().any(char::is_whitespace) && !text.contains('/') {
        let id = validate_bhpan_share_id(text)?;
        return Ok(BhpanParsedShareInput {
            share_id: id.to_owned(),
            extracted_password: None,
        });
    }

    // 2. Locate an HTTPS URL inside the input text; explicitly reject insecure http:// links.
    if text.contains("http://") && !text.contains("https://") {
        return Err(AppError::invalid());
    }
    let start = text.find("https://").ok_or_else(AppError::invalid)?;
    let tail = &text[start..];
    let end = tail
        .find(|c: char| {
            c.is_whitespace()
                || matches!(
                    c,
                    '，' | '。' | '；' | '！' | '？' | '）' | ')' | ']' | '】' | '>' | '"' | '\''
                )
        })
        .unwrap_or(tail.len());
    let candidate = &tail[..end];

    let after_scheme = candidate
        .strip_prefix("https://")
        .ok_or_else(AppError::invalid)?;
    let (authority, path_rest) = after_scheme.split_once('/').ok_or_else(AppError::invalid)?;

    // Reject userinfo, ports other than implicit 443, and mismatched hosts.
    if authority.contains('@') || !authority.eq_ignore_ascii_case(allowed_host) {
        return Err(AppError::invalid());
    }
    if path_rest.contains('?') || path_rest.contains('#') {
        return Err(AppError::invalid());
    }
    let raw_id = path_rest
        .strip_prefix("link/")
        .ok_or_else(AppError::invalid)?;
    let id = validate_bhpan_share_id(raw_id)?;

    let extracted_password = extract_share_password(text);
    Ok(BhpanParsedShareInput {
        share_id: id.to_owned(),
        extracted_password,
    })
}

fn extract_share_password(text: &str) -> Option<String> {
    for marker in ["提取码", "访问码", "密码"] {
        let Some(pos) = text.find(marker) else {
            continue;
        };
        let after = &text[pos + marker.len()..];
        let after = after.trim_start_matches(|c: char| {
            c.is_whitespace() || matches!(c, ':' | '：' | '=' | '为')
        });
        let code: String = after
            .chars()
            .take_while(|c| c.is_ascii_alphanumeric() || matches!(c, '-' | '_'))
            .collect();
        if !code.is_empty() && code.len() <= 32 {
            return Some(code);
        }
    }
    None
}

/// Chooses the AnyShare upload channel for a destination scope and file length.
///
/// Fast upload (`predupload`/`dupload`) is restricted to `Personal` scope.
/// Recycle bin targets are always rejected.
pub fn select_bhpan_upload_channel(
    scope: BhpanScope,
    bytes: u64,
    fast_match: bool,
) -> Result<BhpanUploadChannel, AppError> {
    if scope == BhpanScope::Recycle {
        return Err(AppError::invalid());
    }
    if fast_match && scope == BhpanScope::Personal {
        return Ok(BhpanUploadChannel::FastUpload);
    }
    if bytes <= BHPAN_SINGLE_UPLOAD_MAX_BYTES {
        return Ok(BhpanUploadChannel::SingleUpload);
    }
    let part_count = bytes.div_ceil(BHPAN_MULTIPART_CHUNK_BYTES);
    Ok(BhpanUploadChannel::MultipartUpload { part_count })
}

/// Pure-Rust IEEE 802.3 CRC32 (no extra crate dependency, lockfile-neutral).
#[must_use]
pub fn crc32_ieee(bytes: &[u8]) -> u32 {
    let mut crc: u32 = 0xFFFF_FFFF;
    for &byte in bytes {
        crc ^= u32::from(byte);
        for _ in 0..8 {
            let mask = (crc & 1).wrapping_neg();
            crc = (crc >> 1) ^ (0xEDB8_8320 & mask);
        }
    }
    !crc
}

/// Lowercase 8-character hex IEEE CRC32 required by AnyShare `file/dupload`.
#[must_use]
pub fn crc32_hex(bytes: &[u8]) -> String {
    format!("{:08x}", crc32_ieee(bytes))
}
