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
use crate::{auth::session::RouteMode, codecs::checkin::IClassSession, foundation::mutex::Mutex};
use std::{collections::BTreeMap, sync::Arc};

/// Ephemeral per-module tokens bound to a single authenticated `(generation, route)`
/// scope. Accessing with a new generation or route automatically discards stale
/// tokens from prior logins, sign-outs, or route switches.
#[derive(Default)]
pub(crate) struct ModuleTokens {
    pub iclass: Option<IClassSession>,
    pub library_token: Option<String>,
    pub cgyy_token: Option<String>,
    pub cgyy_booking: Option<BookingContext>,
    /// UBAA remembers a successful GSMIS source for this authenticated lifetime.
    pub graduate_schedule: bool,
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
}

impl ModuleRuntimeState {
    pub(crate) fn clear_caches(&self) {
        self.snapshots.clear();
        {
            let mut scoped = self.tokens.lock();
            scoped.value.cgyy_token = None;
            scoped.value.cgyy_booking = None;
        }
        *self.checkin_progress.lock() = Default::default();
    }

    pub(crate) fn clear_checkin_progress(&self) {
        *self.checkin_progress.lock() = Default::default();
    }

    pub(crate) fn poison_events(&self) -> u64 {
        self.tokens.poison_count()
            + self.checkin_request_gates.poison_count()
            + self.checkin_progress.poison_count()
            + self.cgyy_safety.poison_count()
            + self.homework_files.poison_count()
            + self.snapshots.poison_events()
    }
}
