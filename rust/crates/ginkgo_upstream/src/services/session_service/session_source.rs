//! `SessionSource` 的客户端实现：登录挑战、状态、路由切换、登录/恢复/退出。
//!
//! 认证与会话状态全部留在这里；Flutter 只见粗粒度结果。字段可见性不变。

use super::{AuthenticatedIdentity, Identity, PendingLogin, PendingPurge, RouteMode, SchoolClient};
use crate::{
    auth::{self, CredentialVault, Credentials, LoginPage, LoginResult},
    foundation::{http::HttpTransport, mutex::lock_value},
    AppError, ErrorCode,
};
use ginkgo_domain::ports::*;
use std::{
    sync::{atomic::Ordering, Arc},
    time::Instant,
};

#[cfg(test)]
#[path = "../tests/cold_restore.rs"]
mod cold_restore;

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
            if !pending.belongs_to(&pending.account, generation)
                || (!refresh && !pending.valid(&pending.account, generation))
            {
                return Err(AppError::session_expired());
            }
            let LoginPage::Form {
                captcha: Some(challenge),
                ..
            } = &pending.page
            else {
                return Err(AppError::invalid());
            };
            if expected_id.is_some_and(|id| id != challenge.id)
                || (refresh && expected_id.is_none())
            {
                return Err(AppError::session_expired());
            }
            if refresh {
                pending.revoked = true;
                pending.refresh_nonce = pending.refresh_nonce.wrapping_add(1);
            }
            (
                pending.page.clone(),
                pending.route,
                pending.account.clone(),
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
                    pending.account == account
                        && pending.generation == generation
                        && pending.created == created
                        && pending.refresh_nonce == refresh_nonce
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
        let LoginPage::Form {
            captcha: Some(challenge),
            ..
        } = &page
        else {
            clear_original_pending();
            return Err(AppError::session_expired());
        };
        let challenge = challenge.clone();
        let text_supported = auth::cas::text_captcha_supported(&challenge);
        let image = if text_supported {
            auth::challenge::image(&self.session, &challenge.id).await?
        } else {
            vec![]
        };
        {
            let mut identity = self.identity.lock();
            if identity.generation != generation
                || identity.pending_login.as_ref().is_none_or(|pending| {
                    !pending.belongs_to(&account, generation)
                        || pending.created != created
                        || pending.refresh_nonce != refresh_nonce
                        || (!refresh && !pending.valid(&account, generation))
                })
            {
                return Err(AppError::session_expired());
            }
            identity.pending_login = Some(PendingLogin {
                page,
                route: self.session.route(),
                account: account.clone(),
                generation,
                created: if refresh { Instant::now() } else { created },
                revoked: false,
                refresh_nonce: 0,
            });
        }
        let identity = self.identity.lock();
        if identity.generation != generation
            || identity.pending_login.as_ref().is_none_or(|pending| {
                !pending.valid(&account, generation)
                    || !matches!(&pending.page,
                LoginPage::Form { captcha: Some(current), .. } if current.id == challenge.id)
            })
        {
            return Err(AppError::session_expired());
        }
        Ok(LoginChallengeData {
            challenge_id: challenge.id,
            challenge_type: challenge.captcha_type,
            text_supported,
            image,
        })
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
            *self.checkin_progress.lock() = Default::default();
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
            // A user-selected route change invalidates the old persisted jars
            // before changing the live preference. If secure deletion fails,
            // keep the old route active and surface the storage error.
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
        // A manual login begins a new session lifetime. Revoke the previously
        // persisted cookie snapshot before attempting a different login so an
        // interrupted/failed attempt cannot silently restore the old account.
        self.delete_persisted_session().await?;
        let switching_account = self
            .identity
            .lock()
            .authenticated
            .as_ref()
            .is_some_and(|current| current.account != account);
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
                self.session.set_route(self.preference().into());
                auth::fetch_login_page(&self.session).await?
            }
        };
        match auth::complete_login_verified(&self.session, &credentials, page).await {
            Ok((LoginResult::CaptchaRequired { challenge, page }, _)) => {
                let mut identity = self.identity.lock();
                if identity.generation != generation {
                    return Err(AppError::session_expired());
                }
                // Keep the page the school just re-rendered: its `execution`
                // token is the one the answer must be submitted with.
                identity.pending_login = Some(PendingLogin {
                    page,
                    route: self.session.route(),
                    account: account.to_owned(),
                    generation,
                    created: Instant::now(),
                    revoked: false,
                    refresh_nonce: 0,
                });
                Ok(SessionOutcome::CaptchaRequired(challenge))
            }
            Ok((LoginResult::SignedIn(profile), password_verified)) => {
                self.clear_automatic_login_failure();
                let canonical_account = profile.school_id.clone();
                let remembered = {
                    let _vault_gate = self.credential_vault_gate.lock().await;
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
                        if let Some(old) = prior_forgotten {
                            if !old.eq_ignore_ascii_case(&canonical) {
                                let _ = vault.delete(&old);
                            }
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
        let cold_generation = {
            let identity = self.identity.lock();
            identity
                .authenticated
                .is_none()
                .then_some(identity.generation)
        };
        if cold_generation.is_some() {
            self.session.set_route(self.preference().into());
        }
        match self.load_persisted_session().await {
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
                    let _ = self.delete_persisted_session().await;
                } else {
                    let account = saved.account.clone();
                    self.session.set_route(saved.route);
                    self.session.restore_cookies(saved.cookies);
                    match auth::validate_session(&self.session).await {
                        Ok(profile) if profile.school_id.eq_ignore_ascii_case(&account) => {
                            self.clear_caches();
                            // Cookie authentication already succeeded. The
                            // optional password entry cannot invalidate it.
                            let vault = Arc::clone(&self.vault);
                            let lookup = account.clone();
                            let remembered = tokio::task::spawn_blocking(move || {
                                vault.load(&lookup).is_ok_and(|entry| entry.is_some())
                            })
                            .await
                            .unwrap_or(false);
                            self.set_authenticated(account, profile.clone());
                            self.identity.lock().persisted_started_at_ms = saved.saved_at_ms;
                            let _ = self.persist_active_session().await;
                            return Ok(SessionOutcome::SignedIn {
                                profile,
                                remembered,
                            });
                        }
                        Ok(_) => {
                            self.clear_identity();
                            let _ = self.delete_persisted_session().await;
                            return Ok(SessionOutcome::SignedOut);
                        }
                        Err(error) if error.code == ErrorCode::SessionExpired => {
                            self.clear_identity();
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
                            let vault = Arc::clone(&self.vault);
                            let lookup = account.clone();
                            let remembered = tokio::task::spawn_blocking(move || {
                                vault.load(&lookup).is_ok_and(|entry| entry.is_some())
                            })
                            .await
                            .unwrap_or(false);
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
                Ok(profile) if profile.school_id == account => {
                    self.update_profile(&account, profile.clone())?;
                    let vault = Arc::clone(&self.vault);
                    let lookup = account.clone();
                    let remembered = tokio::task::spawn_blocking(move || {
                        vault.load(&lookup).is_ok_and(|entry| entry.is_some())
                    })
                    .await
                    .unwrap_or(false);
                    return Ok(SessionOutcome::SignedIn {
                        profile,
                        remembered,
                    });
                }
                // The cookie jar no longer belongs to the published account.
                // Drop it and fall through to the saved-credential flow rather
                // than rebinding the profile of a different login.
                Ok(_) => self.clear_identity(),
                Err(error) if error.code == ErrorCode::SessionExpired => {
                    self.clear_identity();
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
                        let vault = Arc::clone(&self.vault);
                        let lookup = account.clone();
                        let remembered = tokio::task::spawn_blocking(move || {
                            vault.load(&lookup).is_ok_and(|entry| entry.is_some())
                        })
                        .await
                        .unwrap_or(false);
                        return Ok(SessionOutcome::SignedIn {
                            profile,
                            remembered,
                        });
                    }
                }
                Err(error) => return Err(error),
            }
        }

        let accounts = {
            let vault = Arc::clone(&self.vault);
            match tokio::task::spawn_blocking(move || vault.accounts()).await {
                Ok(Ok(accounts)) => accounts,
                Ok(Err(_)) | Err(_) => return Ok(SessionOutcome::SignedOut),
            }
        };
        // A startup must never cycle through saved accounts and submit several
        // passwords. Further account selection belongs to explicit sign-in.
        let Some(account) = accounts.into_iter().next() else {
            return Ok(SessionOutcome::SignedOut);
        };
        let credentials = {
            let vault = Arc::clone(&self.vault);
            let lookup = account.clone();
            match tokio::task::spawn_blocking(move || vault.load(&lookup)).await {
                Ok(Ok(Some(credentials))) => credentials,
                Ok(Ok(None)) | Ok(Err(_)) | Err(_) => return Ok(SessionOutcome::SignedOut),
            }
        };
        let page = auth::fetch_login_page(&self.session).await?;
        match auth::complete_login(&self.session, &credentials, page).await {
            Ok(LoginResult::SignedIn(profile)) => {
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
                let mut identity = self.identity.lock();
                let generation = identity.generation;
                identity.pending_login = Some(PendingLogin {
                    page,
                    route: self.session.route(),
                    account: credentials.username,
                    generation,
                    created: Instant::now(),
                    revoked: false,
                    refresh_nonce: 0,
                });
                Ok(SessionOutcome::CaptchaRequired(challenge))
            }
            Err(error) if error.code == ErrorCode::InvalidCredentials => {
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
        let Some(pending) = self.pending_purge.lock().take() else {
            return;
        };
        if self.identity.lock().generation != pending.generation {
            return;
        }
        self.session.drain_cookie_writes().await;
        let _vault_gate = self.credential_vault_gate.lock().await;
        if self.identity.lock().generation != pending.generation {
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
            if let Some(account) = forgotten {
                if !accounts.contains(&account) {
                    accounts.push(account);
                }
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
    }

    /// Clear all read snapshots without touching credentials or the session.
    fn clear_snapshots(&self) {
        self.clear_caches();
    }

    fn account(&self) -> Result<String, AppError> {
        self.current_account()
    }
}
