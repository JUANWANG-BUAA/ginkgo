//! CGYY commands depend only on business ports and a minimal local restart guard.
use super::*;
use crate::cgyy_pending_store::{CgyyPendingStore, Pending, SyncFileCgyyPendingStore};
use ginkgo_domain::features::cgyy_booking::{CgyyActionResult, CgyyCommand};
use serde::Deserialize;
use std::path::Path;

/// Deserializes a field that was explicitly present in the JSON envelope as a
/// non-empty string. When the key is omitted, `#[serde(default)]` produces `None`
/// without invoking this function, so explicit `null`, non-strings, and blank
/// strings are all rejected with `AppError::invalid()`.
fn deserialize_present_non_empty<'de, D>(deserializer: D) -> Result<Option<String>, D::Error>
where
    D: serde::Deserializer<'de>,
{
    let value = String::deserialize(deserializer)?;
    if value.trim().is_empty() {
        return Err(serde::de::Error::custom("empty envelope field"));
    }
    Ok(Some(value))
}

#[derive(Deserialize)]
struct CgyyEnvelope {
    #[serde(flatten)]
    command: CgyyCommand,
    #[serde(default, deserialize_with = "deserialize_present_non_empty")]
    storage_root: Option<String>,
    #[serde(default, deserialize_with = "deserialize_present_non_empty")]
    expected_account: Option<String>,
}

impl<U: CgyyMutationSource + SessionSource> Workspace<U> {
    pub async fn execute_cgyy_json(&self, envelope: &str) -> Result<CgyyActionResult, AppError> {
        self.execute_cgyy_json_with_store(envelope, &SyncFileCgyyPendingStore)
            .await
    }

    pub async fn execute_cgyy_json_with_store<S: CgyyPendingStore>(
        &self,
        envelope: &str,
        store: &S,
    ) -> Result<CgyyActionResult, AppError> {
        let parsed: CgyyEnvelope =
            serde_json::from_str(envelope).map_err(|_| AppError::invalid())?;
        let root = parsed.storage_root.as_deref().map(Path::new);
        self.execute_cgyy_stored(
            parsed.command,
            root,
            parsed.expected_account.as_deref(),
            store,
        )
        .await
    }

    /// Legacy typed entry: only reads are allowed without an application-support root.
    /// Mutating callers must use the JSON envelope so they cannot bypass the restart guard.
    pub async fn execute_cgyy(&self, command: CgyyCommand) -> Result<CgyyActionResult, AppError> {
        self.execute_cgyy_stored(command, None, None, &SyncFileCgyyPendingStore)
            .await
    }

    async fn execute_cgyy_stored<S: CgyyPendingStore>(
        &self,
        command: CgyyCommand,
        root: Option<&Path>,
        expected_account: Option<&str>,
        store: &S,
    ) -> Result<CgyyActionResult, AppError> {
        let read_only = matches!(command, CgyyCommand::Options { .. } | CgyyCommand::Review);
        if !read_only && !root.is_some_and(Path::is_absolute) {
            return Err(AppError::invalid());
        }
        // An optional caller binding is only a precondition, never an identity source.
        // Check before every filesystem or port action, including options and review.
        let account = if expected_account.is_some() || !read_only {
            Some(self.upstream.account()?)
        } else {
            None
        };
        if expected_account.is_some() && expected_account != account.as_deref() {
            return Err(AppError::session_expired());
        }
        if read_only {
            // Neither read clears a pending marker, including a malformed one.
            return self.upstream.execute_cgyy(command).await;
        }
        let root = root.ok_or_else(AppError::invalid)?;
        // Never use an account provided by the JSON caller.
        let account = account.ok_or_else(AppError::session_expired)?;
        if account.trim().is_empty() {
            return Err(AppError::invalid());
        }
        match command {
            CgyyCommand::Status => {
                let pending = store.inspect(root, &account).await?;
                let result = self.upstream.execute_cgyy(command).await;
                if pending != Pending::Missing {
                    // Disk evidence remains authoritative even if the status port fails.
                    Ok(pending_result())
                } else {
                    result
                }
            }
            CgyyCommand::Acknowledge { .. } => {
                // The upstream validates the fresh review id, account/generation and TTL.
                // Do not clear corrupt files, or report ready, before that validation.
                let mut result = self.upstream.execute_cgyy(command).await?;
                if matches!(result.state.as_str(), "reviewed" | "ready") {
                    store.clear(root, &account).await?;
                    result.state = "ready".into();
                }
                Ok(result)
            }
            CgyyCommand::Prepare { .. } | CgyyCommand::Cancel { .. } => {
                if !store.create(root, &account).await? {
                    return Ok(pending_result());
                }
                self.execute_cgyy_marked(command, store, root, &account)
                    .await
            }
            CgyyCommand::Submit { .. } => {
                match store.inspect(root, &account).await? {
                    Pending::Locked => return Ok(pending_result()),
                    Pending::Missing if !store.create(root, &account).await? => {
                        return Ok(pending_result())
                    }
                    _ => {}
                }
                // A valid existing marker is expected for prepare -> submit. Upstream's
                // one-shot, in-memory context rejects stale/replayed/restarted challenges.
                self.execute_cgyy_marked(command, store, root, &account)
                    .await
            }
            // Statically unreachable today; a future CgyyCommand variant must fail
            // closed instead of aborting the FFI process.
            _ => Err(AppError::changed()),
        }
    }

    async fn execute_cgyy_marked<S: CgyyPendingStore>(
        &self,
        command: CgyyCommand,
        store: &S,
        root: &Path,
        account: &str,
    ) -> Result<CgyyActionResult, AppError> {
        // No sync lock is held across await. Whole-workflow serialization is supplied
        // by the FFI global write gate; direct concurrent clients need their own gate.
        let result = self.upstream.execute_cgyy(command).await?;
        if matches!(
            result.state.as_str(),
            "accepted" | "rejected" | "notSubmitted" | "not_submitted"
        ) {
            store.clear(root, account).await?;
        }
        // Err, challenge, uncertain and every unknown state leave the marker intact.
        Ok(result)
    }
}

#[cfg(test)]
mod tests;

fn pending_result() -> CgyyActionResult {
    CgyyActionResult::message(
        "uncertain",
        "上次操作结果待核实，请先回查我的预约并手动确认，勿重复提交",
    )
}

impl<U: CgyySource> Workspace<U> {
    pub async fn load_cgyy(&self, query: CgyyQuery, force: bool) -> Result<CgyyOutcome, AppError> {
        self.upstream.load_cgyy(query, force).await
    }
}
