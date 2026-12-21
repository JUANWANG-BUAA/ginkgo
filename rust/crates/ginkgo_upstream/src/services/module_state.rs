//! Non-frozen business module runtime state and generation-scoped ephemeral tokens.
//!
//! Kept outside frozen `session_service.rs` so adding or evolving authenticated
//! campus modules never collides with `docs/network-freeze.json`.
use super::{
    cgyy_booking_service::{BookingContext, BookingSafety},
    checkin_service::CheckInProgress,
    homework_submission_service::HomeworkFiles,
    snapshots::ReadSnapshots,
};
use crate::{
    auth::session::{RouteMode, SessionCookies},
    codecs::checkin::IClassSession,
    foundation::mutex::Mutex,
};
use std::{
    collections::{BTreeMap, VecDeque},
    sync::Arc,
};

const MAX_SILENT_LOGIN_LINKS: usize = 64;

#[derive(Clone, PartialEq, Eq)]
struct InFlightSilentLogin {
    account: String,
    from_gen: u64,
    active_route: Option<RouteMode>,
    started_at_ms: i64,
}

#[derive(Default)]
pub(crate) struct SilentLoginLedger {
    links: VecDeque<(String, u64, u64)>,
    in_flight: Option<InFlightSilentLogin>,
}

impl SilentLoginLedger {
    fn record_edge(&mut self, account: &str, from_gen: u64, to_gen: u64) {
        if from_gen == to_gen {
            return;
        }
        if self
            .links
            .back()
            .is_some_and(|(a, f, t)| a == account && *f == from_gen && *t == to_gen)
        {
            return;
        }
        if self.links.len() >= MAX_SILENT_LOGIN_LINKS {
            self.links.pop_front();
        }
        self.links.push_back((account.to_owned(), from_gen, to_gen));
    }

    fn has_chain(&self, account: &str, from_gen: u64, to_gen: u64) -> bool {
        if from_gen == to_gen {
            return true;
        }
        let mut current = from_gen;
        for _ in 0..self.links.len() {
            let Some((_, _, next)) = self
                .links
                .iter()
                .find(|(a, from, _)| a == account && *from == current)
            else {
                return false;
            };
            if *next == to_gen {
                return true;
            }
            current = *next;
        }
        false
    }
}

/// Clears `in_flight` on drop if an in-flight `silent_login()` fails or is
/// cancelled before committing its transition edge.
pub(crate) struct InFlightSilentLoginGuard<'a> {
    modules: &'a ModuleRuntimeState,
    active: bool,
}

impl InFlightSilentLoginGuard<'_> {
    pub(crate) fn commit(mut self, account: &str, from_gen: u64, to_gen: u64) {
        let mut ledger = self.modules.silent_login_links.lock();
        ledger.record_edge(account, from_gen, to_gen);
        ledger.in_flight = None;
        self.active = false;
    }
}

impl Drop for InFlightSilentLoginGuard<'_> {
    fn drop(&mut self) {
        if self.active {
            self.modules.silent_login_links.lock().in_flight = None;
        }
    }
}

/// Ephemeral per-module tokens bound to a single authenticated `(generation, route)`
/// scope. Accessing with a new generation or route automatically discards stale
/// tokens from prior logins, sign-outs, or route switches.
#[derive(Clone)]
pub(crate) struct BhpanShareAuth {
    pub share_id: String,
    pub root_id: String,
    pub token: String,
}

impl std::fmt::Debug for BhpanShareAuth {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("BhpanShareAuth")
            .field("share_id", &self.share_id)
            .field("root_id", &self.root_id)
            .field("token", &"<redacted>")
            .finish()
    }
}

#[derive(Default)]
pub(crate) struct ModuleTokens {
    pub iclass: Option<IClassSession>,
    pub library_token: Option<String>,
    pub cgyy_token: Option<String>,
    pub cgyy_booking: Option<BookingContext>,
    /// UBAA remembers a successful GSMIS source for this authenticated lifetime.
    pub graduate_schedule: bool,
    /// Isolated in-memory print-station cookies scoped to `(generation, route)`.
    pub cloud_print_cookies: Option<SessionCookies>,
    /// Isolated in-memory AnyShare OAuth2 Bearer token scoped to `(generation, route)`.
    pub bhpan_token: Option<String>,
    /// Isolated in-memory received-share link token scoped to `(generation, route)`.
    pub bhpan_share_auth: Option<BhpanShareAuth>,
}

#[derive(Default)]
pub(crate) struct GenerationScoped<T: Default> {
    generation: u64,
    route: Option<RouteMode>,
    value: T,
}

impl<T: Default> GenerationScoped<T> {
    pub(crate) fn for_scope(&mut self, generation: u64, route: Option<RouteMode>) -> &mut T {
        if self.generation != generation || self.route != route {
            self.generation = generation;
            self.route = route;
            self.value = T::default();
        }
        &mut self.value
    }
}

#[derive(Default)]
pub(crate) struct ModuleRuntimeState {
    pub snapshots: ReadSnapshots,
    pub tokens: Mutex<GenerationScoped<ModuleTokens>>,
    pub learning_gate: tokio::sync::Mutex<()>,
    pub homework_files: Mutex<HomeworkFiles>,
    pub homework_file_gate: tokio::sync::Mutex<()>,
    pub bykc_access: tokio::sync::Mutex<()>,
    pub checkin_request_gates: Mutex<BTreeMap<String, Arc<tokio::sync::Mutex<()>>>>,
    pub checkin_progress: Mutex<CheckInProgress>,
    pub graduate_request_gate: tokio::sync::Mutex<()>,
    pub library_login_gate: tokio::sync::Mutex<()>,
    /// Serializes CGYY token acquisition across concurrent module reads/actions.
    pub cgyy_token_gate: tokio::sync::Mutex<()>,
    // In-memory safety journal, deliberately outside the resettable tokens/Identity.
    pub cgyy_safety: Mutex<BTreeMap<String, BookingSafety>>,
    pub cgyy_mutation_gate: tokio::sync::Mutex<()>,
    /// Serializes isolated cloud-print session establishment.
    pub cloud_print_auth_gate: tokio::sync::Mutex<()>,
    /// Serializes non-idempotent cloud-print uploads and deletions.
    pub cloud_print_write_gate: tokio::sync::Mutex<()>,
    /// Serializes isolated Bhpan Direct OAuth2 token acquisition.
    pub bhpan_auth_gate: tokio::sync::Mutex<()>,
    /// Serializes non-idempotent Bhpan mutations and uploads.
    pub bhpan_write_gate: tokio::sync::Mutex<()>,
    /// Bounded ledger of authorized same-account `silent_login()` generation
    /// transitions so concurrent reads reconcile cleanly without loosening
    /// sign-out / account-switch / `A -> B -> A` fail-closed isolation.
    pub silent_login_links: Mutex<SilentLoginLedger>,
    /// Serializes non-frozen `silent_login()` callers so sibling reads observe
    /// the recorded edge before deciding whether to re-invoke `silent_login()`.
    pub silent_login_gate: tokio::sync::Mutex<()>,
}

impl ModuleRuntimeState {
    pub(crate) fn clear_caches(&self) {
        self.snapshots.clear();
        {
            let mut scoped = self.tokens.lock();
            scoped.value.cgyy_token = None;
            scoped.value.cgyy_booking = None;
            scoped.value.cloud_print_cookies = None;
            scoped.value.bhpan_token = None;
            scoped.value.bhpan_share_auth = None;
        }
        *self.checkin_progress.lock() = Default::default();
    }

    pub(crate) fn clear_checkin_progress(&self) {
        *self.checkin_progress.lock() = Default::default();
    }

    #[cfg_attr(not(test), allow(dead_code))]
    pub(crate) fn record_silent_login_transition(&self, account: &str, from_gen: u64, to_gen: u64) {
        self.silent_login_links
            .lock()
            .record_edge(account, from_gen, to_gen);
    }

    #[cfg_attr(not(test), allow(dead_code))]
    pub(crate) fn is_silent_login_chain(&self, account: &str, from_gen: u64, to_gen: u64) -> bool {
        self.silent_login_links
            .lock()
            .has_chain(account, from_gen, to_gen)
    }

    pub(crate) fn begin_in_flight_silent_login(
        &self,
        account: &str,
        from_gen: u64,
        active_route: Option<RouteMode>,
        started_at_ms: i64,
    ) -> InFlightSilentLoginGuard<'_> {
        self.silent_login_links.lock().in_flight = Some(InFlightSilentLogin {
            account: account.to_owned(),
            from_gen,
            active_route,
            started_at_ms,
        });
        InFlightSilentLoginGuard {
            modules: self,
            active: true,
        }
    }

    pub(crate) fn is_silent_login_chain_with_identity(
        &self,
        account: &str,
        from_gen: u64,
        to_gen: u64,
        active_route: Option<RouteMode>,
        started_at_ms: i64,
    ) -> bool {
        if from_gen == to_gen {
            return true;
        }
        let ledger = self.silent_login_links.lock();
        if ledger.has_chain(account, from_gen, to_gen) {
            return true;
        }
        ledger.in_flight.as_ref().is_some_and(|pending| {
            pending.account == account
                && pending.active_route == active_route
                && pending.started_at_ms == started_at_ms
                && to_gen == pending.from_gen.wrapping_add(1)
                && ledger.has_chain(account, from_gen, pending.from_gen)
        })
    }

    pub(crate) fn poison_events(&self) -> u64 {
        self.tokens.poison_count()
            + self.checkin_request_gates.poison_count()
            + self.checkin_progress.poison_count()
            + self.cgyy_safety.poison_count()
            + self.homework_files.poison_count()
            + self.silent_login_links.poison_count()
            + self.snapshots.poison_events()
    }
}
