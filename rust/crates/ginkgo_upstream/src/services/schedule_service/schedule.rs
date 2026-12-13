//! Undergraduate and graduate weekly schedule orchestration.
use super::{
    beijing_today, preferred_graduate_term_id, preferred_undergraduate_term_id, ScheduleData,
    ScheduleOutcome, ScheduleQueryInput,
};
use crate::{
    adapters::{
        graduate_schedule_http,
        schedule_http::{self, Portal},
    },
    auth::CredentialVault,
    foundation::http::HttpTransport,
    services::{
        recovery::{RecoveryPolicy, TrackedOwner},
        session_service::SchoolClient,
    },
    AppError, ErrorCode,
};
use ginkgo_domain::ports::ScheduleSource;

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    pub(super) async fn fetch_schedule(
        &self,
        owner: &TrackedOwner,
        term_id: Option<&str>,
        week: Option<i32>,
    ) -> Result<ScheduleData, AppError> {
        let graduate = owner.with_module_tokens(self, |tokens| tokens.graduate_schedule)?;
        if !graduate
            && matches!(
                schedule_http::detect_portal(&self.session).await,
                Ok(Portal::Undergraduate)
            )
        {
            let data = self.fetch_undergraduate_schedule(term_id, week).await?;
            owner.check(self)?;
            return Ok(data);
        }
        // Match UBAA withScheduleAccess: a failed undergraduate probe/query
        // must not block the documented GSMIS data source.
        let data = self.fetch_graduate_schedule(term_id, week).await?;
        self.remember_graduate_source(owner)?;
        Ok(data)
    }

    pub(super) fn remember_graduate_source(&self, owner: &TrackedOwner) -> Result<(), AppError> {
        owner.with_module_tokens(self, |tokens| {
            tokens.graduate_schedule = true;
        })
    }

    async fn fetch_undergraduate_schedule(
        &self,
        term_id: Option<&str>,
        week: Option<i32>,
    ) -> Result<ScheduleData, AppError> {
        let terms = schedule_http::load_terms(&self.session).await?;
        let preferred = beijing_today()
            .map(preferred_undergraduate_term_id)
            .unwrap_or_default();
        let Some(term) = terms
            .iter()
            .find(|term| Some(term.id.as_str()) == term_id)
            .or_else(|| terms.iter().find(|term| term.selected))
            .or_else(|| {
                terms
                    .iter()
                    .find(|term| !preferred.is_empty() && term.id <= preferred)
            })
            .or_else(|| terms.first())
            .cloned()
        else {
            // A signed-in student always has at least one term; an empty list
            // means the portal did not return data, not "no classes".
            return Err(AppError::with_detail(
                ErrorCode::ChangedResponse,
                "schedule_terms_empty",
            ));
        };
        let weeks = schedule_http::load_weeks(&self.session, &term.id).await?;
        if weeks.is_empty() {
            return Err(AppError::with_detail(
                ErrorCode::ChangedResponse,
                "schedule_weeks_empty",
            ));
        }
        let week_number = week
            .or_else(|| {
                weeks
                    .iter()
                    .find(|week| week.current)
                    .map(|week| week.number)
            })
            .or_else(|| weeks.first().map(|week| week.number))
            .unwrap_or(0);
        let courses = if weeks.iter().any(|item| item.number == week_number) {
            let mut courses =
                schedule_http::load_week_courses(&self.session, &term.id, week_number).await?;
            if courses.is_empty() && schedule_http::activate_portal(&self.session).await.is_ok() {
                // BYXT can answer an uninitialised student context with an
                // empty list. One activation plus one repeat of the same read;
                // a genuinely empty week stays empty.
                courses =
                    schedule_http::load_week_courses(&self.session, &term.id, week_number).await?;
            }
            courses
        } else {
            vec![]
        };
        // Exams are term-wide; a portal that forbids them must not hide the
        // weekly timetable.
        let exams = match schedule_http::load_exams(&self.session, &term.id).await {
            Ok(exams) => exams,
            Err(error) if error.code == ErrorCode::UnsupportedPortal => vec![],
            Err(error) => return Err(error),
        };
        Ok(ScheduleData {
            terms,
            weeks,
            term_id: term.id,
            week_number,
            courses,
            exams,
        })
    }

    pub(super) async fn fetch_graduate_schedule(
        &self,
        term_id: Option<&str>,
        week: Option<i32>,
    ) -> Result<ScheduleData, AppError> {
        let mut terms = graduate_schedule_http::load_terms(&self.session)
            .await
            .map_err(|error| {
                if error.detail.is_some() {
                    error
                } else {
                    AppError::with_detail(error.code, "graduate_terms")
                }
            })?;
        if terms.is_empty() {
            return Err(AppError::with_detail(
                ErrorCode::ChangedResponse,
                "graduate_terms_empty",
            ));
        }
        let (term, graduate) = if let Some(requested) = term_id {
            let term = terms
                .iter()
                .find(|term| term.id == requested)
                .or_else(|| terms.first())
                .cloned()
                .expect("non-empty terms");
            let schedule = self.load_graduate_term_schedule(&term.id).await?;
            (term, schedule)
        } else {
            let preferred = beijing_today()
                .map(preferred_graduate_term_id)
                .unwrap_or_default();
            let primary_idx = terms
                .iter()
                .position(|term| !preferred.is_empty() && term.id <= preferred)
                .unwrap_or(0);
            let primary_term = terms[primary_idx].clone();
            let primary_schedule = self.load_graduate_term_schedule(&primary_term.id).await?;
            if !primary_schedule.weeks.is_empty() {
                (primary_term, primary_schedule)
            } else if let Some(fallback_term) = terms.get(primary_idx + 1).cloned() {
                // GSMIS opens next semester's term entry weeks before publishing
                // its timetable (and summer terms often have no courses). Probe
                // the immediately preceding term once before accepting empty.
                match self.load_graduate_term_schedule(&fallback_term.id).await {
                    Ok(fallback_schedule) if !fallback_schedule.weeks.is_empty() => {
                        (fallback_term, fallback_schedule)
                    }
                    _ => (primary_term, primary_schedule),
                }
            } else {
                (primary_term, primary_schedule)
            }
        };
        for item in &mut terms {
            item.selected = item.id == term.id;
        }
        let week_number = week
            .or_else(|| {
                graduate
                    .weeks
                    .iter()
                    .find(|week| week.current)
                    .map(|week| week.number)
            })
            .or_else(|| graduate.weeks.first().map(|week| week.number))
            .unwrap_or(0);
        let courses = graduate
            .courses_by_week
            .get(&week_number)
            .cloned()
            .unwrap_or_default();
        Ok(ScheduleData {
            terms,
            weeks: graduate.weeks,
            term_id: term.id,
            week_number,
            courses,
            // GSMIS exams are not exposed by the documented graduate portal.
            exams: vec![],
        })
    }

    async fn load_graduate_term_schedule(
        &self,
        term_id: &str,
    ) -> Result<graduate_schedule_http::GraduateSchedule, AppError> {
        graduate_schedule_http::load_schedule(&self.session, term_id)
            .await
            .map_err(|error| {
                if error.detail.is_some() {
                    error
                } else {
                    AppError::with_detail(error.code, "graduate_schedule")
                }
            })
    }

    pub(super) async fn load_schedule_owned(
        &self,
        owner: &TrackedOwner,
        input: &ScheduleQueryInput,
    ) -> Result<ScheduleOutcome, AppError> {
        if input.week.is_some_and(|week| !(1..=30).contains(&week)) {
            return Err(AppError::invalid());
        }
        let key = (input.term_id.clone(), input.week);
        self.read_snapshot_with_recovery(
            &self.modules.snapshots.schedules,
            key,
            input.force_refresh,
            owner,
            RecoveryPolicy::SESSION_ONLY,
            || self.fetch_schedule(owner, input.term_id.as_deref(), input.week),
        )
        .await
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> ScheduleSource for SchoolClient<T, V> {
    async fn load_schedule(&self, input: &ScheduleQueryInput) -> Result<ScheduleOutcome, AppError> {
        let owner = TrackedOwner::capture(self)?;
        self.load_schedule_owned(&owner, input).await
    }
}
