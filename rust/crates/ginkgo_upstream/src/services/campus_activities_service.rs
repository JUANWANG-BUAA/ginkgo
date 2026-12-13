//! Public campus activities snapshot; failures preserve the prior snapshot.
use super::{public_client, SchoolClient};
use crate::{
    auth::CredentialVault, foundation::http::HttpTransport, services::cache::SnapshotCache,
    AppError,
};
use ginkgo_domain::{features::campus_activities::CampusActivities, ports::*};

pub(crate) type CampusActivitiesCache = SnapshotCache<String, CampusActivities>;

impl<T: HttpTransport + Send + Sync, V: CredentialVault> CampusActivitiesSource
    for SchoolClient<T, V>
{
    async fn load_campus_activities(
        &self,
        page: i32,
        force: bool,
    ) -> Result<CampusActivitiesOutcome, AppError> {
        public_client::load_campus_activities_on(
            &self.session,
            &self.modules.snapshots.activities,
            page,
            force,
        )
        .await
    }
}
