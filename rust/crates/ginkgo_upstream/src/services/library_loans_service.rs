//! Explicit private reads: no snapshots, background fetch, profile fetch or disk.
use super::{
    recovery::{RecoveryPolicy, TrackedOwner},
    SchoolClient,
};
use crate::{
    adapters::library_loans_http, auth::CredentialVault, foundation::http::HttpTransport, AppError,
};
use ginkgo_domain::{features::library_loans::LibraryLoanPage, ports::LibraryLoansSource};
impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    async fn read_library_loans_once(
        &self,
        owner: &TrackedOwner,
        page: u32,
    ) -> Result<LibraryLoanPage, AppError> {
        library_loans_http::establish(&self.session).await?;
        owner.check(self)?;
        let result = library_loans_http::load(&self.session, page).await;
        owner.check(self)?;
        result
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> LibraryLoansSource for SchoolClient<T, V> {
    async fn library_loans(&self, page: u32) -> Result<LibraryLoanPage, AppError> {
        if !(1..=100).contains(&page) {
            return Err(AppError::invalid());
        }
        let owner = TrackedOwner::capture(self)?;
        self.run_with_recovery(&owner, RecoveryPolicy::WEBVPN_ONLY, || {
            self.read_library_loans_once(&owner, page)
        })
        .await
    }
}
