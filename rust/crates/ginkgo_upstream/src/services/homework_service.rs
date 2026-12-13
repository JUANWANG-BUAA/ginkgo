//! SPOC read-only snapshots. Tokens stay inside Rust; no submission endpoints.
use super::{
    cache::SnapshotCache,
    recovery::{RecoveryPolicy, TrackedOwner},
    session_service::SchoolClient,
};
use crate::{
    adapters::homework_http,
    auth::CredentialVault,
    codecs::homework::{HomeworkData, HomeworkDetail},
    foundation::http::HttpTransport,
    AppError,
};
use ginkgo_domain::ports::*;

pub(crate) type HomeworkCache = SnapshotCache<String, HomeworkData>;
pub(crate) type HomeworkDetailCache = SnapshotCache<String, HomeworkDetail>;

pub use ginkgo_domain::ports::HomeworkDetailOutcome;
pub use ginkgo_domain::ports::HomeworkOutcome;

impl<T: HttpTransport + Send + Sync, V: CredentialVault> HomeworkSource for SchoolClient<T, V> {
    async fn load_homework(&self, force: bool) -> Result<HomeworkOutcome, AppError> {
        let owner = TrackedOwner::capture(self)?;
        self.read_snapshot_with_recovery(
            &self.modules.snapshots.homework,
            "current".to_owned(),
            force,
            &owner,
            RecoveryPolicy::WEBVPN_AND_ANY_SESSION,
            || homework_http::load(&self.session),
        )
        .await
    }

    async fn load_homework_detail(
        &self,
        id: &str,
        force: bool,
    ) -> Result<HomeworkDetailOutcome, AppError> {
        let owner = TrackedOwner::capture(self)?;
        // Public item IDs include the source namespace; upstream expects zyid only.
        let id = id.strip_prefix("spoc:").unwrap_or(id);
        self.read_snapshot_with_recovery(
            &self.modules.snapshots.homework_details,
            id.to_owned(),
            force,
            &owner,
            RecoveryPolicy::WEBVPN_AND_ANY_SESSION,
            || async {
                homework_http::load_detail(&self.session, id)
                    .await
                    .map(|mut data| {
                        data.source_url = Some(crate::endpoints::HOMEWORK_PORTAL.to_owned());
                        data
                    })
            },
        )
        .await
    }
}
