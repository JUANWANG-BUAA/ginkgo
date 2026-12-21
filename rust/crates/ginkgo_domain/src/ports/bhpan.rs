use crate::{
    features::{
        bhpan::{
            BhpanDirListing, BhpanDirSize, BhpanDownloadBytes, BhpanItem, BhpanItemKind,
            BhpanQuota, BhpanReceivedShare, BhpanRootKind, BhpanScope, BhpanSearchResult,
        },
        mutation::MutationOutcome,
    },
    AppError,
};

pub trait BhpanSource: Send + Sync {
    fn load_bhpan_quota(
        &self,
    ) -> impl std::future::Future<Output = Result<BhpanQuota, AppError>> + Send;

    fn load_bhpan_roots(
        &self,
        kind: BhpanRootKind,
    ) -> impl std::future::Future<Output = Result<Vec<BhpanItem>, AppError>> + Send;

    fn list_bhpan_dir(
        &self,
        folder_id: &str,
        scope: BhpanScope,
    ) -> impl std::future::Future<Output = Result<BhpanDirListing, AppError>> + Send;

    fn stat_bhpan_dir(
        &self,
        folder_id: &str,
        scope: BhpanScope,
    ) -> impl std::future::Future<Output = Result<BhpanDirSize, AppError>> + Send;

    fn search_bhpan_files(
        &self,
        query: &str,
        scope_folder_id: Option<&str>,
    ) -> impl std::future::Future<Output = Result<BhpanSearchResult, AppError>> + Send;

    fn suggest_bhpan_name(
        &self,
        parent_id: &str,
        name: &str,
    ) -> impl std::future::Future<Output = Result<String, AppError>> + Send;

    fn open_bhpan_share(
        &self,
        share_id: &str,
        password: Option<&str>,
    ) -> impl std::future::Future<Output = Result<BhpanReceivedShare, AppError>> + Send;

    fn download_bhpan_file(
        &self,
        item_id: &str,
        scope: BhpanScope,
    ) -> impl std::future::Future<Output = Result<BhpanDownloadBytes, AppError>> + Send;
}

pub trait BhpanMutationSource: Send + Sync {
    fn create_bhpan_dir(
        &self,
        parent_id: &str,
        name: &str,
    ) -> impl std::future::Future<Output = MutationOutcome> + Send;

    fn rename_bhpan_item(
        &self,
        item_id: &str,
        kind: BhpanItemKind,
        new_name: &str,
    ) -> impl std::future::Future<Output = MutationOutcome> + Send;

    fn move_bhpan_item(
        &self,
        item_id: &str,
        kind: BhpanItemKind,
        dest_parent_id: &str,
    ) -> impl std::future::Future<Output = MutationOutcome> + Send;

    fn copy_bhpan_item(
        &self,
        item_id: &str,
        kind: BhpanItemKind,
        dest_parent_id: &str,
        from_share: bool,
    ) -> impl std::future::Future<Output = MutationOutcome> + Send;

    fn delete_bhpan_item(
        &self,
        item_id: &str,
        kind: BhpanItemKind,
    ) -> impl std::future::Future<Output = MutationOutcome> + Send;

    fn upload_bhpan_file(
        &self,
        parent_id: &str,
        scope: BhpanScope,
        name: &str,
        bytes: Vec<u8>,
    ) -> impl std::future::Future<Output = MutationOutcome> + Send;
}
