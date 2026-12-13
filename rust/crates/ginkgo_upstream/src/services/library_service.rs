//! booking.lib read-only use cases (API.md §5.2, §5.6).
//!
//! A rejected business token is rebuilt once. A gateway challenge on a read
//! uses the shared WebVPN recovery instead: the gateway did not reject the
//! library token. Failed refreshes retain the previous snapshot.
use super::{
    cache::now_shanghai,
    session_service::{is_library_login_error, SchoolClient},
};
use crate::{
    adapters::library_http,
    auth::{session::RouteMode, CredentialVault},
    codecs::{
        library::{LibraryArea, LibraryBooking, LibrarySeat, LibrarySlot},
        library_qr::{self, ParsedQrInput},
    },
    foundation::{http::HttpTransport, school_time},
    AppError,
};
use ginkgo_domain::{
    features::library::{
        match_booking_for_seat, pick_default_slot, LibraryQrKind, LibraryQrResolution,
    },
    ports::*,
};

const VENUES_KEY: &str = "venues";
const BOOKINGS_KEY: &str = "bookings";

pub use ginkgo_domain::ports::LibraryVenuesOutcome;

pub use ginkgo_domain::ports::LibraryBookingsOutcome;

pub use ginkgo_domain::ports::LibraryHistoryOutcome;

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    pub(crate) async fn library_token(&self) -> Result<String, AppError> {
        let cached = { self.identity.lock().library_token.clone() };
        if let Some(token) = cached {
            return Ok(token);
        }
        // Match UBAA loginMutex: only one CAS exchange may build the token.
        let _login = self.library_login_gate.lock().await;
        if let Some(token) = self.identity.lock().library_token.clone() {
            return Ok(token);
        }
        let account = self.current_account()?;
        let token = self.login_library().await?;
        if self.current_account()? != account {
            return Err(AppError::session_expired());
        }
        self.identity.lock().library_token = Some(token.clone());
        Ok(token)
    }

    fn invalidate_library_token(&self, rejected: &str) {
        let mut identity = self.identity.lock();
        let token = &mut identity.library_token;
        // A late failure only invalidates the credential actually used by that
        // request. A peer may already have completed a successful recovery.
        if token.as_deref() == Some(rejected) {
            *token = None;
        }
    }

    async fn login_library(&self) -> Result<String, AppError> {
        let first = match library_http::login(&self.session).await {
            Ok(token) => return Ok(token),
            Err(error) => error,
        };
        let routed_cas_expired =
            is_library_login_error(&first) && self.session.route() == RouteMode::WebVpn;
        if is_library_login_error(&first) && !routed_cas_expired {
            self.silent_login().await?;
            return library_http::login(&self.session).await;
        }
        if first.detail.as_deref() != Some("webvpn_login_required") && !routed_cas_expired {
            return Err(first);
        }
        self.ensure_webvpn_session().await?;
        library_http::login(&self.session).await
    }

    /// Retry only a business read, and only once. A library rejection invalidates
    /// the token used (never a peer's replacement). A gateway challenge leaves
    /// that token alone and recovers the already-selected WebVPN route.
    async fn library_retry<R, F, Fut>(&self, call: F) -> Result<R, AppError>
    where
        F: Fn(String) -> Fut,
        Fut: std::future::Future<Output = Result<R, AppError>>,
    {
        let token = self.library_token().await?;
        match call(token.clone()).await {
            Err(error) if is_library_login_error(&error) => self.invalidate_library_token(&token),
            Err(error)
                if error.detail.as_deref() == Some("webvpn_login_required")
                    && self.session.route() == RouteMode::WebVpn =>
            {
                self.ensure_webvpn_session().await?;
            }
            other => return other,
        }
        call(self.library_token().await?).await
    }

    async fn resolve_short_seat_code_with_recovery(
        &self,
        account: &str,
        code: &str,
    ) -> Result<(String, String), AppError> {
        let first = match library_http::resolve_short_seat_code(&self.session, code).await {
            Ok(ids) => return Ok(ids),
            Err(error) => error,
        };
        if self.current_account()? != account {
            return Err(AppError::session_expired());
        }
        let routed_cas_expired =
            is_library_login_error(&first) && self.session.route() == RouteMode::WebVpn;
        if is_library_login_error(&first) && !routed_cas_expired {
            self.silent_login().await?;
            if self.current_account()? != account {
                return Err(AppError::session_expired());
            }
            return library_http::resolve_short_seat_code(&self.session, code).await;
        }
        if first.detail.as_deref() == Some("webvpn_login_required") || routed_cas_expired {
            self.ensure_webvpn_session().await?;
            if self.current_account()? != account {
                return Err(AppError::session_expired());
            }
            return library_http::resolve_short_seat_code(&self.session, code).await;
        }
        Err(first)
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> LibrarySource for SchoolClient<T, V> {
    async fn load_library_history(
        &self,
        page: i32,
        force_refresh: bool,
    ) -> Result<LibraryHistoryOutcome, AppError> {
        let account = self.current_account()?;
        if page < 1 {
            return Err(AppError::invalid());
        }
        let snapshot = super::cache::read_with_snapshot_checked(
            &self.snapshots.library_history,
            page,
            force_refresh,
            self.library_retry(|token| async move {
                library_http::history(&self.session, &token, page, 40).await
            }),
            || {
                if self.current_account()? == account {
                    Ok(())
                } else {
                    Err(AppError::session_expired())
                }
            },
        )
        .await?;
        Ok(snapshot)
    }

    async fn load_library_venues(
        &self,
        force_refresh: bool,
    ) -> Result<LibraryVenuesOutcome, AppError> {
        let account = self.current_account()?;
        let day = school_time::beijing_day(&now_shanghai())?.local_date;
        let snapshot = super::cache::read_with_snapshot_checked(
            &self.snapshots.library_venues,
            VENUES_KEY.to_owned(),
            force_refresh,
            self.library_retry(|token| {
                let day = day.clone();
                async move { library_http::venues(&self.session, &token, &day).await }
            }),
            || {
                if self.current_account()? == account {
                    Ok(())
                } else {
                    Err(AppError::session_expired())
                }
            },
        )
        .await?;
        Ok(LibraryVenuesOutcome {
            venues: snapshot.data,
            fetched_at: snapshot.fetched_at,
            from_cache: snapshot.from_cache,
            stale: snapshot.stale,
            failure: snapshot.failure,
        })
    }

    async fn load_library_areas(&self, library_id: &str) -> Result<Vec<LibraryArea>, AppError> {
        let account = self.current_account()?;
        if library_id.trim().is_empty() {
            return Err(AppError::invalid());
        }
        let day = school_time::beijing_day(&now_shanghai())?.local_date;
        let result = self
            .library_retry(|token| {
                let day = day.clone();
                async move { library_http::areas(&self.session, &token, library_id, &day).await }
            })
            .await;
        if self.current_account()? != account {
            return Err(AppError::session_expired());
        }
        result
    }

    async fn load_library_slots(&self, area_id: &str) -> Result<Vec<LibrarySlot>, AppError> {
        let account = self.current_account()?;
        if area_id.trim().is_empty() {
            return Err(AppError::invalid());
        }
        let result = self
            .library_retry(|token| async move {
                library_http::slots(&self.session, &token, area_id).await
            })
            .await;
        if self.current_account()? != account {
            return Err(AppError::session_expired());
        }
        result
    }

    async fn load_library_seats(
        &self,
        area_id: &str,
        slot_id: &str,
        day: &str,
        start: &str,
        end: &str,
    ) -> Result<Vec<LibrarySeat>, AppError> {
        let account = self.current_account()?;
        let slot = LibrarySlot {
            id: slot_id.trim().to_owned(),
            day: day.trim().to_owned(),
            start: start.trim().to_owned(),
            end: end.trim().to_owned(),
        };
        if area_id.trim().is_empty()
            || slot.id.is_empty()
            || slot.start.is_empty()
            || slot.end.is_empty()
            || chrono::NaiveDate::parse_from_str(&slot.day, "%Y-%m-%d").is_err()
        {
            return Err(AppError::invalid());
        }
        let result = self
            .library_retry(|token| {
                let slot = slot.clone();
                async move { library_http::seats(&self.session, &token, area_id, &slot).await }
            })
            .await;
        if self.current_account()? != account {
            return Err(AppError::session_expired());
        }
        result
    }

    async fn load_library_bookings(
        &self,
        force_refresh: bool,
    ) -> Result<LibraryBookingsOutcome, AppError> {
        let account = self.current_account()?;
        let snapshot = super::cache::read_with_snapshot_checked(
            &self.snapshots.library_bookings,
            BOOKINGS_KEY.to_owned(),
            force_refresh,
            self.library_retry(|token| async move {
                library_http::bookings(&self.session, &token).await
            }),
            || {
                if self.current_account()? == account {
                    Ok(())
                } else {
                    Err(AppError::session_expired())
                }
            },
        )
        .await?;
        Ok(LibraryBookingsOutcome {
            bookings: snapshot.data,
            fetched_at: snapshot.fetched_at,
            from_cache: snapshot.from_cache,
            stale: snapshot.stale,
            failure: snapshot.failure,
        })
    }

    async fn resolve_library_qr(&self, raw: &str) -> Result<LibraryQrResolution, AppError> {
        let (area_id, seat_id, account) = match library_qr::parse_qr_input(raw) {
            ParsedQrInput::BookIsbn(isbn) => return Ok(LibraryQrResolution::isbn(isbn)),
            ParsedQrInput::Unsupported => return Ok(LibraryQrResolution::unsupported()),
            ParsedQrInput::ShortSeatCode(code) => {
                let account = self.current_account()?;
                let resolved = self
                    .resolve_short_seat_code_with_recovery(&account, &code)
                    .await;
                if self.current_account()? != account {
                    return Err(AppError::session_expired());
                }
                let (area_id, seat_id) = resolved?;
                (area_id, seat_id, account)
            }
            ParsedQrInput::DirectSeat { area_id, seat_id } => {
                (area_id, seat_id, self.current_account()?)
            }
        };

        let (map_result, bookings_result) = tokio::join!(
            self.library_retry(|token| {
                let area_id = area_id.clone();
                async move { library_http::area_map(&self.session, &token, &area_id).await }
            }),
            self.library_retry(|token| async move {
                library_http::bookings(&self.session, &token).await
            }),
        );
        if self.current_account()? != account {
            return Err(AppError::session_expired());
        }
        let bookings = bookings_result?;

        let now = chrono::DateTime::parse_from_rfc3339(&now_shanghai())
            .map(|dt| dt.naive_local())
            .map_err(|_| AppError::changed())?;
        let active_bookings: Vec<LibraryBooking> = bookings
            .into_iter()
            .filter(|booking| booking.active_at(now))
            .collect();
        let has_exact_booking = active_bookings.iter().any(|booking| {
            booking.seat_id.as_deref() == Some(seat_id.as_str())
                && booking
                    .area_id
                    .as_deref()
                    .is_none_or(|aid| aid == area_id.as_str())
        });
        let (area_name, slots) = match map_result {
            Ok(map) => map,
            Err(err)
                if has_exact_booking
                    && !matches!(
                        err.code,
                        crate::ErrorCode::SessionExpired | crate::ErrorCode::AccessPolicyDenied
                    ) =>
            {
                (None, Vec::new())
            }
            Err(err) => return Err(err),
        };
        let default_slot = pick_default_slot(&slots, now).cloned();
        let seat = if let Some(ref slot) = default_slot {
            let seats = self
                .library_retry(|token| {
                    let area_id = area_id.clone();
                    let slot = slot.clone();
                    async move { library_http::seats(&self.session, &token, &area_id, &slot).await }
                })
                .await;
            if self.current_account()? != account {
                return Err(AppError::session_expired());
            }
            match seats {
                Ok(items) => items.into_iter().find(|item| item.id == seat_id),
                Err(err)
                    if has_exact_booking
                        && !matches!(
                            err.code,
                            crate::ErrorCode::SessionExpired | crate::ErrorCode::AccessPolicyDenied
                        ) =>
                {
                    None
                }
                Err(err) => return Err(err),
            }
        } else {
            None
        };
        let matched_booking = match_booking_for_seat(
            &active_bookings,
            &area_id,
            area_name.as_deref(),
            &seat_id,
            seat.as_ref(),
            now,
        );
        let message = if matched_booking.is_some() {
            "已匹配当前座位预约"
        } else if slots.is_empty() {
            "该区域当前暂无可预约时段"
        } else if seat.as_ref().is_some_and(|item| item.available) {
            "该座位当前可预约"
        } else if seat.is_some() {
            "该座位当前不可预约"
        } else {
            "未在当前区域找到该座位信息"
        }
        .to_owned();

        Ok(LibraryQrResolution {
            kind: LibraryQrKind::LibrarySeat,
            isbn: None,
            area_id: Some(area_id),
            area_name,
            seat_id: Some(seat_id),
            seat,
            slots,
            default_slot_id: default_slot.map(|slot| slot.id),
            matched_booking,
            active_bookings,
            message,
        })
    }
}

#[cfg(test)]
mod token_recovery_tests {
    use super::*;
    use crate::{auth::session::Session, auth::vault::MemoryVault, test_support::MockTransport};

    #[tokio::test]
    async fn late_expiry_must_not_erase_a_token_already_replaced_by_another_read() {
        let transport = MockTransport::default();
        let service = SchoolClient::new(Session::new(transport.clone()), MemoryVault::default());
        // Two reads used old-token. The first has already recovered; the late
        // response from the second is only evidence against old-token.
        service.identity.lock().library_token = Some("synthetic-new-token".into());
        service.invalidate_library_token("synthetic-old-token");
        let token = service.library_token().await.expect("reuse peer recovery");
        assert_eq!(token, "synthetic-new-token");
        assert_eq!(transport.request_count(), 0);
        service.invalidate_library_token("synthetic-new-token");
        assert!(service.identity.lock().library_token.is_none());
        // An earlier token cannot invalidate the absence of a token either.
        service.invalidate_library_token("synthetic-old-token");
        assert!(service.identity.lock().library_token.is_none());
    }
}
