//! Real-account bridge. Cookies, credentials and recovery stay in Rust; these
//! functions and domain submodules only map coarse use cases to stable DTOs.
use super::dto_mappers::{
    library_area, library_booking, library_seat, library_slot, library_venue,
};
use super::mirror::{
    CheckInQrResponse, CheckInResponse, ClassroomQuery, ClassroomResponse, ClassroomSort,
    FailureCode, GradeResponse, LibraryAreasResponse, LibraryBookingsResponse,
    LibrarySeatsResponse, LibrarySlotsResponse, LibraryVenuesResponse, ScheduleResponse,
    ScheduleTerm, TodayResponse,
};
use ginkgo_core::{
    application::{
        CheckInOutcome, ClassroomOutcome, ClassroomQueryInput, GradeOutcome, ScheduleOutcome,
        ScheduleQueryInput, SessionOutcome, SessionStatus, TodayOutcome,
    },
    features::classroom as classroom_domain,
    session::CaptchaChallenge,
    AppError,
};
use std::sync::OnceLock;

use mapping::*;
use runtime::*;

#[derive(Clone, Copy)]
pub enum RouteChoice {
    Automatic,
    Direct,
    WebVpn,
}

#[derive(Clone, Copy)]
pub enum SessionState {
    SignedOut,
    SignedIn,
    CaptchaRequired,
}

pub struct SessionResponse {
    pub state: SessionState,
    pub account: Option<String>,
    pub name: Option<String>,
    pub captcha_id: Option<String>,
    pub captcha_image_url: Option<String>,
    pub remembered: bool,
    pub route: Option<RouteChoice>,
    pub failure: Option<FailureCode>,
    pub failure_detail: Option<String>,
}

pub struct LiveScope {
    pub campus: i32,
    pub date: String,
    pub force_refresh: bool,
}

pub struct SavedCredentialResponse {
    pub account: Option<String>,
    pub password: Option<String>,
    pub failure: Option<FailureCode>,
}

pub struct BackgroundReminderRead {
    pub account: Option<String>,
    pub checkin: Option<CheckInResponse>,
    pub homework: Option<super::mirror::HomeworkResponse>,
    pub failure: Option<FailureCode>,
}

/// User-confirmed write. Never retries the mutation and never exposes raw upstream text.
/// The module gate rejects double taps rather than queuing a second write.
pub struct MutationResponse {
    pub state: String,
    pub message: String,
}

pub async fn login(
    account: String,
    password: String,
    captcha: Option<String>,
    remember: bool,
) -> SessionResponse {
    session::login(account, password, captcha, remember).await
}

pub async fn restore_session() -> SessionResponse {
    session::restore_session().await
}

/// Reads the single saved credential from the platform secure vault on a
/// blocking thread so the login form can pre-fill remembered credentials when
/// CAS requests a fresh captcha or session re-verification.
pub async fn load_saved_credential() -> SavedCredentialResponse {
    match with_session_read(|| async {
        if let Some(service) = SERVICE.get() {
            service.saved_credential().await
        } else {
            tokio::task::spawn_blocking(ginkgo_runtime::load_saved_credential)
                .await
                .map_err(|_| AppError::credential_store())?
        }
    })
    .await
    {
        Ok(Some((account, password))) => SavedCredentialResponse {
            account: Some(account),
            password: Some(password),
            failure: None,
        },
        Ok(None) => SavedCredentialResponse {
            account: None,
            password: None,
            failure: None,
        },
        Err(error) => SavedCredentialResponse {
            account: None,
            password: None,
            failure: Some(FailureCode::from(error.code)),
        },
    }
}

/// Local observation only: never initialize a client or probe the school.
pub async fn last_verified_route() -> Option<RouteChoice> {
    use ginkgo_core::application::RoutePreference;
    match SERVICE.get()?.verified_route()? {
        RoutePreference::Direct => Some(RouteChoice::Direct),
        RoutePreference::WebVpn => Some(RouteChoice::WebVpn),
        RoutePreference::Automatic => None,
    }
}

/// Explicit workspace action. Unlike login setup, never discards a valid session.
pub async fn switch_verified_route(
    expected_account: String,
    route: RouteChoice,
) -> Option<FailureCode> {
    let result = with_session_write(|| async {
        let service = bound_existing_service(&expected_account)?;
        service.switch_verified_route(route_preference(route)).await
    })
    .await;
    if result.is_ok() {
        sync_public_route(route);
    }
    result.err().map(|error| FailureCode::from(error.code))
}

/// Cookie-only reads; never calls the interactive/saved-password restore API.
pub async fn read_background_reminders(
    owner: String,
    checkin: bool,
    homework: bool,
) -> BackgroundReminderRead {
    background_reminders::read(owner, checkin, homework).await
}

pub async fn sign_out() -> SessionResponse {
    let response = session::sign_out().await;
    clear_public_cache();
    response
}

pub async fn set_route(route: RouteChoice) -> SessionResponse {
    let response = session::set_route(route).await;
    if response.failure.is_none() {
        sync_public_route(route);
    }
    response
}

pub async fn clear_cache() -> bool {
    let cleared = session::clear_cache().await;
    if cleared {
        clear_public_cache();
    }
    cleared
}

/// Device-acceptance diagnostic: write, read and delete one synthetic secret.
/// It never touches account credentials and returns only a boolean.
pub fn verify_credential_storage(account: String, secret: String) -> bool {
    session::verify_credential_storage(account, secret)
}

/// Public destination metadata; does not initialize an authenticated session.
#[flutter_rust_bridge::frb(sync)]
pub fn student_service_url(id: String) -> Option<String> {
    ginkgo_runtime::student_service_url(&id)
}

#[cfg(test)]
mod lifecycle_tests;

pub mod academic;
pub mod auth_challenge;
pub mod bhpan;
pub mod bykc;
pub mod campus_info;
pub mod cgyy;
pub mod checkin;
pub mod classroom;
pub mod cloud_print;
pub mod evaluation;
pub mod exercise;
pub mod finance;
pub mod graduate;
pub mod homework;
pub mod learning;
pub mod library;
pub mod library_loans;
pub mod network_account;
pub mod public_catalog;
pub mod snapshots;
pub mod tasks;
pub mod updates;

pub use auth_challenge::{load_login_challenge, LoginChallengeResponse};

mod background_reminders;
mod mapping;
mod runtime;
mod session;
pub mod upload_buffer;
