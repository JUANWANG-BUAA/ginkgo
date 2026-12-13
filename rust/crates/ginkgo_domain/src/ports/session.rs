//! Stable session business capability and values.
use crate::{
    session::{CaptchaChallenge, UserProfile},
    AppError,
};
use std::future::Future;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RoutePreference {
    Automatic,
    Direct,
    WebVpn,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SessionStatus {
    pub account: Option<String>,
    pub profile: Option<UserProfile>,
    pub route: RoutePreference,
}

#[derive(Debug)]
pub enum SessionOutcome {
    SignedIn {
        profile: UserProfile,
        remembered: bool,
    },
    CaptchaRequired(CaptchaChallenge),
    SignedOut,
}

impl SessionStatus {
    pub fn signed_in(&self) -> bool {
        self.account.is_some() && self.profile.is_some()
    }
}

/// Transient image bytes; never persisted or used as an identity proof.
#[derive(Clone, PartialEq, Eq)]
pub struct LoginChallengeData {
    pub challenge_id: String,
    pub challenge_type: String,
    pub text_supported: bool,
    pub image: Vec<u8>,
}

pub trait SessionSource: Send + Sync {
    fn login_challenge(
        &self,
        _expected_id: Option<&str>,
        _refresh: bool,
    ) -> impl std::future::Future<Output = Result<LoginChallengeData, AppError>> + Send {
        async { Err(AppError::invalid()) }
    }

    fn gateway_challenge(
        &self,
        _expected_id: Option<&str>,
        _refresh: bool,
    ) -> impl std::future::Future<Output = Result<Option<LoginChallengeData>, AppError>> + Send
    {
        async { Err(AppError::invalid()) }
    }
    fn resume_gateway_login(
        &self,
        _expected_id: &str,
        _answer: &str,
    ) -> impl std::future::Future<Output = Result<(), AppError>> + Send {
        async { Err(AppError::invalid()) }
    }

    fn status(&self) -> SessionStatus;
    /// Last route on which this identity was confirmed, not a reachability test.
    fn verified_route(&self) -> Option<RoutePreference> {
        None
    }
    fn switch_verified_route(
        &self,
        _preference: RoutePreference,
    ) -> impl Future<Output = Result<(), AppError>> + Send {
        async { Err(AppError::invalid()) }
    }
    fn set_route(&self, preference: RoutePreference);
    fn apply_route_change(
        &self,
        preference: RoutePreference,
    ) -> impl std::future::Future<Output = Result<(), AppError>> + Send {
        async move {
            self.set_route(preference);
            Ok(())
        }
    }
    fn sign_in(
        &self,
        account: &str,
        password: &str,
        captcha: Option<&str>,
        remember: bool,
    ) -> impl std::future::Future<Output = Result<SessionOutcome, AppError>> + Send;
    fn restore(&self)
        -> impl std::future::Future<Output = Result<SessionOutcome, AppError>> + Send;
    /// Revoke the in-memory session: identity, cookies and snapshots.
    ///
    /// Kept separate from [`SessionSource::purge_credentials`] so the caller
    /// can release its exclusive gate before touching platform storage, and so
    /// a slow or failing vault can never block the revocation itself.
    fn sign_out(&self) -> impl std::future::Future<Output = ()> + Send;
    /// Remove every saved password. Local platform storage; may block.
    fn purge_credentials(&self) -> impl std::future::Future<Output = ()> + Send;
    /// Read the single saved credential serialized with vault purges/writes.
    fn saved_credential(
        &self,
    ) -> impl std::future::Future<Output = Result<Option<(String, String)>, AppError>> + Send {
        async { Ok(None) }
    }
    fn clear_snapshots(&self);
    fn account(&self) -> Result<String, AppError>;
}
