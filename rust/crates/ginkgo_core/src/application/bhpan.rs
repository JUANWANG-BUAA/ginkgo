//! BUAA Cloud Drive application commands over narrow read/write ports.
use super::*;
use crate::features::bhpan::{
    select_bhpan_upload_channel, validate_bhpan_doc_id, validate_bhpan_name,
    validate_bhpan_search_query, validate_bhpan_share_id, BhpanDirListing, BhpanDirSize,
    BhpanDownloadBytes, BhpanItem, BhpanItemKind, BhpanQuota, BhpanReceivedShare, BhpanRootKind,
    BhpanScope, BhpanSearchResult,
};

impl<U: BhpanSource> Workspace<U> {
    pub async fn load_bhpan_quota(&self) -> Result<BhpanQuota, AppError> {
        self.upstream.load_bhpan_quota().await
    }

    pub async fn load_bhpan_roots(&self, kind: BhpanRootKind) -> Result<Vec<BhpanItem>, AppError> {
        self.upstream.load_bhpan_roots(kind).await
    }

    pub async fn list_bhpan_dir(
        &self,
        folder_id: &str,
        scope: BhpanScope,
    ) -> Result<BhpanDirListing, AppError> {
        validate_bhpan_doc_id(folder_id)?;
        self.upstream.list_bhpan_dir(folder_id, scope).await
    }

    pub async fn stat_bhpan_dir(
        &self,
        folder_id: &str,
        scope: BhpanScope,
    ) -> Result<BhpanDirSize, AppError> {
        validate_bhpan_doc_id(folder_id)?;
        self.upstream.stat_bhpan_dir(folder_id, scope).await
    }

    pub async fn search_bhpan_files(
        &self,
        query: &str,
        scope_folder_id: Option<&str>,
    ) -> Result<BhpanSearchResult, AppError> {
        let trimmed = validate_bhpan_search_query(query)?;
        if let Some(folder_id) = scope_folder_id {
            validate_bhpan_doc_id(folder_id)?;
        }
        self.upstream
            .search_bhpan_files(trimmed, scope_folder_id)
            .await
    }

    pub async fn suggest_bhpan_name(
        &self,
        parent_id: &str,
        name: &str,
    ) -> Result<String, AppError> {
        validate_bhpan_doc_id(parent_id)?;
        validate_bhpan_name(name)?;
        self.upstream.suggest_bhpan_name(parent_id, name).await
    }

    pub async fn open_bhpan_share(
        &self,
        share_id: &str,
        password: Option<&str>,
    ) -> Result<BhpanReceivedShare, AppError> {
        let id = validate_bhpan_share_id(share_id)?;
        let cleaned_password = password.map(str::trim).filter(|p| !p.is_empty());
        self.upstream.open_bhpan_share(id, cleaned_password).await
    }

    pub async fn download_bhpan_file(
        &self,
        item_id: &str,
        scope: BhpanScope,
    ) -> Result<BhpanDownloadBytes, AppError> {
        validate_bhpan_doc_id(item_id)?;
        if scope == BhpanScope::Recycle {
            return Err(AppError::invalid());
        }
        self.upstream.download_bhpan_file(item_id, scope).await
    }
}

impl<U: BhpanMutationSource> Workspace<U> {
    pub async fn create_bhpan_dir(&self, parent_id: &str, name: &str) -> MutationOutcome {
        if validate_bhpan_doc_id(parent_id).is_err() || validate_bhpan_name(name).is_err() {
            return MutationOutcome::not_submitted("文件夹名称或目标目录无效，未创建");
        }
        self.upstream.create_bhpan_dir(parent_id, name).await
    }

    pub async fn rename_bhpan_item(
        &self,
        item_id: &str,
        kind: BhpanItemKind,
        new_name: &str,
    ) -> MutationOutcome {
        if validate_bhpan_doc_id(item_id).is_err() || validate_bhpan_name(new_name).is_err() {
            return MutationOutcome::not_submitted("新名称包含非法字符或目标无效，未重命名");
        }
        self.upstream
            .rename_bhpan_item(item_id, kind, new_name)
            .await
    }

    pub async fn move_bhpan_item(
        &self,
        item_id: &str,
        kind: BhpanItemKind,
        dest_parent_id: &str,
    ) -> MutationOutcome {
        if validate_bhpan_doc_id(item_id).is_err() || validate_bhpan_doc_id(dest_parent_id).is_err()
        {
            return MutationOutcome::not_submitted("移动参数无效，未提交");
        }
        if item_id == dest_parent_id {
            return MutationOutcome::not_submitted("不能将文件夹移动到自身目录下");
        }
        self.upstream
            .move_bhpan_item(item_id, kind, dest_parent_id)
            .await
    }

    pub async fn copy_bhpan_item(
        &self,
        item_id: &str,
        kind: BhpanItemKind,
        dest_parent_id: &str,
        from_share: bool,
    ) -> MutationOutcome {
        if validate_bhpan_doc_id(item_id).is_err() || validate_bhpan_doc_id(dest_parent_id).is_err()
        {
            return MutationOutcome::not_submitted("复制参数无效，未提交");
        }
        if item_id == dest_parent_id {
            return MutationOutcome::not_submitted("不能将文件夹复制到自身目录下");
        }
        self.upstream
            .copy_bhpan_item(item_id, kind, dest_parent_id, from_share)
            .await
    }

    pub async fn delete_bhpan_item(&self, item_id: &str, kind: BhpanItemKind) -> MutationOutcome {
        if validate_bhpan_doc_id(item_id).is_err() {
            return MutationOutcome::not_submitted("目标条目无效，未移入回收站");
        }
        self.upstream.delete_bhpan_item(item_id, kind).await
    }

    pub async fn upload_bhpan_file(
        &self,
        parent_id: &str,
        scope: BhpanScope,
        name: &str,
        bytes: Vec<u8>,
    ) -> MutationOutcome {
        if validate_bhpan_doc_id(parent_id).is_err() || validate_bhpan_name(name).is_err() {
            return MutationOutcome::not_submitted("文件名或目标目录无效，未上传");
        }
        if select_bhpan_upload_channel(scope, bytes.len() as u64, false).is_err() {
            return MutationOutcome::not_submitted("回收站不支持上传文件");
        }
        self.upstream
            .upload_bhpan_file(parent_id, scope, name, bytes)
            .await
    }
}
