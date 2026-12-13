//! Application facade over replaceable business ports. No school session/HTTP dependency.
pub use crate::cgyy_pending_store::{
    CgyyPendingStore, Pending as CgyyPendingState, PendingStore, SyncFileCgyyPendingStore,
};
use crate::{
    features::{
        library::{LibraryArea, LibrarySeat, LibrarySlot},
        mutation::MutationOutcome,
        schedule::Term,
    },
    AppError,
};
pub use ginkgo_domain::ports::*;
mod bykc_projection;
pub use bykc_projection::{project_catalog, BykcCatalogView};
pub mod tasks_service;

pub struct Workspace<U> {
    upstream: U,
}
impl<U> Workspace<U> {
    pub fn new(upstream: U) -> Self {
        Self { upstream }
    }
}

mod academic;
mod bykc;
mod campus_card;
mod campus_info;
mod cgyy;
mod checkin;
mod classroom;
mod graduate;
pub mod graduate_credit_map;
mod homework;
mod library;
mod library_books;
pub mod library_loans;
mod library_stats;
mod notices;
pub mod query_snapshots;
mod session;
mod shuttle;

pub mod evaluation;
pub mod finance;
mod learning;
pub mod network_account;
