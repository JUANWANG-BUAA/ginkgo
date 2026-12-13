//! Stable library_stats business capability and values.
use crate::{features::library_stats::CampusStats, AppError};
pub type LibraryStatsOutcome = super::ReadSnapshot<Vec<CampusStats>>;

pub trait LibraryStatsSource: Send + Sync {
    fn load_library_stats(
        &self,
        force: bool,
    ) -> impl std::future::Future<Output = Result<LibraryStatsOutcome, AppError>> + Send;
}
