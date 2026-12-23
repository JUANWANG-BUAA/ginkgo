//! Campus notices, career calendar, cultural activities, and campus-card balance.
use super::*;

pub struct NoticeDto {
    pub title: String,
    pub summary: String,
    pub published_at: String,
    pub url: String,
}

/// A failure may accompany data only when it is a previous successful snapshot.
pub struct NoticesResponse {
    pub data: Option<Vec<NoticeDto>>,
    pub failure: Option<FailureCode>,
}

pub struct CampusCardBalanceResponse {
    pub balance_minor: Option<i64>,
    pub fetched_at: Option<String>,
    pub failure: Option<FailureCode>,
    pub failure_detail: Option<String>,
}

pub struct CareerEventDto {
    pub id: String,
    pub title: String,
    pub campus: String,
    pub place: String,
    pub begins_at: String,
    pub ends_at: String,
    pub fair_type: String,
    pub status: String,
    pub url: String,
}

pub struct CareerEventsDto {
    pub month: String,
    pub events: Vec<CareerEventDto>,
    pub fetched_at: String,
}

/// A failure may accompany data only when it is a previous successful snapshot.
pub struct CareerEventsResponse {
    pub data: Option<CareerEventsDto>,
    pub failure: Option<FailureCode>,
}

pub struct CampusActivityDto {
    pub id: String,
    pub title: String,
    pub category: String,
    pub published_at: String,
    pub activity_time: String,
    pub place: String,
    pub url: String,
}

pub struct CampusActivitiesDto {
    pub page: i32,
    pub activities: Vec<CampusActivityDto>,
    pub fetched_at: String,
}

/// Published and displayed dates stay separate fields; neither is a deadline.
pub struct CampusActivitiesResponse {
    pub data: Option<CampusActivitiesDto>,
    pub failure: Option<FailureCode>,
}

pub async fn load_notices(force_refresh: bool) -> NoticesResponse {
    let result = with_public_read(|public| public.load_notices(force_refresh)).await;
    notices_response(result)
}

pub async fn load_department_notices(department: String, force_refresh: bool) -> NoticesResponse {
    use ginkgo_core::application::Department;
    let board = match department.as_str() {
        "academic" => Department::Academic,
        "graduate" => Department::Graduate,
        "students" => Department::Students,
        "sports" => Department::Sports,
        _ => return notices_response(Err(AppError::invalid())),
    };
    notices_response(
        with_public_read(|public| public.department_notices(board, force_refresh)).await,
    )
}

fn notices_response(
    result: Result<ginkgo_core::application::NoticesOutcome, AppError>,
) -> NoticesResponse {
    match result {
        Ok(outcome) => NoticesResponse {
            data: Some(outcome.data.into_iter().map(notice_dto).collect()),
            failure: outcome.failure.map(|error| error.code.into()),
        },
        Err(error) => NoticesResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

fn notice_dto(notice: ginkgo_core::features::notices::Notice) -> NoticeDto {
    NoticeDto {
        title: notice.title,
        summary: notice.summary,
        published_at: notice.published_at,
        url: notice.url,
    }
}

/// The demo campus data is the same typed value the native adapter produces,
/// so the demo never has to encode JSON for the reader to decode it again.
pub fn load_demo_notices() -> NoticesResponse {
    match ginkgo_runtime::demo::demo_campus::load_demo_notices() {
        Ok(items) => NoticesResponse {
            data: Some(items.into_iter().map(notice_dto).collect()),
            failure: None,
        },
        Err(error) => NoticesResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

/// Public career-calendar events for a school month (YYYY-MM). Read-only.
pub async fn load_career_events(month: String, force_refresh: bool) -> CareerEventsResponse {
    let result =
        with_public_read(
            |public| async move { public.load_career_events(&month, force_refresh).await },
        )
        .await;
    career_events_response(result.map(|outcome| ginkgo_core::application::DataOutcome {
        data: outcome.data,
        failure: outcome.failure,
    }))
}

fn career_events_response(
    result: Result<
        ginkgo_core::application::DataOutcome<ginkgo_core::features::career::CareerEvents>,
        AppError,
    >,
) -> CareerEventsResponse {
    match result {
        Ok(outcome) => CareerEventsResponse {
            data: Some(CareerEventsDto {
                month: outcome.data.month,
                fetched_at: outcome.data.fetched_at,
                events: outcome
                    .data
                    .events
                    .into_iter()
                    .map(|event| CareerEventDto {
                        id: event.id,
                        title: event.title,
                        campus: event.campus,
                        place: event.place,
                        begins_at: event.begins_at,
                        ends_at: event.ends_at,
                        fair_type: event.fair_type,
                        status: event.status,
                        url: event.url,
                    })
                    .collect(),
            }),
            failure: outcome.failure.map(|error| error.code.into()),
        },
        Err(error) => CareerEventsResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

/// Public campus cultural activities (page 1-based). Read-only.
pub async fn load_campus_activities(page: i32, force_refresh: bool) -> CampusActivitiesResponse {
    let result =
        with_public_read(|public| public.load_campus_activities(page, force_refresh)).await;
    campus_activities_response(result.map(|outcome| ginkgo_core::application::DataOutcome {
        data: outcome.data,
        failure: outcome.failure,
    }))
}

fn campus_activities_response(
    result: Result<
        ginkgo_core::application::DataOutcome<
            ginkgo_core::features::campus_activities::CampusActivities,
        >,
        AppError,
    >,
) -> CampusActivitiesResponse {
    match result {
        Ok(outcome) => CampusActivitiesResponse {
            data: Some(CampusActivitiesDto {
                page: outcome.data.page,
                fetched_at: outcome.data.fetched_at,
                activities: outcome
                    .data
                    .activities
                    .into_iter()
                    .map(|activity| CampusActivityDto {
                        id: activity.id,
                        title: activity.title,
                        category: activity.category,
                        published_at: activity.published_at,
                        activity_time: activity.activity_time,
                        place: activity.place,
                        url: activity.url,
                    })
                    .collect(),
            }),
            failure: outcome.failure.map(|error| error.code.into()),
        },
        Err(error) => CampusActivitiesResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

/// Explicit, user-triggered campus-card balance read. No disk cache or bank data.
pub async fn load_campus_card_balance() -> CampusCardBalanceResponse {
    let result = with_session_read_service(|service| service.campus_card_balance()).await;
    match result {
        Ok(balance) => CampusCardBalanceResponse {
            balance_minor: Some(balance.balance_minor),
            fetched_at: Some(balance.fetched_at),
            failure: None,
            failure_detail: None,
        },
        Err(error) => {
            let (failure, failure_detail) = failure(&error);
            CampusCardBalanceResponse {
                balance_minor: None,
                fetched_at: None,
                failure,
                failure_detail,
            }
        }
    }
}

/// Synthetic balance for the isolated demo workspace.
pub fn load_demo_campus_card_balance() -> CampusCardBalanceResponse {
    let balance = ginkgo_runtime::demo::demo_campus::campus_card_balance();
    CampusCardBalanceResponse {
        balance_minor: Some(balance.balance_minor),
        fetched_at: Some(balance.fetched_at),
        failure: None,
        failure_detail: None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn career_typed_response_preserves_empty_snapshot_failure_and_event_fields() {
        use ginkgo_core::features::career::{CareerEvent, CareerEvents};
        let make_data = |events| CareerEvents {
            month: "2026-10".into(),
            fetched_at: "2026-10-28T10:00:00+08:00".into(),
            events,
        };
        let empty = career_events_response(Ok(ginkgo_core::application::DataOutcome {
            data: make_data(vec![]),
            failure: None,
        }));
        assert!(empty.data.unwrap().events.is_empty());
        assert!(empty.failure.is_none());

        let stale = career_events_response(Ok(ginkgo_core::application::DataOutcome {
            data: make_data(vec![CareerEvent {
                id: "1".into(),
                title: "合成宣讲".into(),
                campus: "学院路".into(),
                place: "合成楼".into(),
                begins_at: "10:00".into(),
                ends_at: "11:00".into(),
                fair_type: "宣讲".into(),
                status: "学校原文".into(),
                url: "https://example.invalid".into(),
            }]),
            failure: Some(AppError::unavailable()),
        }));
        assert!(matches!(
            stale.failure,
            Some(FailureCode::ServiceUnavailable)
        ));
        let data = stale.data.unwrap();
        assert_eq!(data.fetched_at, "2026-10-28T10:00:00+08:00");
        let event = &data.events[0];
        assert_eq!(
            (&*event.id, &*event.title, &*event.campus, &*event.place),
            ("1", "合成宣讲", "学院路", "合成楼")
        );
        assert_eq!(
            (
                &*event.begins_at,
                &*event.ends_at,
                &*event.fair_type,
                &*event.status,
                &*event.url
            ),
            (
                "10:00",
                "11:00",
                "宣讲",
                "学校原文",
                "https://example.invalid"
            )
        );

        let error = career_events_response(Err(AppError::session_expired()));
        assert!(error.data.is_none());
        assert!(matches!(error.failure, Some(FailureCode::SessionExpired)));
    }

    #[test]
    fn campus_activities_typed_response_keeps_both_dates_and_the_stale_snapshot() {
        use ginkgo_core::features::campus_activities::{CampusActivities, CampusActivity};
        let make_data = |activities| CampusActivities {
            page: 2,
            fetched_at: "2026-10-28T10:00:00+08:00".into(),
            activities,
        };
        let empty = campus_activities_response(Ok(ginkgo_core::application::DataOutcome {
            data: make_data(vec![]),
            failure: None,
        }));
        // A confirmed empty page is data, not a failure.
        assert!(empty.data.unwrap().activities.is_empty());
        assert!(empty.failure.is_none());

        let stale = campus_activities_response(Ok(ginkgo_core::application::DataOutcome {
            data: make_data(vec![CampusActivity {
                id: "xswh:0".into(),
                title: "合成讲座".into(),
                category: "讲座".into(),
                published_at: "2026年10月23日".into(),
                activity_time: "10月28日".into(),
                place: "合成报告厅".into(),
                url: "https://example.invalid/info.htm".into(),
            }]),
            failure: Some(AppError::network_unreachable()),
        }));
        assert!(matches!(
            stale.failure,
            Some(FailureCode::NetworkUnreachable)
        ));
        let data = stale.data.unwrap();
        assert_eq!(data.page, 2);
        assert_eq!(data.fetched_at, "2026-10-28T10:00:00+08:00");
        let activity = &data.activities[0];
        // Publish date and event date stay separate: neither is a deadline.
        assert_eq!(
            (&*activity.published_at, &*activity.activity_time),
            ("2026年10月23日", "10月28日")
        );
        assert_eq!(
            (
                &*activity.id,
                &*activity.title,
                &*activity.category,
                &*activity.place,
                &*activity.url
            ),
            (
                "xswh:0",
                "合成讲座",
                "讲座",
                "合成报告厅",
                "https://example.invalid/info.htm"
            )
        );

        let error = campus_activities_response(Err(AppError::changed()));
        assert!(error.data.is_none());
        assert!(matches!(error.failure, Some(FailureCode::ChangedResponse)));
    }

    #[test]
    fn demo_campus_card_balance_comes_from_demo_campus_source() {
        let expected = ginkgo_runtime::demo::demo_campus::campus_card_balance();
        let response = load_demo_campus_card_balance();
        assert_eq!(response.balance_minor, Some(expected.balance_minor));
        assert_eq!(response.fetched_at, Some(expected.fetched_at));
        assert!(response.failure.is_none());
    }
}
