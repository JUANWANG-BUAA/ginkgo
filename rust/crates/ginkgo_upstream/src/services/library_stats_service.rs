use super::{cache::SnapshotCache, public_client, SchoolClient};
use crate::{
    auth::CredentialVault, codecs::library_stats::CampusStats, foundation::http::HttpTransport,
    AppError,
};
use ginkgo_domain::ports::*;
pub(crate) type LibraryStatsCache = SnapshotCache<String, Vec<CampusStats>>;
pub use ginkgo_domain::ports::LibraryStatsOutcome;

impl<T: HttpTransport + Send + Sync, V: CredentialVault> LibraryStatsSource for SchoolClient<T, V> {
    async fn load_library_stats(&self, force: bool) -> Result<LibraryStatsOutcome, AppError> {
        public_client::load_library_stats_on(
            &self.session,
            &self.modules.snapshots.library_stats,
            self.preference().into(),
            force,
        )
        .await
    }
}
