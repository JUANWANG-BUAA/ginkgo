use super::{cache::now_shanghai, session_service::SchoolClient};
use crate::{
    adapters::library_http,
    auth::CredentialVault,
    codecs::{library::LibrarySlot, library_mutation},
    foundation::http::HttpTransport,
};
use ginkgo_domain::{features::mutation::MutationOutcome, ports::*};
use serde_json::json;

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    fn invalidate_library_after_write(&self) {
        self.modules.snapshots.library_bookings.lock().clear();
        self.modules.snapshots.library_history.lock().clear();
        self.modules.snapshots.library_venues.lock().clear();
    }

    fn library_mutation_owner(
        &self,
    ) -> Result<(super::session_service::AccountOwner, i64), crate::AppError> {
        let identity = self.identity.lock();
        let account = identity
            .authenticated
            .as_ref()
            .ok_or_else(crate::AppError::session_expired)?
            .account
            .clone();
        Ok((
            super::session_service::AccountOwner {
                account,
                generation: identity.generation,
            },
            identity.persisted_started_at_ms,
        ))
    }

    /// Accepts a single in-lifetime silent_login generation bump for the same
    /// authenticated session, while still rejecting sign-out, account switch,
    /// or A -> B -> A re-authentication.
    fn refresh_library_owner(
        &self,
        owner: &mut super::session_service::AccountOwner,
        started_at: i64,
    ) -> Result<(), crate::AppError> {
        let identity = self.identity.lock();
        let current = identity
            .authenticated
            .as_ref()
            .ok_or_else(crate::AppError::session_expired)?;
        if current.account != owner.account || identity.persisted_started_at_ms != started_at {
            return Err(crate::AppError::session_expired());
        }
        if identity.generation == owner.generation
            || self.modules.is_silent_login_chain_with_identity(
                &owner.account,
                owner.generation,
                identity.generation,
                identity.active_route,
                identity.persisted_started_at_ms,
            )
        {
            owner.generation = identity.generation;
            Ok(())
        } else {
            Err(crate::AppError::session_expired())
        }
    }
}
impl<T: HttpTransport + Send + Sync, V: CredentialVault> LibraryMutationSource
    for SchoolClient<T, V>
{
    async fn reserve_library_seat(
        &self,
        area_id: &str,
        seat_id: &str,
        slot: LibrarySlot,
    ) -> MutationOutcome {
        // Bind the whole write to one identity. Today the FFI layer holds the
        // shared session gate for the duration, so an account switch cannot
        // interleave; this check makes the guarantee local instead of implicit,
        // so the port is safe for any caller and the rule is testable without
        // the bridge.
        let Ok((mut owner, started_at)) = self.library_mutation_owner() else {
            return MutationOutcome::not_submitted("请先登录，未提交预约");
        };
        // Revalidate the selected slot and seat from upstream before the single write.
        let Ok(slots) = self.load_library_slots(area_id).await else {
            return MutationOutcome::not_submitted("无法核对时段，未提交预约");
        };
        if self.refresh_library_owner(&mut owner, started_at).is_err() {
            return MutationOutcome::not_submitted("账号已变化，未提交预约");
        }
        if !slots.contains(&slot) {
            return MutationOutcome::not_submitted("预约时段已变化，请重新选择");
        }
        let Ok(seats) = self
            .load_library_seats(area_id, &slot.id, &slot.day, &slot.start, &slot.end)
            .await
        else {
            return MutationOutcome::not_submitted("无法核对座位，未提交预约");
        };
        if self.refresh_library_owner(&mut owner, started_at).is_err() {
            return MutationOutcome::not_submitted("账号已变化，未提交预约");
        }
        if !seats.iter().any(|s| s.id == seat_id && s.available) {
            return MutationOutcome::not_submitted("该座位已不可用，请重新选择");
        }
        let Some(segment) = slot.id.rsplit('/').next().filter(|s| !s.is_empty()) else {
            return MutationOutcome::not_submitted("时段无效，未提交预约");
        };
        let plain = json!({"seat_id":seat_id,"segment":segment,"day":slot.day,"start_time":"","end_time":""});
        let Ok(encrypted) = library_mutation::encrypt(&plain, &slot.day) else {
            return MutationOutcome::not_submitted("无法准备预约，未提交");
        };
        let Ok(token) = self.library_token().await else {
            return MutationOutcome::not_submitted("图书馆登录失效，未提交预约");
        };
        if self.refresh_library_owner(&mut owner, started_at).is_err()
            || self.check_account_owner(&owner).is_err()
        {
            return MutationOutcome::not_submitted("账号已变化，未提交预约");
        }
        let result = library_http::mutate(
            &self.session,
            &token,
            "space/confirm",
            &json!({"aesjson":encrypted}),
        )
        .await;
        self.invalidate_library_after_write();
        result
    }

    async fn perform_library_action(&self, booking_id: &str, action: &str) -> MutationOutcome {
        let Ok((mut owner, started_at)) = self.library_mutation_owner() else {
            return MutationOutcome::not_submitted("请先登录，未提交操作");
        };
        let snapshot = match self.load_library_bookings(true).await {
            Ok(snapshot) if snapshot.failure.is_none() => snapshot,
            _ => return MutationOutcome::not_submitted("无法核对当前预约，未提交操作"),
        };
        if self.refresh_library_owner(&mut owner, started_at).is_err() {
            return MutationOutcome::not_submitted("账号已变化，未提交操作");
        }
        let Some(booking) = snapshot.data.iter().find(|b| b.id == booking_id) else {
            return MutationOutcome::not_submitted("当前预约已变化，未提交操作");
        };
        let Ok(now) = chrono::DateTime::parse_from_rfc3339(&now_shanghai()) else {
            return MutationOutcome::not_submitted("本机时间无效，未提交操作");
        };
        if !booking.allows(action, now.naive_local()) {
            return MutationOutcome::not_submitted("该预约当前不支持此操作，请刷新核对");
        }
        let (path, body) = if action == "cancel" {
            let path = match booking.booking_type {
                Some(2) => "seminar/cancel",
                Some(3 | 4) => "space/studyCancel",
                _ => "space/cancel",
            };
            (path, json!({"id":booking_id}))
        } else {
            let path = match action {
                "signin" => "space/signin",
                "leave" => "space/leave",
                "checkout" => "space/checkout",
                _ => return MutationOutcome::not_submitted("操作无效，未提交"),
            };
            let Ok(encrypted) = library_mutation::encrypt(
                &json!({"id":booking_id,"points":{}}),
                &now.format("%Y-%m-%d").to_string(),
            ) else {
                return MutationOutcome::not_submitted("无法准备操作，未提交");
            };
            (path, json!({"aesjson":encrypted}))
        };
        let Ok(token) = self.library_token().await else {
            return MutationOutcome::not_submitted("图书馆登录失效，未提交操作");
        };
        if self.refresh_library_owner(&mut owner, started_at).is_err()
            || self.check_account_owner(&owner).is_err()
        {
            return MutationOutcome::not_submitted("账号已变化，未提交操作");
        }
        let result = library_http::mutate(&self.session, &token, path, &body).await;
        self.invalidate_library_after_write();
        result
    }
}
