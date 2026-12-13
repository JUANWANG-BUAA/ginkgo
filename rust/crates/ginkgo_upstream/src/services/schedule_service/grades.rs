//! Grades and grade-term orchestration.
use super::{GradeData, GradeOutcome};
use crate::{
    adapters::{
        grades_http,
        schedule_http::{self, Portal},
    },
    auth::CredentialVault,
    codecs::{grades, schedule::Term},
    foundation::http::HttpTransport,
    services::{
        recovery::{RecoveryPolicy, TrackedOwner},
        session_service::SchoolClient,
    },
    AppError, ErrorCode,
};
use ginkgo_domain::ports::GradeSource;

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    async fn fetch_terms(&self, owner: &TrackedOwner) -> Result<Vec<Term>, AppError> {
        let graduate = owner.with_module_tokens(self, |tokens| tokens.graduate_schedule)?;
        if !graduate
            && matches!(
                schedule_http::detect_portal(&self.session).await,
                Ok(Portal::Undergraduate)
            )
        {
            let terms = schedule_http::load_terms(&self.session).await?;
            owner.check(self)?;
            return Ok(terms);
        }
        let data = self.fetch_graduate_schedule(None, None).await?;
        self.remember_graduate_source(owner)?;
        Ok(data.terms)
    }

    async fn fetch_grades(
        &self,
        owner: &TrackedOwner,
        term_code: Option<&str>,
    ) -> Result<GradeData, AppError> {
        let term_id = match term_code {
            Some(code) => code.trim().to_owned(),
            None => {
                let terms = self.fetch_terms(owner).await?;
                terms
                    .iter()
                    .find(|term| term.selected)
                    .or_else(|| terms.first())
                    .map(|term| term.id.clone())
                    .ok_or_else(|| AppError::new(ErrorCode::ServiceUnavailable))?
            }
        };
        grades::term_parts(&term_id)?;
        let courses = grades_http::load_grades(&self.session, &term_id).await?;
        let summary = grades::summarize(&courses);
        Ok(GradeData {
            term_id,
            courses,
            summary,
        })
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> GradeSource for SchoolClient<T, V> {
    async fn load_grades(
        &self,
        term_code: Option<&str>,
        force_refresh: bool,
    ) -> Result<GradeOutcome, AppError> {
        let owner = TrackedOwner::capture(self)?;
        if term_code.is_some_and(|code| code.trim().is_empty()) {
            return Err(AppError::invalid());
        }
        let cache_key = term_code
            .map(|code| code.trim().to_owned())
            .unwrap_or_else(|| "__current__".into());
        self.read_snapshot_with_recovery(
            &self.modules.snapshots.grades,
            cache_key,
            force_refresh,
            &owner,
            RecoveryPolicy::SESSION_ONLY,
            || self.fetch_grades(&owner, term_code),
        )
        .await
    }

    async fn load_grade_terms(&self) -> Result<Vec<Term>, AppError> {
        let owner = TrackedOwner::capture(self)?;
        let fetched = self
            .run_with_recovery(&owner, RecoveryPolicy::SESSION_ONLY, || {
                self.fetch_terms(&owner)
            })
            .await;
        owner.check(self)?;
        fetched
    }
}
