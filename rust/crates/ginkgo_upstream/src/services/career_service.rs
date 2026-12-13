//! Public career events snapshot; failure preserves the old snapshot and time.
use super::{public_client, SchoolClient};
use crate::{
    auth::CredentialVault, foundation::http::HttpTransport, services::cache::SnapshotCache,
    AppError,
};
use ginkgo_domain::{features::career::CareerEvents, ports::*};

pub(crate) type CareerEventsCache = SnapshotCache<String, CareerEvents>;

impl<T: HttpTransport + Send + Sync, V: CredentialVault> CareerEventsSource for SchoolClient<T, V> {
    async fn load_career_events(
        &self,
        month: &str,
        force: bool,
    ) -> Result<CareerEventsOutcome, AppError> {
        public_client::load_career_events_on(
            &self.session,
            &self.modules.snapshots.career,
            month,
            force,
        )
        .await
    }
}
