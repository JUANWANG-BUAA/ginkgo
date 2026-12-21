//! Pure codecs for BUAA Cloud Drive (`bhpan.buaa.edu.cn`, AnyShare 7.0.6.3, API §6L).
//!
//! Strict JSON parsing only: no network, cookies, or host literals live here.
//! Upstream error responses are mapped to sanitized domain errors or mutation
//! outcomes without surfacing raw upstream `cause` strings.
use crate::{AppError, ErrorCode};
use chrono::{DateTime, NaiveDateTime};
use ginkgo_domain::features::{
    bhpan::{
        validate_bhpan_doc_id, BhpanDirSize, BhpanItem, BhpanItemKind, BhpanQuota, BhpanRootKind,
        BhpanScope, BhpanSearchHit, BhpanSearchResult,
    },
    mutation::{MutationOutcome, MutationState},
};
use serde_json::Value;

/// Parsed metadata from `GET /api/shared-link/v1/links/{id}`.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ShareLinkMeta {
    pub title: String,
    pub password_required: bool,
    pub expires_at: Option<String>,
    pub is_anonymous: bool,
}

/// Parsed single-file download authorization from `POST /api/efast/v1/file/osdownload`.
#[derive(Clone, PartialEq, Eq)]
pub struct OsDownloadAuth {
    pub name: Option<String>,
    pub size: Option<u64>,
    pub url: String,
    pub headers: Vec<(String, String)>,
}

impl std::fmt::Debug for OsDownloadAuth {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        // Signed object URLs and headers are ephemeral secrets; never print them.
        f.debug_struct("OsDownloadAuth")
            .field("name", &self.name)
            .field("size", &self.size)
            .field("header_count", &self.headers.len())
            .finish_non_exhaustive()
    }
}

/// Parsed single-file POST upload authorization from `POST /api/efast/v1/file/osbeginupload`.
#[derive(Clone, PartialEq, Eq)]
pub struct OsBeginUploadAuth {
    pub docid: String,
    pub rev: String,
    /// `None` only for 0-byte files when AnyShare returns `authrequest: []`
    /// and allows committing directly via `osendupload`.
    pub url: Option<String>,
    pub form_fields: Vec<(String, String)>,
}

impl std::fmt::Debug for OsBeginUploadAuth {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("OsBeginUploadAuth")
            .field("docid", &self.docid)
            .field("rev", &self.rev)
            .field("field_count", &self.form_fields.len())
            .finish_non_exhaustive()
    }
}

/// Extracts AnyShare numeric `code` from an error JSON payload, if present.
pub fn parse_api_error_code(body: &str) -> Option<i64> {
    let value: Value = serde_json::from_str(body).ok()?;
    value.get("code").and_then(Value::as_i64)
}

/// Returns true when an AnyShare HTTP response indicates an expired/invalid
/// OAuth2 token (`401` or error code `401001001`) so cached tokens can be
/// evicted without auto-replaying writes.
pub fn is_auth_expired_response(status: u16, body: &str) -> bool {
    status == 401 || parse_api_error_code(body) == Some(401_001_001)
}

/// Classifies an AnyShare read HTTP response into parsed JSON or a typed `AppError`.
pub fn parse_read_json(status: u16, body: &str) -> Result<Value, AppError> {
    if status == 401 {
        return Err(AppError::module_auth_required());
    }
    if (200..300).contains(&status) {
        return serde_json::from_str(body).map_err(|_| AppError::changed());
    }
    if let Some(code) = parse_api_error_code(body) {
        return Err(map_read_error_code(status, code));
    }
    if status == 403 {
        return Err(AppError::new(ErrorCode::AccessPolicyDenied));
    }
    if status == 400 || status == 404 {
        return Err(AppError::new(ErrorCode::BusinessRejected));
    }
    Err(AppError::unavailable())
}

fn map_read_error_code(status: u16, code: i64) -> AppError {
    match code {
        401_001_001 => AppError::module_auth_required(),
        400_007_001 => AppError::with_detail(ErrorCode::BusinessRejected, "bhpan_share_not_found"),
        403_001_002 | 403_002_065 | 403_001_171 | 403_001_172 => {
            AppError::new(ErrorCode::AccessPolicyDenied)
        }
        404_002_005 | 404_002_006 | 404_002_013 => {
            AppError::with_detail(ErrorCode::BusinessRejected, "bhpan_not_found")
        }
        _ if (400..500).contains(&status) => {
            AppError::with_detail(ErrorCode::BusinessRejected, format!("bhpan_code_{code}"))
        }
        _ => AppError::unavailable(),
    }
}

/// Classifies a non-2xx write response from an AnyShare API endpoint after
/// transmission. Known 4xx client/business rejections map to `rejected`; 5xx or
/// unparseable responses stay `uncertain` so callers never auto-replay writes.
pub fn classify_mutation_error(status: u16, body: &str, action_label: &str) -> MutationOutcome {
    if status == 401 {
        return MutationOutcome::new(
            MutationState::Rejected,
            "北航云盘登录已失效，请重新登录直连会话后重试",
        );
    }
    if let Some(code) = parse_api_error_code(body) {
        let message = match code {
            401_001_001 => "北航云盘登录已失效，请重新登录直连会话后重试",
            403_002_039..=403_002_041 => "目标目录已存在同名项，默认不覆盖，请改名后重试",
            403_001_002 | 403_002_065 | 403_001_171 | 403_001_172 => {
                "当前目录无此操作权限，云盘已拒绝"
            }
            404_002_005 | 404_002_006 | 404_002_013 | 400_007_001 => {
                "目标文件或目录不存在，请刷新目录后核对"
            }
            403_002_015 | 403_001_203 => "目标空间不足或触发云盘容量限制，已拒绝",
            400_002_304 => "目标路径无效或不支持移动到该位置",
            _ if (400..500).contains(&status) => {
                return MutationOutcome::new(
                    MutationState::Rejected,
                    &format!("{action_label}被北航云盘拒绝，请核对目标与权限"),
                );
            }
            _ => {
                return MutationOutcome::new(
                    MutationState::Uncertain,
                    &format!("{action_label}结果待核实，请刷新目录核对，切勿重复提交"),
                );
            }
        };
        return MutationOutcome::new(MutationState::Rejected, message);
    }
    if status == 413 {
        return MutationOutcome::new(MutationState::Rejected, "文件大小超过北航云盘单次上传限制");
    }
    if status == 403 {
        return MutationOutcome::new(MutationState::Rejected, "当前目录无此操作权限，云盘已拒绝");
    }
    MutationOutcome::new(
        MutationState::Uncertain,
        &format!("{action_label}结果待核实，请刷新目录核对，切勿重复提交"),
    )
}

/// Parses `GET /api/efast/v1/quota/user` or `/api/efast/v1/quota/doc-lib/{id}`.
pub fn parse_quota(value: &Value) -> Result<BhpanQuota, AppError> {
    let allocated = non_negative_u64(value.get("allocated"))?;
    let used = non_negative_u64(value.get("used"))?;
    Ok(BhpanQuota {
        allocated_bytes: allocated,
        used_bytes: used,
    })
}

/// Parses `GET /api/efast/v1/entry-doc-lib` or `GET /api/efast/v1/owned-doc-lib`.
pub fn parse_roots(value: &Value, kind: BhpanRootKind) -> Result<Vec<BhpanItem>, AppError> {
    let entries = value.as_array().ok_or_else(AppError::changed)?;
    let mut items = Vec::with_capacity(entries.len());
    for entry in entries {
        let id = non_empty_str(entry.get("id").or_else(|| entry.get("docid")))?;
        validate_bhpan_doc_id(&id).map_err(|_| AppError::changed())?;
        let name = non_empty_str(entry.get("name"))?;
        let scope = entry
            .get("type")
            .or_else(|| entry.get("doc_lib_type"))
            .and_then(Value::as_str)
            .and_then(scope_from_doc_lib_type)
            .unwrap_or_else(|| default_scope_for_root_kind(kind));
        items.push(BhpanItem {
            id,
            name,
            kind: BhpanItemKind::Folder,
            size_bytes: None,
            created_at: entry.get("created_at").and_then(parse_timestamp_seconds),
            modified_at: entry
                .get("modified_at")
                .or_else(|| entry.get("modified"))
                .and_then(parse_timestamp_seconds),
            scope,
            parent_path: None,
            rev: None,
        });
    }
    Ok(items)
}

/// Parses one page of `GET /api/efast/v1/folders/{id}/sub_objects`.
pub fn parse_sub_objects(
    value: &Value,
    scope: BhpanScope,
) -> Result<(Vec<BhpanItem>, Option<String>), AppError> {
    let obj = value.as_object().ok_or_else(AppError::changed)?;
    let dirs = match obj.get("dirs") {
        Some(Value::Array(arr)) => arr.as_slice(),
        Some(Value::Null) => &[],
        _ => return Err(AppError::changed()),
    };
    let files = match obj.get("files") {
        Some(Value::Array(arr)) => arr.as_slice(),
        Some(Value::Null) => &[],
        _ => return Err(AppError::changed()),
    };

    let mut items = Vec::with_capacity(dirs.len() + files.len());
    for dir in dirs {
        items.push(parse_dir_entry(dir, scope, true)?);
    }
    for file in files {
        items.push(parse_dir_entry(file, scope, false)?);
    }

    let next_marker = obj
        .get("next_marker")
        .and_then(Value::as_str)
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .map(str::to_owned);
    Ok((items, next_marker))
}

/// Parses `POST /api/efast/v1/dir/list`.
pub fn parse_dir_list(value: &Value, scope: BhpanScope) -> Result<Vec<BhpanItem>, AppError> {
    let (items, _) = parse_sub_objects(value, scope)?;
    Ok(items)
}

fn parse_dir_entry(
    entry: &Value,
    scope: BhpanScope,
    is_dir_section: bool,
) -> Result<BhpanItem, AppError> {
    let id = non_empty_str(entry.get("docid").or_else(|| entry.get("id")))?;
    validate_bhpan_doc_id(&id).map_err(|_| AppError::changed())?;
    let name = non_empty_str(entry.get("name"))?;
    let raw_size = entry.get("size").and_then(Value::as_i64);
    let is_folder = is_dir_section || raw_size == Some(-1);
    let size_bytes = if is_folder {
        None
    } else {
        match raw_size {
            Some(n) if n >= 0 => Some(u64::try_from(n).map_err(|_| AppError::changed())?),
            Some(_) => return Err(AppError::changed()),
            None => None,
        }
    };
    let created_at = entry
        .get("created_at")
        .or_else(|| entry.get("create_time"))
        .and_then(parse_timestamp_seconds);
    let modified_at = entry
        .get("modified_at")
        .or_else(|| entry.get("modified"))
        .and_then(parse_timestamp_seconds);
    let rev = entry
        .get("rev")
        .and_then(Value::as_str)
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .map(str::to_owned);

    Ok(BhpanItem {
        id,
        name,
        kind: if is_folder {
            BhpanItemKind::Folder
        } else {
            BhpanItemKind::File
        },
        size_bytes,
        created_at,
        modified_at,
        scope,
        parent_path: None,
        rev,
    })
}

/// Parses `POST /api/efast/v1/dir/size`.
pub fn parse_dir_size(value: &Value) -> Result<BhpanDirSize, AppError> {
    let folders = non_negative_u64(value.get("dirnum"))?;
    let files = non_negative_u64(value.get("filenum"))?;
    let total_bytes = non_negative_u64(value.get("totalsize"))?;
    Ok(BhpanDirSize {
        folders,
        files,
        total_bytes,
    })
}

/// Parses `POST /api/ecosearch/v1/file-search`.
pub fn parse_search_result(value: &Value) -> Result<BhpanSearchResult, AppError> {
    let obj = value.as_object().ok_or_else(AppError::changed)?;
    let files = match obj.get("files") {
        Some(Value::Array(arr)) => arr.as_slice(),
        Some(Value::Null) => &[],
        _ => return Err(AppError::changed()),
    };
    let total = match obj.get("hits") {
        Some(v) => non_negative_u64(Some(v))?,
        None => files.len() as u64,
    };
    let next = obj
        .get("next")
        .and_then(Value::as_i64)
        .and_then(|n| u64::try_from(n).ok());

    let mut hits = Vec::with_capacity(files.len());
    for entry in files {
        let id = non_empty_str(entry.get("doc_id").or_else(|| entry.get("docid")))?;
        validate_bhpan_doc_id(&id).map_err(|_| AppError::changed())?;
        let basename = entry
            .get("basename")
            .and_then(Value::as_str)
            .unwrap_or("")
            .trim();
        let extension = entry.get("extension").and_then(Value::as_str).unwrap_or("");
        let fallback_name = entry
            .get("name")
            .and_then(Value::as_str)
            .map(str::trim)
            .unwrap_or("");
        let combined = if basename.is_empty() {
            fallback_name.to_owned()
        } else {
            format!("{basename}{extension}")
        };
        if combined.is_empty() {
            return Err(AppError::changed());
        }
        let raw_size = entry.get("size").and_then(Value::as_i64);
        let is_folder = raw_size == Some(-1)
            || entry
                .get("type")
                .and_then(Value::as_str)
                .is_some_and(|t| t.eq_ignore_ascii_case("folder") || t.eq_ignore_ascii_case("dir"));
        let size_bytes = if is_folder {
            None
        } else {
            raw_size.and_then(|n| u64::try_from(n).ok())
        };
        let scope = entry
            .get("doc_lib_type")
            .and_then(Value::as_str)
            .and_then(scope_from_doc_lib_type)
            .unwrap_or(BhpanScope::Personal);
        let parent_path = entry
            .get("parent_path")
            .and_then(Value::as_str)
            .map(str::trim)
            .unwrap_or("")
            .to_owned();
        let highlight_name = entry
            .get("highlight")
            .and_then(|h| h.get("basename"))
            .and_then(Value::as_array)
            .and_then(|arr| arr.first())
            .and_then(Value::as_str)
            .map(strip_highlight_tags)
            .filter(|s| !s.is_empty());

        hits.push(BhpanSearchHit {
            item: BhpanItem {
                id,
                name: combined,
                kind: if is_folder {
                    BhpanItemKind::Folder
                } else {
                    BhpanItemKind::File
                },
                size_bytes,
                created_at: entry.get("created_at").and_then(parse_timestamp_seconds),
                modified_at: entry.get("modified_at").and_then(parse_timestamp_seconds),
                scope,
                parent_path: (!parent_path.is_empty()).then(|| parent_path.clone()),
                rev: entry
                    .get("rev")
                    .and_then(Value::as_str)
                    .filter(|s| !s.is_empty())
                    .map(str::to_owned),
            },
            parent_path,
            highlight_name,
        });
    }

    let has_more = match next {
        Some(n) => n < total && !hits.is_empty(),
        None => (hits.len() as u64) < total,
    };

    Ok(BhpanSearchResult {
        hits,
        total,
        has_more,
    })
}

/// Parses `POST /api/efast/v1/file/getsuggestname`.
pub fn parse_suggest_name(value: &Value) -> Result<String, AppError> {
    non_empty_str(value.get("name"))
}

/// Parses `GET /api/shared-link/v1/links/{id}`.
pub fn parse_share_link_meta(value: &Value) -> Result<ShareLinkMeta, AppError> {
    let obj = value.as_object().ok_or_else(AppError::changed)?;
    let password_required = obj
        .get("password_required")
        .and_then(Value::as_bool)
        .ok_or_else(AppError::changed)?;
    let title = obj
        .get("title")
        .and_then(Value::as_str)
        .map(str::trim)
        .unwrap_or("")
        .to_owned();
    let expires_at = obj
        .get("expires_at")
        .and_then(Value::as_str)
        .map(str::trim)
        .filter(|s| !s.is_empty() && !s.starts_with("1970-01-01"))
        .map(str::to_owned);
    let is_anonymous = obj
        .get("type")
        .and_then(Value::as_str)
        .is_none_or(|t| t.eq_ignore_ascii_case("anonymous"));

    Ok(ShareLinkMeta {
        title,
        password_required,
        expires_at,
        is_anonymous,
    })
}

/// Parses `GET /api/efast/v1/entry-item` (strict single-element array for a share root).
pub fn parse_entry_item(value: &Value) -> Result<BhpanItem, AppError> {
    let entries = value.as_array().ok_or_else(AppError::changed)?;
    if entries.len() != 1 {
        return Err(AppError::changed());
    }
    let entry = &entries[0];
    let id = non_empty_str(entry.get("id").or_else(|| entry.get("docid")))?;
    validate_bhpan_doc_id(&id).map_err(|_| AppError::changed())?;
    let raw_name = non_empty_str(entry.get("name"))?;
    let name = raw_name
        .rsplit(['\\', '/'])
        .find(|part| !part.is_empty())
        .unwrap_or(&raw_name)
        .to_owned();

    let raw_size = entry.get("size").and_then(Value::as_i64);
    let type_str = entry.get("type").and_then(Value::as_str);
    let is_folder = match (type_str, raw_size) {
        (Some(t), _) if t.eq_ignore_ascii_case("file") => false,
        (Some(t), _) if t.eq_ignore_ascii_case("folder") || t.eq_ignore_ascii_case("dir") => true,
        (_, Some(n)) if n >= 0 => false,
        _ => true,
    };
    let size_bytes = if is_folder {
        None
    } else {
        match raw_size {
            Some(n) if n >= 0 => Some(u64::try_from(n).map_err(|_| AppError::changed())?),
            None => None,
            Some(_) => return Err(AppError::changed()),
        }
    };

    Ok(BhpanItem {
        id,
        name,
        kind: if is_folder {
            BhpanItemKind::Folder
        } else {
            BhpanItemKind::File
        },
        size_bytes,
        created_at: entry.get("created_at").and_then(parse_timestamp_seconds),
        modified_at: entry.get("modified_at").and_then(parse_timestamp_seconds),
        scope: BhpanScope::ReceivedShare,
        parent_path: None,
        rev: entry
            .get("rev")
            .and_then(Value::as_str)
            .filter(|s| !s.is_empty())
            .map(str::to_owned),
    })
}

/// Parses `POST /api/eacp/v1/perm1/check` (`{"result": 0}` means granted).
pub fn parse_perm_check(value: &Value) -> Result<bool, AppError> {
    let result = value
        .get("result")
        .and_then(Value::as_i64)
        .ok_or_else(AppError::changed)?;
    Ok(result == 0)
}

/// Parses `POST /api/efast/v1/file/osdownload`.
pub fn parse_osdownload(value: &Value) -> Result<OsDownloadAuth, AppError> {
    let authrequest = value
        .get("authrequest")
        .and_then(Value::as_array)
        .ok_or_else(AppError::changed)?;
    if authrequest.len() < 2 {
        return Err(AppError::changed());
    }
    let method = authrequest[0]
        .as_str()
        .ok_or_else(AppError::changed)?
        .trim();
    if !method.eq_ignore_ascii_case("GET") {
        return Err(AppError::changed());
    }
    let url = authrequest[1]
        .as_str()
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .ok_or_else(AppError::changed)?
        .to_owned();

    let mut headers = Vec::new();
    for entry in authrequest.iter().skip(2) {
        let raw = entry.as_str().ok_or_else(AppError::changed)?;
        if let Some((k, v)) = split_colon_pair(raw) {
            headers.push((k, v));
        }
    }

    let name = value
        .get("name")
        .and_then(Value::as_str)
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .map(str::to_owned);
    let size = value
        .get("size")
        .and_then(Value::as_i64)
        .and_then(|n| u64::try_from(n).ok());

    Ok(OsDownloadAuth {
        name,
        size,
        url,
        headers,
    })
}

/// Parses `POST /api/efast/v1/file/predupload`.
pub fn parse_predupload(value: &Value) -> Result<bool, AppError> {
    value
        .get("match")
        .and_then(Value::as_bool)
        .ok_or_else(AppError::changed)
}

/// Parses `POST /api/efast/v1/file/dupload`.
pub fn parse_dupload(value: &Value) -> Result<bool, AppError> {
    value
        .get("success")
        .and_then(Value::as_bool)
        .ok_or_else(AppError::changed)
}

/// Parses `POST /api/efast/v1/file/osbeginupload` (with `reqmethod: "POST"`).
///
/// When `allow_empty_auth` is true (0-byte file upload), an empty `authrequest: []`
/// is accepted with `url: None` so the caller proceeds directly to `osendupload`.
pub fn parse_osbeginupload(
    value: &Value,
    allow_empty_auth: bool,
) -> Result<OsBeginUploadAuth, AppError> {
    let docid = non_empty_str(value.get("docid"))?;
    validate_bhpan_doc_id(&docid).map_err(|_| AppError::changed())?;
    let rev = non_empty_str(value.get("rev"))?;
    let authrequest = value
        .get("authrequest")
        .and_then(Value::as_array)
        .ok_or_else(AppError::changed)?;
    if authrequest.is_empty() && allow_empty_auth {
        return Ok(OsBeginUploadAuth {
            docid,
            rev,
            url: None,
            form_fields: Vec::new(),
        });
    }
    if authrequest.len() < 2 {
        return Err(AppError::changed());
    }
    let method = authrequest[0]
        .as_str()
        .ok_or_else(AppError::changed)?
        .trim();
    if !method.eq_ignore_ascii_case("POST") {
        return Err(AppError::changed());
    }
    let url = authrequest[1]
        .as_str()
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .ok_or_else(AppError::changed)?
        .to_owned();

    let mut form_fields = Vec::new();
    for entry in authrequest.iter().skip(2) {
        let raw = entry.as_str().ok_or_else(AppError::changed)?;
        let (k, v) = split_colon_pair(raw).ok_or_else(AppError::changed)?;
        form_fields.push((k, v));
    }

    Ok(OsBeginUploadAuth {
        docid,
        rev,
        url: Some(url),
        form_fields,
    })
}

/// Extracts a required non-empty `docid` from mutation responses (`dir/create`, `move`, `copy`).
pub fn parse_docid_field(value: &Value) -> Result<String, AppError> {
    let id = non_empty_str(value.get("docid"))?;
    validate_bhpan_doc_id(&id).map_err(|_| AppError::changed())?;
    Ok(id)
}

/// Normalizes AnyShare timestamps (RFC 3339 string, microseconds, milliseconds,
/// or Unix seconds) into Unix epoch seconds.
pub fn parse_timestamp_seconds(value: &Value) -> Option<i64> {
    match value {
        Value::Number(n) => {
            let raw = n.as_i64()?;
            if raw <= 0 {
                return None;
            }
            if raw >= 100_000_000_000_000 {
                // Microseconds (standard AnyShare `dir/list` format).
                Some(raw / 1_000_000)
            } else if raw >= 100_000_000_000 {
                // Milliseconds.
                Some(raw / 1_000)
            } else {
                Some(raw)
            }
        }
        Value::String(text) => {
            let trimmed = text.trim();
            if trimmed.is_empty() {
                return None;
            }
            if let Ok(dt) = DateTime::parse_from_rfc3339(trimmed) {
                let secs = dt.timestamp();
                return (secs > 0).then_some(secs);
            }
            if let Ok(naive) = NaiveDateTime::parse_from_str(trimmed, "%Y-%m-%d %H:%M:%S") {
                let secs = naive.and_utc().timestamp();
                return (secs > 0).then_some(secs);
            }
            None
        }
        _ => None,
    }
}

fn scope_from_doc_lib_type(raw: &str) -> Option<BhpanScope> {
    match raw.trim() {
        "user_doc_lib" => Some(BhpanScope::Personal),
        "shared_user_doc_lib" => Some(BhpanScope::Shared),
        "department_doc_lib" => Some(BhpanScope::Department),
        "custom_doc_lib" => Some(BhpanScope::Group),
        _ => None,
    }
}

fn default_scope_for_root_kind(kind: BhpanRootKind) -> BhpanScope {
    match kind {
        BhpanRootKind::All | BhpanRootKind::Personal => BhpanScope::Personal,
        BhpanRootKind::Shared => BhpanScope::Shared,
        BhpanRootKind::Department => BhpanScope::Department,
        BhpanRootKind::Group => BhpanScope::Group,
    }
}

fn split_colon_pair(raw: &str) -> Option<(String, String)> {
    let (k, v) = raw.split_once(':')?;
    let key = k.trim();
    if key.is_empty() || key.contains(['\r', '\n']) || v.contains(['\r', '\n']) {
        return None;
    }
    Some((key.to_owned(), v.trim().to_owned()))
}

fn strip_highlight_tags(raw: &str) -> String {
    // Strip AnyShare search highlight markup (`<em>`, `</em>`, `<span>`, etc.)
    // without executing or forwarding HTML.
    let mut out = String::with_capacity(raw.len());
    let mut in_tag = false;
    for ch in raw.chars() {
        match ch {
            '<' => in_tag = true,
            '>' => in_tag = false,
            _ if !in_tag => out.push(ch),
            _ => {}
        }
    }
    out.trim().to_owned()
}

fn non_empty_str(value: Option<&Value>) -> Result<String, AppError> {
    value
        .and_then(Value::as_str)
        .map(str::trim)
        .filter(|s| !s.is_empty())
        .map(str::to_owned)
        .ok_or_else(AppError::changed)
}

fn non_negative_u64(value: Option<&Value>) -> Result<u64, AppError> {
    let raw = value
        .and_then(Value::as_i64)
        .ok_or_else(AppError::changed)?;
    u64::try_from(raw).map_err(|_| AppError::changed())
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    #[test]
    fn quota_parses_valid_and_rejects_negative_or_missing() {
        let q = parse_quota(&json!({"allocated": 214748364800_u64, "used": 45678912345_u64}))
            .expect("valid quota");
        assert_eq!(q.allocated_bytes, 214_748_364_800);
        assert_eq!(q.used_bytes, 45_678_912_345);
        assert!(parse_quota(&json!({"allocated": -1, "used": 0})).is_err());
        assert!(parse_quota(&json!({"allocated": 100})).is_err());
    }

    #[test]
    fn sub_objects_parses_dirs_files_timestamps_and_marker() {
        let payload = json!({
            "dirs": [{
                "id": "gns://AAA/BBB",
                "name": "课程资料",
                "size": -1,
                "created_at": "2026-09-01T08:00:00Z",
                "modified_at": "2026-10-15T12:30:00+08:00"
            }],
            "files": [{
                "docid": "gns://AAA/CCC",
                "name": "实验报告.pdf",
                "size": 204800,
                "create_time": 1760000000000000_i64,
                "modified": 1760500000000000_i64,
                "rev": "REV123"
            }],
            "next_marker": "cursor-2"
        });
        let (items, marker) =
            parse_sub_objects(&payload, BhpanScope::Personal).expect("sub_objects");
        assert_eq!(items.len(), 2);
        assert_eq!(items[0].kind, BhpanItemKind::Folder);
        assert_eq!(items[0].size_bytes, None);
        assert!(items[0].created_at.is_some());
        assert!(items[0].modified_at.is_some());
        assert_eq!(items[1].kind, BhpanItemKind::File);
        assert_eq!(items[1].size_bytes, Some(204_800));
        assert_eq!(items[1].modified_at, Some(1_760_500_000));
        assert_eq!(items[1].rev.as_deref(), Some("REV123"));
        assert_eq!(marker.as_deref(), Some("cursor-2"));
    }

    #[test]
    fn search_result_combines_basename_extension_strips_markup_and_detects_folders() {
        let payload = json!({
            "hits": 25,
            "next": 2,
            "files": [
                {
                    "doc_id": "gns://AAA/F1",
                    "basename": "操作系统笔记",
                    "extension": ".pdf",
                    "parent_path": "个人文档/大三上",
                    "size": 102400,
                    "modified_at": 1760500000,
                    "doc_lib_type": "user_doc_lib",
                    "highlight": { "basename": ["<em>操作系统</em>笔记"] }
                },
                {
                    "doc_id": "gns://SH1/D1",
                    "basename": "课件合集",
                    "extension": "",
                    "parent_path": "共享文档",
                    "size": -1,
                    "modified_at": "2026-10-01T00:00:00Z",
                    "doc_lib_type": "shared_user_doc_lib"
                }
            ]
        });
        let result = parse_search_result(&payload).expect("search result");
        assert_eq!(result.total, 25);
        assert!(result.has_more);
        assert_eq!(result.hits.len(), 2);
        assert_eq!(result.hits[0].item.name, "操作系统笔记.pdf");
        assert_eq!(result.hits[0].item.scope, BhpanScope::Personal);
        assert_eq!(
            result.hits[0].highlight_name.as_deref(),
            Some("操作系统笔记")
        );
        assert_eq!(result.hits[1].item.kind, BhpanItemKind::Folder);
        assert_eq!(result.hits[1].item.scope, BhpanScope::Shared);
    }

    #[test]
    fn entry_item_requires_single_element_and_strips_owner_backslash_prefix() {
        let payload = json!([{
            "id": "gns://SHARE/ITEM1",
            "name": "张老师\\高等数学讲义",
            "created_at": "2026-09-01T00:00:00Z",
            "modified_at": "2026-09-02T00:00:00Z"
        }]);
        let item = parse_entry_item(&payload).expect("entry item");
        assert_eq!(item.name, "高等数学讲义");
        assert_eq!(item.kind, BhpanItemKind::Folder);
        assert_eq!(item.scope, BhpanScope::ReceivedShare);

        assert!(parse_entry_item(&json!([])).is_err());
        assert!(parse_entry_item(&json!([{}, {}])).is_err());

        // Missing size on file entry stays unknown (`None`), never fabricated as `Some(0)`.
        let file_unknown_size = parse_entry_item(&json!([{
            "id": "gns://SHARE/FILE1",
            "name": "syllabus.pdf",
            "type": "file"
        }]))
        .expect("file entry without size");
        assert_eq!(file_unknown_size.kind, BhpanItemKind::File);
        assert_eq!(file_unknown_size.size_bytes, None);

        // Go nil slices (`null`) for `dirs`/`files` parse as empty listing.
        let (null_items, marker) = parse_sub_objects(
            &json!({"dirs": null, "files": null, "next_marker": ""}),
            BhpanScope::Personal,
        )
        .expect("null slices");
        assert!(null_items.is_empty());
        assert!(marker.is_none());
    }

    #[test]
    fn osdownload_and_osbeginupload_validate_methods_and_redact_debug() {
        let dl = parse_osdownload(&json!({
            "name": "notes.pdf",
            "size": 1024,
            "authrequest": [
                "GET",
                "https://oss.example.edu/secret-sig",
                "x-amz-date: 20261218T000000Z",
                "x-meta:{\"a\": 1}"
            ]
        }))
        .expect("dl");
        assert_eq!(dl.headers.len(), 2);
        assert_eq!(dl.headers[1], ("x-meta".into(), "{\"a\": 1}".into()));
        assert!(!format!("{dl:?}").contains("secret-sig"));

        let up = parse_osbeginupload(
            &json!({
                "docid": "gns://AAA/NEW",
                "rev": "REV1",
                "authrequest": [
                    "POST",
                    "https://oss.example.edu/upload-secret",
                    "key: a/b/c",
                    "policy: base64policy"
                ]
            }),
            false,
        )
        .expect("up");
        assert_eq!(up.form_fields.len(), 2);
        assert!(up.url.is_some());
        assert!(!format!("{up:?}").contains("upload-secret"));

        // 0-byte upload may receive empty authrequest when `allow_empty_auth` is true,
        // while non-zero upload strictly rejects it.
        let empty_payload = json!({
            "docid": "gns://AAA/EMPTY",
            "rev": "REV0",
            "authrequest": []
        });
        assert!(parse_osbeginupload(&empty_payload, false).is_err());
        let empty_ok = parse_osbeginupload(&empty_payload, true).expect("zero-byte empty auth");
        assert!(empty_ok.url.is_none());

        // Reject PUT when POST is expected for zero-unfreeze single upload.
        assert!(parse_osbeginupload(
            &json!({
                "docid": "gns://AAA/NEW",
                "rev": "REV1",
                "authrequest": ["PUT", "https://oss.example.edu/upload"]
            }),
            false,
        )
        .is_err());
    }

    #[test]
    fn mutation_error_classification_keeps_conflicts_rejected_and_5xx_uncertain() {
        let dup = classify_mutation_error(
            403,
            r#"{"code":403002039,"cause":"duplicate","message":"raw"}"#,
            "新建文件夹",
        );
        assert_eq!(dup.state, MutationState::Rejected);
        assert!(dup.message.contains("同名"));
        assert!(!dup.message.contains("raw"));

        let server_err = classify_mutation_error(502, "<html>bad gateway</html>", "上传文件");
        assert_eq!(server_err.state, MutationState::Uncertain);
    }
}
