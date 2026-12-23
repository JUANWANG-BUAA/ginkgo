use super::{recovery::TrackedOwner, SchoolClient};
use crate::{
    adapters::exercise_http, auth::CredentialVault, foundation::http::HttpTransport, AppError,
};
use ginkgo_domain::{features::exercise::ExerciseCounts, ports::ExerciseSource};

impl<T: HttpTransport + Send + Sync, V: CredentialVault> ExerciseSource for SchoolClient<T, V> {
    async fn exercise_counts(&self) -> Result<ExerciseCounts, AppError> {
        let owner = TrackedOwner::capture(self)?;
        let result = exercise_http::load(&self.session, || owner.check(self)).await;
        owner.check(self)?;
        result
    }
}
