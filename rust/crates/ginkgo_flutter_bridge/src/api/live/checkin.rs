//! Feature implementation behind the stable live API.
use super::*;

pub struct CheckinLoadProgressDto {
    pub phase: String,
    pub elapsed_ms: Option<i64>,
}

pub struct CheckinLoadProgressResponse {
    pub data: Option<CheckinLoadProgressDto>,
    pub failure: Option<FailureCode>,
}

pub async fn load_checkin_today(force_refresh: bool) -> CheckInResponse {
    match with_module_read_service(ModuleAccess::CheckIn, |service| {
        service.load_checkin(force_refresh)
    })
    .await
    {
        Ok(outcome) => checkin_response(outcome),
        Err(error) => checkin_failure(error.code.clone().into(), error.detail),
    }
}

/// Observe the current read without issuing any school request.
pub async fn checkin_load_progress() -> CheckinLoadProgressResponse {
    let data = match SERVICE.get() {
        Some(service) => checkin_progress_dto(service.checkin_load_progress()),
        None => CheckinLoadProgressDto {
            phase: String::new(),
            elapsed_ms: None,
        },
    };
    CheckinLoadProgressResponse {
        data: Some(data),
        failure: None,
    }
}

/// `elapsed_ms` is a `u128` locally; a read that outlives signed milliseconds
/// is not a real case, so the bridge narrows it instead of widening the DTO.
fn checkin_progress_dto(
    progress: ginkgo_core::application::CheckInLoadProgress,
) -> CheckinLoadProgressDto {
    CheckinLoadProgressDto {
        phase: progress.phase,
        elapsed_ms: progress
            .elapsed_ms
            .map(|value| i64::try_from(value).unwrap_or(i64::MAX)),
    }
}

/// Historical day in Asia/Shanghai, yyyy-MM-dd; no sign-in submission.
pub async fn load_checkin_on_date(date: String, force_refresh: bool) -> CheckInResponse {
    let result = with_module_read_service(ModuleAccess::CheckIn, |service| {
        service.load_checkin_on_date(Some(date), force_refresh)
    })
    .await;
    match result {
        Ok(outcome) => checkin_response(outcome),
        Err(error) => checkin_failure(error.code.clone().into(), error.detail),
    }
}

pub async fn prepare_checkin_qr(
    course_id: String,
    revalidate_course: bool,
    offset_ms: u32,
) -> CheckInQrResponse {
    let result = with_module_read_service(ModuleAccess::CheckIn, |service| {
        service.prepare_checkin_qr(&course_id, revalidate_course, offset_ms)
    })
    .await;
    match result {
        Ok(ticket) => crate::api::dto_mappers::checkin_qr_response(ticket, false),
        Err(error) => crate::api::dto_mappers::checkin_qr_failure(course_id, false, &error),
    }
}

#[cfg(test)]
mod progress_tests {
    use super::*;

    #[test]
    fn progress_narrows_u128_milliseconds_without_fabricating_a_value() {
        use ginkgo_core::application::CheckInLoadProgress;
        let running = checkin_progress_dto(CheckInLoadProgress {
            phase: "courses".into(),
            elapsed_ms: Some(2_500),
            stages: Vec::new(),
        });
        assert_eq!(running.phase, "courses");
        assert_eq!(running.elapsed_ms, Some(2_500));

        // No timer started yet: the elapsed value stays absent, not zero.
        let idle = checkin_progress_dto(CheckInLoadProgress {
            phase: "idle".into(),
            elapsed_ms: None,
            stages: Vec::new(),
        });
        assert_eq!(idle.elapsed_ms, None);
    }

    #[tokio::test]
    async fn checkin_load_progress_observes_without_initializing_live_service() {
        let _serial = TEST_GATE.lock().await;
        let was_initialized = SERVICE.get().is_some();
        let response = checkin_load_progress().await;
        assert!(response.failure.is_none());
        assert!(response.data.is_some());
        assert_eq!(
            SERVICE.get().is_some(),
            was_initialized,
            "checkin_load_progress must use SERVICE.get() and never initialize the live runtime"
        );
    }
}
