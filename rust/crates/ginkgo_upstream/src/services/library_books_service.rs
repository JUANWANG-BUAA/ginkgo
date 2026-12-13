//! Public catalogue reads. No cache, no personal data, no write endpoint:
//! each search is an explicit user action and holdings are fetched on demand.
use super::{public_client, SchoolClient};
use crate::{auth::CredentialVault, foundation::http::HttpTransport, AppError};
pub use ginkgo_domain::features::library_books::{BookHolding, BookPage};
use ginkgo_domain::ports::LibraryCatalogSource;

impl<T: HttpTransport + Send + Sync, V: CredentialVault> LibraryCatalogSource
    for SchoolClient<T, V>
{
    async fn search_books(
        &self,
        query: String,
        page: i64,
        sort: String,
        descending: bool,
    ) -> Result<BookPage, AppError> {
        public_client::search_books_on(
            &self.session,
            self.preference().into(),
            query,
            page,
            sort,
            descending,
        )
        .await
    }

    async fn book_holdings(&self, bib_id: String) -> Result<Vec<BookHolding>, AppError> {
        public_client::book_holdings_on(&self.session, self.preference().into(), bib_id).await
    }
}
