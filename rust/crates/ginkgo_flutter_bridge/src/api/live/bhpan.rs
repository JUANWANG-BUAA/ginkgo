//! Account-bound BUAA Cloud Drive bridge (`bhpan.buaa.edu.cn`, AnyShare 7.0.6.3).
//!
//! OAuth Bearer tokens, received-share link tokens, and signed dynamic object
//! storage URLs stay strictly in Rust memory and never cross FFI. Mutations use
//! an independent single-flight lock (`BHPAN_WRITE`) and `with_session_submit`
//! so slow directory reads never block writes while double taps reject locally.
use super::*;
use ginkgo_core::features::{
    bhpan::{
        validate_bhpan_doc_id, validate_bhpan_name, BhpanDirListing, BhpanDirSize, BhpanItem,
        BhpanItemKind, BhpanQuota, BhpanReceivedShare, BhpanRootKind, BhpanScope, BhpanSearchHit,
        BhpanSearchResult, BHPAN_SINGLE_UPLOAD_MAX_BYTES,
    },
    mutation::MutationOutcome,
};
use std::time::Duration;

#[derive(Clone, Copy)]
pub enum BhpanRootKindDto {
    All,
    Personal,
    Shared,
    Department,
    Group,
}

#[derive(Clone, Copy)]
pub enum BhpanItemKindDto {
    Folder,
    File,
}

#[derive(Clone, Copy)]
pub enum BhpanScopeDto {
    Personal,
    Shared,
    Department,
    Group,
    ReceivedShare,
    Recycle,
}

pub struct BhpanQuotaDto {
    pub allocated_bytes: i64,
    pub used_bytes: i64,
}

pub struct BhpanItemDto {
    pub id: String,
    pub name: String,
    pub kind: BhpanItemKindDto,
    pub size_bytes: Option<i64>,
    pub created_at: Option<i64>,
    pub modified_at: Option<i64>,
    pub scope: BhpanScopeDto,
    pub parent_path: Option<String>,
    pub rev: Option<String>,
}

pub struct BhpanDirListingDto {
    pub items: Vec<BhpanItemDto>,
    pub complete: bool,
    pub total_hint: Option<i64>,
}

pub struct BhpanDirSizeDto {
    pub folders: i64,
    pub files: i64,
    pub total_bytes: i64,
}

pub struct BhpanSearchHitDto {
    pub item: BhpanItemDto,
    pub parent_path: String,
    pub highlight_name: Option<String>,
}

pub struct BhpanSearchResultDto {
    pub hits: Vec<BhpanSearchHitDto>,
    pub total: i64,
    pub has_more: bool,
}

pub struct BhpanReceivedShareDto {
    pub share_id: String,
    pub title: String,
    pub root: BhpanItemDto,
    pub password_required: bool,
    pub can_download: bool,
    pub can_save: bool,
    pub can_upload: bool,
    pub expires_at: Option<String>,
}

pub struct BhpanQuotaResponse {
    pub quota: Option<BhpanQuotaDto>,
    pub failure: Option<FailureCode>,
    pub failure_detail: Option<String>,
}

pub struct BhpanRootsResponse {
    pub roots: Vec<BhpanItemDto>,
    pub failure: Option<FailureCode>,
    pub failure_detail: Option<String>,
}

pub struct BhpanDirResponse {
    pub listing: Option<BhpanDirListingDto>,
    pub failure: Option<FailureCode>,
    pub failure_detail: Option<String>,
}

pub struct BhpanDirSizeResponse {
    pub size: Option<BhpanDirSizeDto>,
    pub failure: Option<FailureCode>,
    pub failure_detail: Option<String>,
}

pub struct BhpanSearchResponse {
    pub result: Option<BhpanSearchResultDto>,
    pub failure: Option<FailureCode>,
    pub failure_detail: Option<String>,
}

pub struct BhpanSuggestNameResponse {
    pub suggested_name: Option<String>,
    pub failure: Option<FailureCode>,
    pub failure_detail: Option<String>,
}

pub struct BhpanShareOpenResponse {
    pub share: Option<BhpanReceivedShareDto>,
    pub password_required: bool,
    pub failure: Option<FailureCode>,
    pub message: Option<String>,
}

pub struct BhpanDownloadResponse {
    pub name: Option<String>,
    pub bytes: Option<Vec<u8>>,
    pub failure: Option<FailureCode>,
    pub failure_detail: Option<String>,
}

static BHPAN_WRITE: tokio::sync::Mutex<()> = tokio::sync::Mutex::const_new(());

fn saturating_i64(value: u64) -> i64 {
    i64::try_from(value).unwrap_or(i64::MAX)
}

fn to_domain_root_kind(dto: BhpanRootKindDto) -> BhpanRootKind {
    match dto {
        BhpanRootKindDto::All => BhpanRootKind::All,
        BhpanRootKindDto::Personal => BhpanRootKind::Personal,
        BhpanRootKindDto::Shared => BhpanRootKind::Shared,
        BhpanRootKindDto::Department => BhpanRootKind::Department,
        BhpanRootKindDto::Group => BhpanRootKind::Group,
    }
}

fn to_domain_scope(dto: BhpanScopeDto) -> BhpanScope {
    match dto {
        BhpanScopeDto::Personal => BhpanScope::Personal,
        BhpanScopeDto::Shared => BhpanScope::Shared,
        BhpanScopeDto::Department => BhpanScope::Department,
        BhpanScopeDto::Group => BhpanScope::Group,
        BhpanScopeDto::ReceivedShare => BhpanScope::ReceivedShare,
        BhpanScopeDto::Recycle => BhpanScope::Recycle,
    }
}

fn from_domain_scope(scope: BhpanScope) -> BhpanScopeDto {
    match scope {
        BhpanScope::Personal => BhpanScopeDto::Personal,
        BhpanScope::Shared => BhpanScopeDto::Shared,
        BhpanScope::Department => BhpanScopeDto::Department,
        BhpanScope::Group => BhpanScopeDto::Group,
        BhpanScope::ReceivedShare => BhpanScopeDto::ReceivedShare,
        BhpanScope::Recycle => BhpanScopeDto::Recycle,
    }
}

fn quota_dto(quota: BhpanQuota) -> BhpanQuotaDto {
    BhpanQuotaDto {
        allocated_bytes: saturating_i64(quota.allocated_bytes),
        used_bytes: saturating_i64(quota.used_bytes),
    }
}

fn item_dto(item: BhpanItem) -> BhpanItemDto {
    BhpanItemDto {
        id: item.id,
        name: item.name,
        kind: match item.kind {
            BhpanItemKind::Folder => BhpanItemKindDto::Folder,
            BhpanItemKind::File => BhpanItemKindDto::File,
        },
        size_bytes: item.size_bytes.map(saturating_i64),
        created_at: item.created_at,
        modified_at: item.modified_at,
        scope: from_domain_scope(item.scope),
        parent_path: item.parent_path,
        rev: item.rev,
    }
}

fn listing_dto(listing: BhpanDirListing) -> BhpanDirListingDto {
    BhpanDirListingDto {
        items: listing.items.into_iter().map(item_dto).collect(),
        complete: listing.complete,
        total_hint: listing.total_hint.map(saturating_i64),
    }
}

fn size_dto(size: BhpanDirSize) -> BhpanDirSizeDto {
    BhpanDirSizeDto {
        folders: saturating_i64(size.folders),
        files: saturating_i64(size.files),
        total_bytes: saturating_i64(size.total_bytes),
    }
}

fn search_hit_dto(hit: BhpanSearchHit) -> BhpanSearchHitDto {
    BhpanSearchHitDto {
        item: item_dto(hit.item),
        parent_path: hit.parent_path,
        highlight_name: hit.highlight_name,
    }
}

fn search_result_dto(result: BhpanSearchResult) -> BhpanSearchResultDto {
    BhpanSearchResultDto {
        hits: result.hits.into_iter().map(search_hit_dto).collect(),
        total: saturating_i64(result.total),
        has_more: result.has_more,
    }
}

fn share_dto(share: BhpanReceivedShare) -> BhpanReceivedShareDto {
    BhpanReceivedShareDto {
        share_id: share.share_id,
        title: share.title,
        root: item_dto(share.root),
        password_required: share.password_required,
        can_download: share.can_download,
        can_save: share.can_save,
        can_upload: share.can_upload,
        expires_at: share.expires_at,
    }
}

fn map_submit_outcome(outcome: SubmitOutcome<MutationOutcome>) -> MutationResponse {
    match outcome {
        SubmitOutcome::Completed(result) => mutation_response(result),
        SubmitOutcome::GateTimeout => MutationResponse {
            state: "notSubmitted".into(),
            message: "当前会话忙，未发送云盘请求，请稍后重试".into(),
        },
        SubmitOutcome::InFlightTimeout => MutationResponse {
            state: "uncertain".into(),
            message: "云盘写入请求超时，结果待核实；请刷新目录核对，勿重复提交".into(),
        },
    }
}

pub async fn load_bhpan_quota(expected_account: String) -> BhpanQuotaResponse {
    let result = with_session_read(|| async {
        let s = bound_service(&expected_account)?;
        s.load_bhpan_quota().await
    })
    .await;
    match result {
        Ok(quota) => BhpanQuotaResponse {
            quota: Some(quota_dto(quota)),
            failure: None,
            failure_detail: None,
        },
        Err(error) => {
            let (code, detail) = failure(&error);
            BhpanQuotaResponse {
                quota: None,
                failure: code,
                failure_detail: detail,
            }
        }
    }
}

pub async fn load_bhpan_roots(
    expected_account: String,
    kind: BhpanRootKindDto,
) -> BhpanRootsResponse {
    let domain_kind = to_domain_root_kind(kind);
    let result = with_session_read(|| async {
        let s = bound_service(&expected_account)?;
        s.load_bhpan_roots(domain_kind).await
    })
    .await;
    match result {
        Ok(roots) => BhpanRootsResponse {
            roots: roots.into_iter().map(item_dto).collect(),
            failure: None,
            failure_detail: None,
        },
        Err(error) => {
            let (code, detail) = failure(&error);
            BhpanRootsResponse {
                roots: vec![],
                failure: code,
                failure_detail: detail,
            }
        }
    }
}

pub async fn list_bhpan_dir(
    expected_account: String,
    folder_id: String,
    scope: BhpanScopeDto,
) -> BhpanDirResponse {
    let domain_scope = to_domain_scope(scope);
    let result = with_session_read(|| async {
        let s = bound_service(&expected_account)?;
        s.list_bhpan_dir(&folder_id, domain_scope).await
    })
    .await;
    match result {
        Ok(listing) => BhpanDirResponse {
            listing: Some(listing_dto(listing)),
            failure: None,
            failure_detail: None,
        },
        Err(error) => {
            let (code, detail) = failure(&error);
            BhpanDirResponse {
                listing: None,
                failure: code,
                failure_detail: detail,
            }
        }
    }
}

pub async fn stat_bhpan_dir(
    expected_account: String,
    folder_id: String,
    scope: BhpanScopeDto,
) -> BhpanDirSizeResponse {
    let domain_scope = to_domain_scope(scope);
    let result = with_session_read(|| async {
        let s = bound_service(&expected_account)?;
        s.stat_bhpan_dir(&folder_id, domain_scope).await
    })
    .await;
    match result {
        Ok(size) => BhpanDirSizeResponse {
            size: Some(size_dto(size)),
            failure: None,
            failure_detail: None,
        },
        Err(error) => {
            let (code, detail) = failure(&error);
            BhpanDirSizeResponse {
                size: None,
                failure: code,
                failure_detail: detail,
            }
        }
    }
}

pub async fn search_bhpan_files(
    expected_account: String,
    query: String,
    scope_folder_id: Option<String>,
) -> BhpanSearchResponse {
    let result = with_session_read(|| async {
        let s = bound_service(&expected_account)?;
        s.search_bhpan_files(&query, scope_folder_id.as_deref())
            .await
    })
    .await;
    match result {
        Ok(res) => BhpanSearchResponse {
            result: Some(search_result_dto(res)),
            failure: None,
            failure_detail: None,
        },
        Err(error) => {
            let (code, detail) = failure(&error);
            BhpanSearchResponse {
                result: None,
                failure: code,
                failure_detail: detail,
            }
        }
    }
}

pub async fn suggest_bhpan_name(
    expected_account: String,
    parent_id: String,
    name: String,
) -> BhpanSuggestNameResponse {
    let result = with_session_read(|| async {
        let s = bound_service(&expected_account)?;
        s.suggest_bhpan_name(&parent_id, &name).await
    })
    .await;
    match result {
        Ok(suggested) => BhpanSuggestNameResponse {
            suggested_name: Some(suggested),
            failure: None,
            failure_detail: None,
        },
        Err(error) => {
            let (code, detail) = failure(&error);
            BhpanSuggestNameResponse {
                suggested_name: None,
                failure: code,
                failure_detail: detail,
            }
        }
    }
}

pub async fn open_bhpan_share(
    expected_account: String,
    share_id: String,
    password: Option<String>,
) -> BhpanShareOpenResponse {
    let result = with_session_read(|| async {
        let s = bound_service(&expected_account)?;
        s.open_bhpan_share(&share_id, password.as_deref()).await
    })
    .await;
    match result {
        Ok(share) => BhpanShareOpenResponse {
            share: Some(share_dto(share)),
            password_required: false,
            failure: None,
            message: None,
        },
        Err(error) => {
            let detail = error.detail.as_deref();
            let (code, _) = failure(&error);
            let (password_required, message) = match detail {
                Some("bhpan_share_password_required") => {
                    (true, Some("该分享需要提取码，请输入提取码后重试".into()))
                }
                Some("bhpan_share_password_wrong") => {
                    (true, Some("提取码不正确，请核对后重试".into()))
                }
                Some("bhpan_share_not_found") => (false, Some("分享链接不存在或已过期".into())),
                Some("bhpan_share_realname_unsupported") => (
                    false,
                    Some("暂不支持校内实名定向分享，请前往北航云盘网页端打开".into()),
                ),
                _ => (false, None),
            };
            BhpanShareOpenResponse {
                share: None,
                password_required,
                failure: code,
                message,
            }
        }
    }
}

pub async fn download_bhpan_file(
    expected_account: String,
    item_id: String,
    scope: BhpanScopeDto,
) -> BhpanDownloadResponse {
    let domain_scope = to_domain_scope(scope);
    let result = with_session_read_in(Duration::from_secs(90), || async {
        let s = bound_service(&expected_account)?;
        s.download_bhpan_file(&item_id, domain_scope).await
    })
    .await;
    match result {
        Ok(dl) => BhpanDownloadResponse {
            name: Some(dl.name),
            bytes: Some(dl.bytes),
            failure: None,
            failure_detail: None,
        },
        Err(error) => {
            let (code, detail) = failure(&error);
            BhpanDownloadResponse {
                name: None,
                bytes: None,
                failure: code,
                failure_detail: detail,
            }
        }
    }
}

pub async fn create_bhpan_dir(
    expected_account: String,
    parent_id: String,
    name: String,
) -> MutationResponse {
    if validate_bhpan_doc_id(&parent_id).is_err() || validate_bhpan_name(&name).is_err() {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "文件夹名称或目标目录无效，未创建".into(),
        };
    }
    let Ok(_write) = BHPAN_WRITE.try_lock() else {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "云盘写入操作正在处理，请勿重复提交".into(),
        };
    };
    let outcome = with_session_submit(|| async move {
        match bound_service(&expected_account) {
            Ok(s) => s.create_bhpan_dir(&parent_id, &name).await,
            Err(_) => MutationOutcome::not_submitted("账号已变化，未新建文件夹"),
        }
    })
    .await;
    map_submit_outcome(outcome)
}

fn to_domain_kind(dto: BhpanItemKindDto) -> BhpanItemKind {
    match dto {
        BhpanItemKindDto::Folder => BhpanItemKind::Folder,
        BhpanItemKindDto::File => BhpanItemKind::File,
    }
}

pub async fn rename_bhpan_item(
    expected_account: String,
    item_id: String,
    kind: BhpanItemKindDto,
    new_name: String,
) -> MutationResponse {
    if validate_bhpan_doc_id(&item_id).is_err() || validate_bhpan_name(&new_name).is_err() {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "新名称包含非法字符或目标无效，未重命名".into(),
        };
    }
    let Ok(_write) = BHPAN_WRITE.try_lock() else {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "云盘写入操作正在处理，请勿重复提交".into(),
        };
    };
    let domain_kind = to_domain_kind(kind);
    let outcome = with_session_submit(|| async move {
        match bound_service(&expected_account) {
            Ok(s) => s.rename_bhpan_item(&item_id, domain_kind, &new_name).await,
            Err(_) => MutationOutcome::not_submitted("账号已变化，未重命名"),
        }
    })
    .await;
    map_submit_outcome(outcome)
}

pub async fn move_bhpan_item(
    expected_account: String,
    item_id: String,
    kind: BhpanItemKindDto,
    dest_parent_id: String,
) -> MutationResponse {
    if validate_bhpan_doc_id(&item_id).is_err()
        || validate_bhpan_doc_id(&dest_parent_id).is_err()
        || item_id == dest_parent_id
    {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "移动参数无效，未提交".into(),
        };
    }
    let Ok(_write) = BHPAN_WRITE.try_lock() else {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "云盘写入操作正在处理，请勿重复提交".into(),
        };
    };
    let domain_kind = to_domain_kind(kind);
    let outcome = with_session_submit(|| async move {
        match bound_service(&expected_account) {
            Ok(s) => {
                s.move_bhpan_item(&item_id, domain_kind, &dest_parent_id)
                    .await
            }
            Err(_) => MutationOutcome::not_submitted("账号已变化，未移动条目"),
        }
    })
    .await;
    map_submit_outcome(outcome)
}

pub async fn copy_bhpan_item(
    expected_account: String,
    item_id: String,
    kind: BhpanItemKindDto,
    dest_parent_id: String,
    from_share: bool,
) -> MutationResponse {
    if validate_bhpan_doc_id(&item_id).is_err()
        || validate_bhpan_doc_id(&dest_parent_id).is_err()
        || item_id == dest_parent_id
    {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "复制或另存参数无效，未提交".into(),
        };
    }
    let Ok(_write) = BHPAN_WRITE.try_lock() else {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "云盘写入操作正在处理，请勿重复提交".into(),
        };
    };
    let domain_kind = to_domain_kind(kind);
    let outcome = with_session_submit(|| async move {
        match bound_service(&expected_account) {
            Ok(s) => {
                s.copy_bhpan_item(&item_id, domain_kind, &dest_parent_id, from_share)
                    .await
            }
            Err(_) => MutationOutcome::not_submitted("账号已变化，未复制或另存"),
        }
    })
    .await;
    map_submit_outcome(outcome)
}

pub async fn delete_bhpan_item(
    expected_account: String,
    item_id: String,
    kind: BhpanItemKindDto,
) -> MutationResponse {
    if validate_bhpan_doc_id(&item_id).is_err() {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "目标条目无效，未移入回收站".into(),
        };
    }
    let Ok(_write) = BHPAN_WRITE.try_lock() else {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "云盘写入操作正在处理，请勿重复提交".into(),
        };
    };
    let domain_kind = to_domain_kind(kind);
    let outcome = with_session_submit(|| async move {
        match bound_service(&expected_account) {
            Ok(s) => s.delete_bhpan_item(&item_id, domain_kind).await,
            Err(_) => MutationOutcome::not_submitted("账号已变化，未移入回收站"),
        }
    })
    .await;
    map_submit_outcome(outcome)
}

pub async fn upload_bhpan_file(
    expected_account: String,
    parent_id: String,
    scope: BhpanScopeDto,
    name: String,
    bytes: Vec<u8>,
) -> MutationResponse {
    let domain_scope = to_domain_scope(scope);
    if validate_bhpan_doc_id(&parent_id).is_err() || validate_bhpan_name(&name).is_err() {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "文件名或目标目录无效，未上传".into(),
        };
    }
    if domain_scope == BhpanScope::Recycle {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "回收站不支持上传文件".into(),
        };
    }
    if (bytes.len() as u64) > BHPAN_SINGLE_UPLOAD_MAX_BYTES {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "单文件超过 100 MiB 上限，当前暂不支持分片上传，请前往北航云盘网页端上传"
                .into(),
        };
    }
    let Ok(_write) = BHPAN_WRITE.try_lock() else {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "云盘上传或写入正在处理，请勿重复提交".into(),
        };
    };
    let outcome = with_session_submit(|| async move {
        match bound_service(&expected_account) {
            Ok(s) => {
                s.upload_bhpan_file(&parent_id, domain_scope, &name, bytes)
                    .await
            }
            Err(_) => MutationOutcome::not_submitted("账号已变化，未上传文件"),
        }
    })
    .await;
    map_submit_outcome(outcome)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test(start_paused = true)]
    async fn bhpan_write_rejects_invalid_inputs_and_busy_gate_without_submitting() {
        let bad_name = create_bhpan_dir("sy2501001".into(), "gns://R".into(), "a/b".into()).await;
        assert_eq!(bad_name.state, "notSubmitted");

        let bad_recycle = upload_bhpan_file(
            "sy2501001".into(),
            "gns://R".into(),
            BhpanScopeDto::Recycle,
            "a.pdf".into(),
            vec![1, 2, 3],
        )
        .await;
        assert_eq!(bad_recycle.state, "notSubmitted");

        let held = BHPAN_WRITE.lock().await;
        let busy = delete_bhpan_item(
            "sy2501001".into(),
            "gns://R/F1".into(),
            BhpanItemKindDto::File,
        )
        .await;
        assert_eq!(busy.state, "notSubmitted");
        drop(held);

        assert_eq!(
            map_submit_outcome(SubmitOutcome::GateTimeout).state,
            "notSubmitted"
        );
        assert_eq!(
            map_submit_outcome(SubmitOutcome::InFlightTimeout).state,
            "uncertain"
        );
    }
}
