use super::{public_client, SchoolClient};
use crate::{auth::CredentialVault, foundation::http::HttpTransport, AppError};
pub use ginkgo_domain::ports::NoticesOutcome;
use ginkgo_domain::ports::*;

impl<T: HttpTransport + Send + Sync, V: CredentialVault> NoticeSource for SchoolClient<T, V> {
    async fn load_notices(&self, force: bool) -> Result<NoticesOutcome, AppError> {
        public_client::load_notices_on(&self.session, &self.modules.snapshots.notices, force).await
    }
}
