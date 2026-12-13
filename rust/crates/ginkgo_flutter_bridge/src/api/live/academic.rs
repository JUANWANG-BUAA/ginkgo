//! Feature implementation behind the stable live API.
use super::*;

static SCHEDULE_READ_GATE: tokio::sync::Mutex<()> = tokio::sync::Mutex::const_new(());

pub(super) async fn load_schedule(
    term_id: Option<String>,
    week: Option<i32>,
    force_refresh: bool,
) -> ScheduleResponse {
    let share_cold_default = !force_refresh && term_id.is_none() && week.is_none();
    let input = ScheduleQueryInput {
        term_id,
        week,
        force_refresh,
    };
    match with_session_read_service(|service| async move {
        let _coalesce = if share_cold_default {
            try_coalesce(&SCHEDULE_READ_GATE).await
        } else {
            None
        };
        service.load_schedule(&input).await
    })
    .await
    {
        Ok(outcome) => schedule_response(outcome),
        Err(error) => schedule_failure(error.code.clone().into(), error.detail),
    }
}

pub(super) async fn load_today(force_refresh: bool) -> TodayResponse {
    match with_session_read_service(|service| async move {
        let _coalesce = if !force_refresh {
            try_coalesce(&SCHEDULE_READ_GATE).await
        } else {
            None
        };
        service.load_today(force_refresh).await
    })
    .await
    {
        Ok(outcome) => today_response(outcome),
        Err(error) => crate::api::dto_mappers::today_failure(&error),
    }
}

pub(super) async fn load_checkin_today(force_refresh: bool) -> CheckInResponse {
    match with_module_read_service(ModuleAccess::CheckIn, |service| {
        service.load_checkin(force_refresh)
    })
    .await
    {
        Ok(outcome) => checkin_response(outcome),
        Err(error) => checkin_failure(error.code.clone().into(), error.detail),
    }
}

pub(super) async fn load_grade_terms() -> GradeTermsResponse {
    match with_session_read_service(|service| service.load_grade_terms()).await {
        Ok(terms) => GradeTermsResponse {
            terms: terms
                .into_iter()
                .map(crate::api::dto_mappers::schedule_term)
                .collect(),
            failure: None,
            failure_detail: None,
        },
        Err(error) => {
            let (failure, failure_detail) = failure(&error);
            GradeTermsResponse {
                terms: vec![],
                failure,
                failure_detail,
            }
        }
    }
}

pub(super) async fn load_grades(term_code: Option<String>, force_refresh: bool) -> GradeResponse {
    match with_session_read_service(|service| {
        service.load_grades(term_code.as_deref(), force_refresh)
    })
    .await
    {
        Ok(outcome) => grade_response(outcome),
        Err(error) => grade_failure(error.code.clone().into(), error.detail),
    }
}
