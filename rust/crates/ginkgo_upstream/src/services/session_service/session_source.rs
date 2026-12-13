//! `SessionSource` 的客户端实现：登录挑战、状态、路由切换、登录/恢复/退出。
//!
//! 认证与会话状态全部留在这里；Flutter 只见粗粒度结果。字段可见性不变。

use super::{
    load_challenge_data, AuthenticatedIdentity, Identity, PendingLogin, PendingPurge, RouteMode,
    SchoolClient,
};
use crate::{
    auth::{self, CredentialVault, Credentials, LoginPage, LoginResult},
    foundation::{http::HttpTransport, mutex::lock_value},
    AppError, ErrorCode,
};
use ginkgo_domain::ports::*;
use std::sync::{atomic::Ordering, Arc};

#[cfg(test)]
#[path = "../tests/cold_restore.rs"]
mod cold_restore;

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    /// Fails closed when a concurrent session mutation (such as gate-timeout
    /// `sign_out`) advanced `identity.generation` while `restore()` was awaiting
    /// I/O, clearing any late cookies written after sign-out.
    fn abort_if_restore_generation_changed(&self, expected: u64) -> Result<(), AppError> {
        let stale_signed_out = {
            let identity = self.identity.lock();
            (identity.generation != expected).then_some(identity.authenticated.is_none())
        };
        if let Some(signed_out) = stale_signed_out {
            if signed_out {
                self.session.clear_cookies();
            }
            return Err(AppError::session_expired());
        }
        Ok(())
    }

    fn clear_identity_if_generation(&self, expected: u64) -> Result<u64, AppError> {
        let next = {
            let mut identity = self.identity.lock();
            if identity.generation != expected {
                return Err(AppError::session_expired());
            }
            let next = identity.generation.wrapping_add(1);
            *identity = Identity {
                generation: next,
                ..Identity::default()
            };
            next
        };
        self.clear_automatic_login_failure();
        self.session.clear_cookies();
        self.clear_caches();
        Ok(next)
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SessionSource for SchoolClient<T, V> {
    async fn login_challenge(
        &self,
        expected_id: Option<&str>,
        refresh: bool,
    ) -> Result<LoginChallengeData, AppError> {
        let (page, route, account, generation, created, refresh_nonce) = {
            let mut identity = self.identity.lock();
            let generation = identity.generation;
            let pending = identity
                .pending_login
                .as_mut()
                .ok_or_else(AppError::session_expired)?;
            let account = pending.account.clone();
            pending.validate_request(
                &account,
                generation,
                expected_id,
                refresh,
                AppError::invalid(),
            )?;
            if refresh {
                pending.begin_refresh();
            }
            (
                pending.page.clone(),
                pending.route,
                account,
                pending.generation,
                pending.created,
                pending.refresh_nonce,
            )
        };
        self.session.set_route(route);
        // Refresh is a new login-page GET, not an invented refresh endpoint and
        // never an ExistingSession hop or form submission.
        let clear_original_pending = || {
            let mut identity = self.identity.lock();
            if identity.generation == generation
                && identity.pending_login.as_ref().is_some_and(|pending| {
                    pending.same_slot(&account, generation, created, refresh_nonce)
                })
            {
                identity.pending_login = None;
            }
        };
        let page = if refresh {
            match auth::fetch_login_page(&self.session).await {
                Ok(page) => page,
                // Retain only an expired GET recovery handle on failure.
                Err(error) => return Err(error),
            }
        } else {
            page
        };
        if !matches!(
            &page,
            LoginPage::Form {
                captcha: Some(_),
                ..
            }
        ) {
            clear_original_pending();
            return Err(AppError::session_expired());
        }
        let data = load_challenge_data(&self.session, &page).await?;
        // Read Session lock BEFORE locking Identity (Level 1 -> Level 2).
        let current_route = self.session.route();
        {
            let mut identity = self.identity.lock();
            if identity.generation != generation
                || identity.pending_login.as_ref().is_none_or(|pending| {
                    !pending.same_slot(&account, generation, created, refresh_nonce)
                        || (!refresh && !pending.valid(&account, generation))
                })
            {
                return Err(AppError::session_expired());
            }
            identity.pending_login = Some(PendingLogin::refreshed(
                page,
                current_route,
                account.clone(),
                generation,
                created,
                refresh,
            ));
        }
        let identity = self.identity.lock();
        if identity.generation != generation
            || identity.pending_login.as_ref().is_none_or(|pending| {
                !pending.valid(&account, generation)
                    || !matches!(pending.challenge(), Some(current) if current.id == data.challenge_id)
            })
        {
            return Err(AppError::session_expired());
        }
        Ok(data)
    }

    async fn gateway_challenge(
        &self,
        expected_id: Option<&str>,
        refresh: bool,
    ) -> Result<Option<LoginChallengeData>, AppError> {
        self.read_gateway_challenge(expected_id, refresh).await
    }

    async fn resume_gateway_login(&self, expected_id: &str, answer: &str) -> Result<(), AppError> {
        self.answer_gateway_challenge(expected_id, answer).await
    }

    fn status(&self) -> SessionStatus {
        let identity = self.identity.lock();
        SessionStatus {
            account: identity
                .authenticated
                .as_ref()
                .map(|user| user.account.clone()),
            profile: identity
                .authenticated
                .as_ref()
                .map(|user| user.profile.clone()),
            route: self.preference(),
        }
    }

    fn verified_route(&self) -> Option<RoutePreference> {
        match self.identity.lock().active_route {
            Some(RouteMode::Direct) => Some(RoutePreference::Direct),
            Some(RouteMode::WebVpn) => Some(RoutePreference::WebVpn),
            Some(RouteMode::Automatic) | None => None,
        }
    }

    async fn switch_verified_route(&self, preference: RoutePreference) -> Result<(), AppError> {
        let (owner, source, previous) = {
            let identity = self.identity.lock();
            let owner = identity
                .authenticated
                .as_ref()
                .ok_or_else(AppError::session_expired)?;
            (
                (owner.account.clone(), identity.generation),
                identity
                    .active_route
                    .ok_or_else(AppError::session_expired)?,
                self.preference(),
            )
        };
        let target = match preference {
            RoutePreference::Automatic => source,
            explicit => explicit.into(),
        };
        if previous == preference && target == source {
            return Ok(());
        }
        self.session
            .transition_saved_route(source, target, &owner.0, |proof| {
                let mut identity = self.identity.lock();
                let mut current = lock_value(&self.route);
                if *current != previous
                    || identity.generation != owner.1
                    || identity.active_route != Some(source)
                    || !identity
                        .authenticated
                        .as_ref()
                        .is_some_and(|user| user.account == owner.0)
                {
                    return Err(AppError::module_auth_required());
                }
                if let Some(profile) = proof {
                    // Tokens and pending challenges belong to the route on which
                    // they were acquired. Keep the login lifetime and its secret.
                    *identity = Identity {
                        authenticated: Some(AuthenticatedIdentity {
                            account: owner.0.clone(),
                            profile,
                        }),
                        active_route: Some(target),
                        persisted_started_at_ms: identity.persisted_started_at_ms,
                        session_credentials: identity.session_credentials.take(),
                        generation: identity.generation.wrapping_add(1),
                        ..Identity::default()
                    };
                }
                *current = preference;
                Ok((
                    (),
                    (preference == RoutePreference::Automatic).then_some(identity.generation),
                ))
            })
            .await?;
        if target != source {
            self.clear_automatic_login_failure();
            self.modules.clear_checkin_progress();
        }
        Ok(())
    }

    /// Route changes invalidate the cookie jars and cached snapshots, matching
    /// the Apple rule that direct and WebVPN sessions never mix.
    fn set_route(&self, preference: RoutePreference) {
        let changed = {
            let mut route = lock_value(&self.route);
            let changed = *route != preference;
            *route = preference;
            changed
        };
        if changed {
            self.clear_identity();
        }
        self.route_initialized.store(true, Ordering::Release);
        if changed || self.identity.lock().authenticated.is_none() {
            self.session.set_route(preference.into());
        }
    }

    async fn apply_route_change(&self, preference: RoutePreference) -> Result<(), AppError> {
        let changed = self.preference() != preference;
        if changed && self.route_initialized.load(Ordering::Acquire) {
            // Drain any detached `Set-Cookie` persist worker before removing
            // the old persisted jars, so it cannot reappear after route change.
            self.session.drain_cookie_writes().await;
            let _vault_gate = self.credential_vault_gate.lock().await;
            self.delete_persisted_session().await?;
        }
        self.set_route(preference);
        Ok(())
    }

    async fn sign_in(
        &self,
        account: &str,
        password: &str,
        captcha: Option<&str>,
        remember: bool,
    ) -> Result<SessionOutcome, AppError> {
        let account = account.trim();
        if account.is_empty() || password.is_empty() {
            return Err(AppError::invalid());
        }
        // A manual login begins a new session lifetime. Drain pending cookie
        // writes and revoke the previously persisted cookie snapshot before
        // attempting a different login so an interrupted attempt cannot restore
        // the old account.
        self.session.drain_cookie_writes().await;
        {
            let _vault_gate = self.credential_vault_gate.lock().await;
            self.delete_persisted_session().await?;
        }
        let switching_account = self
            .identity
            .lock()
            .authenticated
            .as_ref()
            .is_some_and(|current| !current.account.eq_ignore_ascii_case(account));
        if switching_account {
            self.clear_identity();
        }
        let credentials = Credentials {
            username: account.to_owned(),
            password: password.to_owned(),
            captcha_text: captcha
                .map(str::trim)
                .filter(|value| !value.is_empty())
                .map(str::to_owned),
        };
        let (pending, generation) = {
            let mut identity = self.identity.lock();
            (identity.pending_login.take(), identity.generation)
        };
        if pending.is_some() {
            Self::clear_captcha_cooldown(&self.automatic_login_failure);
        }
        let mut credentials = credentials;
        // A challenge that merely timed out still belongs to this sign-in:
        // drop the answer and hand back the new captcha instead of ending the
        // attempt with "school session expired". A challenge that belongs to
        // another account or an older session is never replaced silently.
        let timed_out = pending.as_ref().is_some_and(|page| {
            page.belongs_to(account, generation) && !page.valid(account, generation)
        });
        let page = match pending {
            Some(page) if page.valid(account, generation) => {
                self.session.set_route(page.route);
                page.page
            }
            _ => {
                if credentials.captcha_text.is_some() && !timed_out {
                    return Err(AppError::session_expired());
                }
                credentials.captcha_text = None;
                // Discard any stale unauthenticated cookies left behind by a
                // failed cold restore before fetching a fresh CAS login page.
                self.session.clear_cookies();
                self.session.set_route(self.preference().into());
                auth::fetch_login_page(&self.session).await?
            }
        };
        match auth::complete_login_verified(&self.session, &credentials, page).await {
            Ok((LoginResult::CaptchaRequired { challenge, page }, _)) => {
                // Read Session lock BEFORE locking Identity (Level 1 -> Level 2).
                let current_route = self.session.route();
                let stale_signed_out = {
                    let mut identity = self.identity.lock();
                    if identity.generation != generation {
                        Some(identity.authenticated.is_none())
                    } else {
                        // Keep the page the school just re-rendered: its `execution`
                        // token is the one the answer must be submitted with.
                        identity.pending_login = Some(PendingLogin::new(
                            page,
                            current_route,
                            account.to_owned(),
                            generation,
                        ));
                        None
                    }
                };
                if let Some(signed_out) = stale_signed_out {
                    if signed_out {
                        self.session.clear_cookies();
                    }
                    return Err(AppError::session_expired());
                }
                Ok(SessionOutcome::CaptchaRequired(challenge))
            }
            Ok((LoginResult::SignedIn(profile), password_verified)) => {
                // Guard against concurrent sign-out (e.g. gate-timeout fallback)
                // revoking this in-flight sign-in before committing vault/identity.
                let stale_signed_out = {
                    let identity = self.identity.lock();
                    (identity.generation != generation).then_some(identity.authenticated.is_none())
                };
                if let Some(signed_out) = stale_signed_out {
                    if signed_out {
                        self.session.clear_cookies();
                    }
                    return Err(AppError::session_expired());
                }
                self.clear_automatic_login_failure();
                let canonical_account = profile.school_id.clone();
                let remembered = {
                    let _vault_gate = self.credential_vault_gate.lock().await;
                    let stale_after_gate = {
                        let identity = self.identity.lock();
                        (identity.generation != generation)
                            .then_some(identity.authenticated.is_none())
                    };
                    if let Some(signed_out) = stale_after_gate {
                        if signed_out {
                            self.session.clear_cookies();
                        }
                        return Err(AppError::session_expired());
                    }
                    let prior_forgotten = self
                        .pending_purge
                        .lock()
                        .take()
                        .and_then(|pending| pending.account);
                    let vault = Arc::clone(&self.vault);
                    let canonical = canonical_account.clone();
                    let submitted_account = account.to_owned();
                    let creds_for_vault = credentials.clone();
                    let remembered = tokio::task::spawn_blocking(move || {
                        if let Some(old) = prior_forgotten
                            && !old.eq_ignore_ascii_case(&canonical)
                        {
                            let _ = vault.delete(&old);
                        }
                        if remember {
                            if password_verified {
                                let saved = vault.save(&canonical, &creds_for_vault).is_ok();
                                if saved && canonical != submitted_account {
                                    let _ = vault.delete(&submitted_account);
                                }
                                saved
                            } else {
                                // ExistingSession bypassed password verification:
                                // never overwrite the vault with an unverified secret.
                                vault.load(&canonical).is_ok_and(|entry| entry.is_some())
                            }
                        } else {
                            let _ = vault.delete(&canonical);
                            if canonical != submitted_account {
                                let _ = vault.delete(&submitted_account);
                            }
                            false
                        }
                    })
                    .await
                    .unwrap_or(false);
                    let stale_after_vault = {
                        let identity = self.identity.lock();
                        (identity.generation != generation)
                            .then_some(identity.authenticated.is_none())
                    };
                    if let Some(signed_out) = stale_after_vault {
                        if signed_out {
                            self.session.clear_cookies();
                            if remembered {
                                let vault = Arc::clone(&self.vault);
                                let canonical = canonical_account.clone();
                                let _ =
                                    tokio::task::spawn_blocking(move || vault.delete(&canonical))
                                        .await;
                            }
                        }
                        return Err(AppError::session_expired());
                    }
                    self.clear_caches();
                    self.set_authenticated(canonical_account, profile.clone());
                    // set_authenticated resets the record; only seat verified
                    // credentials so ExistingSession cannot plant an unverified secret.
                    if password_verified {
                        self.remember_session_credentials(&credentials);
                    }
                    remembered
                };
                // Session persistence is independent from the optional saved
                // password. A Keystore failure does not turn a valid login
                // into a failed school authentication.
                let _ = self.persist_active_session().await;
                Ok(SessionOutcome::SignedIn {
                    profile,
                    remembered,
                })
            }
            Err(error) => {
                self.identity.lock().pending_login = None;
                Err(error)
            }
        }
    }

    /// Restore after process start. The in-memory cookies are validated first;
    /// a saved account is only re-logged-in when that confirmation fails.
    async fn restore(&self) -> Result<SessionOutcome, AppError> {
        // Complete any pending sign-out credential purge before reading vault
        // state so a lagging logout purge can never race and resurrect a user.
        if self.pending_purge.lock().is_some() {
            self.purge_credentials().await;
        }
        let (mut expected_generation, cold_generation) = {
            let identity = self.identity.lock();
            (
                identity.generation,
                identity
                    .authenticated
                    .is_none()
                    .then_some(identity.generation),
            )
        };
        if cold_generation.is_some() {
            self.session.set_route(self.preference().into());
        }
        let loaded_session = {
            let _vault_gate = self.credential_vault_gate.lock().await;
            self.load_persisted_session().await
        };
        match loaded_session {
            Ok(Some(saved)) => {
                if !saved.is_usable_for(
                    self.preference().into(),
                    crate::foundation::cookie::CookieJar::now_ms(),
                ) {
                    if saved.route == super::RouteMode::Automatic {
                        // The old format cannot identify the authenticated
                        // route. Ask for one explicit login instead of probing
                        // both jars or silently submitting a saved password.
                        return Ok(SessionOutcome::SignedOut);
                    }
                    let _vault_gate = self.credential_vault_gate.lock().await;
                    let _ = self.delete_persisted_session().await;
                } else {
                    let account = saved.account.clone();
                    self.session.set_route(saved.route);
                    self.session.restore_cookies(saved.cookies);
                    match auth::validate_session(&self.session).await {
                        Ok(profile) if profile.school_id.eq_ignore_ascii_case(&account) => {
                            // Cookie authentication already succeeded. The
                            // optional password entry cannot invalidate it.
                            let remembered = self.is_account_remembered(&account).await;
                            self.abort_if_restore_generation_changed(expected_generation)?;
                            self.clear_caches();
                            self.set_authenticated(account, profile.clone());
                            {
                                let mut identity = self.identity.lock();
                                if identity.authenticated.is_some() {
                                    identity.persisted_started_at_ms = saved.saved_at_ms;
                                }
                            }
                            let _ = self.persist_active_session().await;
                            return Ok(SessionOutcome::SignedIn {
                                profile,
                                remembered,
                            });
                        }
                        Ok(_) => {
                            let _ = self.clear_identity_if_generation(expected_generation)?;
                            let _vault_gate = self.credential_vault_gate.lock().await;
                            let _ = self.delete_persisted_session().await;
                            return Ok(SessionOutcome::SignedOut);
                        }
                        Err(error) if error.code == ErrorCode::SessionExpired => {
                            expected_generation =
                                self.clear_identity_if_generation(expected_generation)?;
                            let _vault_gate = self.credential_vault_gate.lock().await;
                            let _ = self.delete_persisted_session().await;
                        }
                        Err(error)
                            if error.code == ErrorCode::NetworkUnreachable
                                && cold_generation.is_some()
                                && self.preference() == RoutePreference::Automatic =>
                        {
                            let target = match saved.route {
                                RouteMode::Direct => RouteMode::WebVpn,
                                RouteMode::WebVpn => RouteMode::Direct,
                                RouteMode::Automatic => return Err(error),
                            };
                            let result = self
                                .session
                                .transition_saved_route(saved.route, target, &account, |proof| {
                                    let profile =
                                        proof.ok_or_else(AppError::module_auth_required)?;
                                    let mut identity = self.identity.lock();
                                    if Some(identity.generation) != cold_generation
                                        || identity.authenticated.is_some()
                                        || self.preference() != RoutePreference::Automatic
                                    {
                                        return Err(AppError::module_auth_required());
                                    }
                                    *identity = Identity {
                                        authenticated: Some(AuthenticatedIdentity {
                                            account: profile.school_id.clone(),
                                            profile: profile.clone(),
                                        }),
                                        active_route: Some(target),
                                        generation: identity.generation.wrapping_add(1),
                                        persisted_started_at_ms: saved.saved_at_ms,
                                        ..Identity::default()
                                    };
                                    Ok((profile, Some(identity.generation)))
                                })
                                .await;
                            // Failed alternate proof says nothing about the original
                            // session. Keep it for retry; never enter password recovery.
                            let profile = result.map_err(|_| error)?;
                            self.clear_caches();
                            let remembered = self.is_account_remembered(&account).await;
                            if !self
                                .identity
                                .lock()
                                .authenticated
                                .as_ref()
                                .is_some_and(|user| user.account.eq_ignore_ascii_case(&account))
                            {
                                return Err(AppError::session_expired());
                            }
                            return Ok(SessionOutcome::SignedIn {
                                profile,
                                remembered,
                            });
                        }
                        Err(error) => return Err(error),
                    }
                }
            }
            Ok(None) => {}
            // A locked/unreadable vault is not evidence of expiry. Keep the
            // saved session intact and let the caller offer a local retry.
            Err(error) => return Err(error),
        }
        let account = self
            .identity
            .lock()
            .authenticated
            .as_ref()
            .map(|user| user.account.clone());
        let has_cookies =
            self.session.direct_cookie_present() || self.session.webvpn_cookie_present();
        if let Some(account) = account.filter(|_| has_cookies) {
            match auth::validate_session(&self.session).await {
                Ok(profile) if profile.school_id.eq_ignore_ascii_case(&account) => {
                    self.abort_if_restore_generation_changed(expected_generation)?;
                    self.update_profile(&account, profile.clone())?;
                    let remembered = self.is_account_remembered(&account).await;
                    self.abort_if_restore_generation_changed(expected_generation)?;
                    return Ok(SessionOutcome::SignedIn {
                        profile,
                        remembered,
                    });
                }
                // The cookie jar no longer belongs to the published account.
                // Drop it and fall through to the saved-credential flow rather
                // than rebinding the profile of a different login.
                Ok(_) => {
                    expected_generation = self.clear_identity_if_generation(expected_generation)?;
                }
                Err(error) if error.code == ErrorCode::SessionExpired => {
                    expected_generation = self.clear_identity_if_generation(expected_generation)?;
                }
                // The directory being unreachable says nothing about the
                // school session: keep the saved identity instead of forcing
                // the user back to the login page.
                Err(error) if auth::directory_unavailable(&error) => {
                    let profile = self
                        .identity
                        .lock()
                        .authenticated
                        .as_ref()
                        .map(|user| user.profile.clone());
                    if let Some(profile) = profile {
                        let remembered = self.is_account_remembered(&account).await;
                        self.abort_if_restore_generation_changed(expected_generation)?;
                        return Ok(SessionOutcome::SignedIn {
                            profile,
                            remembered,
                        });
                    }
                }
                Err(error) => return Err(error),
            }
        }

        self.abort_if_restore_generation_changed(expected_generation)?;
        let accounts = {
            let _vault_gate = self.credential_vault_gate.lock().await;
            let vault = Arc::clone(&self.vault);
            tokio::task::spawn_blocking(move || vault.accounts())
                .await
                .map_err(|_| AppError::credential_store())??
        };
        // A startup must never cycle through saved accounts and submit several
        // passwords. Further account selection belongs to explicit sign-in.
        let Some(account) = accounts.into_iter().next() else {
            return Ok(SessionOutcome::SignedOut);
        };
        let credentials = {
            let _vault_gate = self.credential_vault_gate.lock().await;
            let vault = Arc::clone(&self.vault);
            let lookup = account.clone();
            match tokio::task::spawn_blocking(move || vault.load(&lookup))
                .await
                .map_err(|_| AppError::credential_store())??
            {
                Some(credentials) => credentials,
                None => return Ok(SessionOutcome::SignedOut),
            }
        };
        self.abort_if_restore_generation_changed(expected_generation)?;
        let page = auth::fetch_login_page(&self.session).await?;
        match auth::complete_login(&self.session, &credentials, page).await {
            Ok(LoginResult::SignedIn(profile)) => {
                self.abort_if_restore_generation_changed(expected_generation)?;
                self.clear_automatic_login_failure();
                self.clear_caches();
                self.set_authenticated(credentials.username.clone(), profile.clone());
                self.remember_session_credentials(&credentials);
                let _ = self.persist_active_session().await;
                Ok(SessionOutcome::SignedIn {
                    profile,
                    remembered: true,
                })
            }
            Ok(LoginResult::CaptchaRequired { challenge, page }) => {
                // Read Session lock BEFORE locking Identity (Level 1 -> Level 2).
                let current_route = self.session.route();
                let stale_signed_out = {
                    let mut identity = self.identity.lock();
                    if identity.generation != expected_generation {
                        Some(identity.authenticated.is_none())
                    } else {
                        let generation = identity.generation;
                        identity.pending_login = Some(PendingLogin::new(
                            page,
                            current_route,
                            credentials.username,
                            generation,
                        ));
                        None
                    }
                };
                if let Some(signed_out) = stale_signed_out {
                    if signed_out {
                        self.session.clear_cookies();
                    }
                    return Err(AppError::session_expired());
                }
                Ok(SessionOutcome::CaptchaRequired(challenge))
            }
            Err(error) if error.code == ErrorCode::InvalidCredentials => {
                self.abort_if_restore_generation_changed(expected_generation)?;
                let _vault_gate = self.credential_vault_gate.lock().await;
                let vault = Arc::clone(&self.vault);
                let account = account.clone();
                let _ = tokio::task::spawn_blocking(move || vault.delete(&account)).await;
                Ok(SessionOutcome::SignedOut)
            }
            Err(error) => Err(error),
        }
    }

    /// Local sign-out never waits for an upstream round trip. Identity,
    /// cookies, snapshots and the saved password are always cleared.
    async fn sign_out(&self) {
        let prior = self
            .pending_purge
            .lock()
            .take()
            .and_then(|pending| pending.account);
        let account = self
            .identity
            .lock()
            .authenticated
            .as_ref()
            .map(|user| user.account.clone())
            .or(prior);
        self.clear_identity();
        let generation = self.identity.lock().generation;
        // Remember the post-sign-out generation and account for the credential
        // purge, which runs after the caller has released its gate. A fast
        // re-login advances `generation` so a lagging purge cannot wipe it.
        *self.pending_purge.lock() = Some(PendingPurge {
            generation,
            account,
        });
    }

    /// Remove every saved password. This is a JNI round trip into Keystore
    /// followed by a blocking `SharedPreferences.commit()`, so it runs on a
    /// blocking thread and never under the caller's session gate.
    async fn purge_credentials(&self) {
        // Peek instead of `.take()` before awaiting so cancelling this future
        // while waiting on `drain_cookie_writes` or `credential_vault_gate`
        // never silently drops the pending purge.
        let Some(pending) = self.pending_purge.lock().clone() else {
            return;
        };
        if self.identity.lock().generation != pending.generation {
            let mut slot = self.pending_purge.lock();
            if slot
                .as_ref()
                .is_some_and(|current| current.generation == pending.generation)
            {
                *slot = None;
            }
            return;
        }
        self.session.drain_cookie_writes().await;
        let _vault_gate = self.credential_vault_gate.lock().await;
        if !self
            .pending_purge
            .lock()
            .as_ref()
            .is_some_and(|current| current.generation == pending.generation)
        {
            return;
        }
        if self.identity.lock().generation != pending.generation {
            let mut slot = self.pending_purge.lock();
            if slot
                .as_ref()
                .is_some_and(|current| current.generation == pending.generation)
            {
                *slot = None;
            }
            return;
        }
        if self.delete_persisted_session().await.is_err() {
            let _ = self.delete_persisted_session().await;
        }
        // An enumeration failure defaults to knowing only the signed-in
        // account; Android vault no longer reports that failure as an empty
        // list. Explicit logout must still remove saved accounts so nothing
        // can be restored.
        let vault = Arc::clone(&self.vault);
        let forgotten = pending.account;
        let _ = tokio::task::spawn_blocking(move || {
            let mut accounts = vault.accounts().unwrap_or_default();
            if let Some(account) = forgotten
                && !accounts.contains(&account)
            {
                accounts.push(account);
            }
            if accounts.is_empty() {
                return;
            }
            // Deletes are idempotent local keychain operations; one retry covers a
            // transient Keystore/keychain failure. The caller runs this *after*
            // releasing its session gate, so a slow `commit()` delays only this
            // command; every queued read proceeds.
            for account in accounts {
                if vault.delete(&account).is_err() {
                    let _ = vault.delete(&account);
                }
            }
        })
        .await;
        let mut slot = self.pending_purge.lock();
        if slot
            .as_ref()
            .is_some_and(|current| current.generation == pending.generation)
        {
            *slot = None;
        }
    }

    async fn saved_credential(&self) -> Result<Option<(String, String)>, AppError> {
        // Ensure a pending sign-out purge completes before reading saved passwords.
        if self.pending_purge.lock().is_some() {
            self.purge_credentials().await;
        }
        let _vault_gate = self.credential_vault_gate.lock().await;
        let vault = Arc::clone(&self.vault);
        tokio::task::spawn_blocking(move || {
            let Some(account) = vault.accounts()?.into_iter().next() else {
                return Ok(None);
            };
            let Some(credentials) = vault.load(&account)? else {
                return Ok(None);
            };
            let username = if credentials.username.trim().is_empty() {
                account
            } else {
                credentials.username
            };
            Ok(Some((username, credentials.password)))
        })
        .await
        .map_err(|_| AppError::credential_store())?
    }

    /// Clear all read snapshots without touching credentials or the session.
    fn clear_snapshots(&self) {
        self.clear_caches();
    }

    fn account(&self) -> Result<String, AppError> {
        self.current_account()
    }
}
