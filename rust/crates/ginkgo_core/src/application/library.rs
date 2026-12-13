//! Library seat reservation, catalogue search, private loans, and campus stats
//! commands. Depend only on narrow business ports.
use super::*;
use crate::features::library_books::{BookHolding, BookPage};
use ginkgo_domain::features::library_loans::LibraryLoanPage;

impl<U: LibrarySource> Workspace<U> {
    pub async fn load_library_history(
        &self,
        page: i32,
        force_refresh: bool,
    ) -> Result<LibraryHistoryOutcome, AppError> {
        self.upstream
            .load_library_history(page, force_refresh)
            .await
    }
    pub async fn load_library_venues(
        &self,
        force_refresh: bool,
    ) -> Result<LibraryVenuesOutcome, AppError> {
        self.upstream.load_library_venues(force_refresh).await
    }
    pub async fn load_library_areas(&self, library_id: &str) -> Result<Vec<LibraryArea>, AppError> {
        self.upstream.load_library_areas(library_id).await
    }
    pub async fn load_library_slots(&self, area_id: &str) -> Result<Vec<LibrarySlot>, AppError> {
        self.upstream.load_library_slots(area_id).await
    }
    pub async fn load_library_seats(
        &self,
        area_id: &str,
        slot_id: &str,
        day: &str,
        start: &str,
        end: &str,
    ) -> Result<Vec<LibrarySeat>, AppError> {
        self.upstream
            .load_library_seats(area_id, slot_id, day, start, end)
            .await
    }
    pub async fn load_library_bookings(
        &self,
        force_refresh: bool,
    ) -> Result<LibraryBookingsOutcome, AppError> {
        self.upstream.load_library_bookings(force_refresh).await
    }
    pub async fn resolve_library_qr(
        &self,
        raw: &str,
    ) -> Result<crate::features::library::LibraryQrResolution, AppError> {
        self.upstream.resolve_library_qr(raw).await
    }
}

impl<U: LibraryMutationSource> Workspace<U> {
    pub async fn reserve_library_seat(
        &self,
        area_id: &str,
        seat_id: &str,
        slot: LibrarySlot,
    ) -> MutationOutcome {
        self.upstream
            .reserve_library_seat(area_id, seat_id, slot)
            .await
    }
    pub async fn perform_library_action(&self, booking_id: &str, action: &str) -> MutationOutcome {
        self.upstream
            .perform_library_action(booking_id, action)
            .await
    }
}

impl<U: LibraryCatalogSource> Workspace<U> {
    pub async fn search_library_books(
        &self,
        query: String,
        page: i64,
        sort: String,
        descending: bool,
    ) -> Result<BookPage, AppError> {
        self.upstream
            .search_books(query, page, sort, descending)
            .await
    }

    pub async fn load_book_holdings(&self, bib_id: String) -> Result<Vec<BookHolding>, AppError> {
        self.upstream.book_holdings(bib_id).await
    }
}

impl<U: LibraryLoansSource> Workspace<U> {
    pub async fn load_library_loans(&self, page: u32) -> Result<LibraryLoanPage, AppError> {
        if !(1..=100).contains(&page) {
            return Err(AppError::invalid());
        }
        self.upstream.library_loans(page).await
    }
}

impl<U: LibraryStatsSource> Workspace<U> {
    pub async fn load_library_stats(&self, force: bool) -> Result<LibraryStatsOutcome, AppError> {
        self.upstream.load_library_stats(force).await
    }
}
