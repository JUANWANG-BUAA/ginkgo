//! Feature implementation behind the stable live API.
use super::*;

pub(super) async fn edit_tasks(
    root: String,
    demo: bool,
    action: String,
    id: Option<String>,
    title: Option<String>,
    due: Option<String>,
    completed: Option<bool>,
) -> LocalTasksResponse {
    // Local CRUD waits for the session gate instead of failing while a login
    // holds the write lock: the command is queued, never silently dropped.
    // The gate wait and the write are both bounded, so the command always
    // terminates even if the disk stalls.
    let result = with_session_read(|| async {
        // The account namespace comes from the authenticated Rust session, never
        // from a Dart-supplied identifier.
        let account = if demo {
            "ginkgo-isolated-demo".to_owned()
        } else {
            match service() {
                Ok(service) => match service.status().account.clone() {
                    Some(account) => account,
                    None => return Err(AppError::session_expired()),
                },
                Err(error) => return Err(error),
            }
        };
        // Local storage does blocking fsync work; keep it off the async worker so a
        // large待办 file cannot stall other commands.
        tokio::task::spawn_blocking(move || {
            ginkgo_core::application::tasks_service::edit(
                std::path::Path::new(&root),
                &account,
                &action,
                id.as_deref(),
                title.as_deref(),
                due.as_deref(),
                completed,
            )
        })
        .await
        .unwrap_or_else(|_| Err(AppError::unavailable()))
    })
    .await;
    local_tasks_response(result)
}

fn local_tasks_response(
    result: Result<Vec<ginkgo_core::features::tasks::Task>, AppError>,
) -> LocalTasksResponse {
    match result {
        Ok(tasks) => LocalTasksResponse {
            data: Some(
                tasks
                    .into_iter()
                    .map(|task| LocalTaskDto {
                        id: task.id,
                        title: task.title,
                        due: task.due,
                        completed: task.completed,
                        source_assignment_id: task.source.map(|source| match source {
                            ginkgo_core::features::tasks::TaskSource::Homework {
                                assignment_id,
                            } => assignment_id,
                        }),
                    })
                    .collect(),
            ),
            failure: None,
        },
        Err(error) => LocalTasksResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

pub(super) async fn load_notices(force_refresh: bool) -> NoticesResponse {
    let result = match service() {
        Ok(service) => with_session_read(|| service.load_notices(force_refresh)).await,
        Err(error) => Err(error),
    };
    notices_response(result)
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
pub(super) fn load_demo_notices() -> NoticesResponse {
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

pub(super) async fn load_career_events(month: String, force_refresh: bool) -> CareerEventsResponse {
    let result = match service() {
        Ok(service) => {
            with_session_read(|| service.load_career_events(&month, force_refresh)).await
        }
        Err(error) => Err(error),
    };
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

pub(super) async fn load_campus_activities(
    page: i32,
    force_refresh: bool,
) -> CampusActivitiesResponse {
    let result = match service() {
        Ok(service) => {
            with_session_read(|| service.load_campus_activities(page, force_refresh)).await
        }
        Err(error) => Err(error),
    };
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

pub(super) async fn load_campus_card_balance() -> CampusCardBalanceResponse {
    let result = match service() {
        Ok(service) => with_session_read(|| service.campus_card_balance()).await,
        Err(error) => Err(error),
    };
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

pub(super) fn load_demo_campus_card_balance() -> CampusCardBalanceResponse {
    CampusCardBalanceResponse {
        balance_minor: Some(12345),
        fetched_at: Some("2026-10-20T08:00:00+08:00".into()),
        failure: None,
        failure_detail: None,
    }
}

fn outcome<T>(result: Result<T, AppError>) -> (Option<T>, Option<FailureCode>) {
    match result {
        Ok(value) => (Some(value), None),
        Err(error) => (None, Some(error.code.into())),
    }
}

fn outcome_data<T>(
    result: Result<ginkgo_core::application::DataOutcome<T>, AppError>,
) -> (Option<T>, Option<FailureCode>) {
    match result {
        Ok(v) => (Some(v.data), v.failure.map(|e| e.code.into())),
        Err(e) => (None, Some(e.code.into())),
    }
}

fn order_dto(order: ginkgo_core::features::cgyy::Order) -> CgyyOrderDto {
    CgyyOrderDto {
        order_status: order.order_status,
        check_status: order.check_status,
        can_cancel: order.can_cancel,
        id: order.id,
        place: order.place,
        date: order.date,
        time: order.time,
        status: order.status,
    }
}

fn cgyy_load_response(
    data: Option<ginkgo_core::application::CgyyData>,
    failure: Option<FailureCode>,
) -> CgyyLoadResponse {
    let mut response = CgyyLoadResponse {
        venues: None,
        day: None,
        orders: None,
        order: None,
        lock_code: None,
        failure,
    };
    match data {
        Some(ginkgo_core::application::CgyyData::Venues(sites)) => {
            response.venues = Some(
                sites
                    .into_iter()
                    .map(|site| CgyySiteDto {
                        id: site.id,
                        name: site.name,
                        venue: site.venue,
                        campus: site.campus,
                        seats: site.seats,
                        open_start: site.open_start,
                        open_end: site.open_end,
                    })
                    .collect(),
            );
        }
        Some(ginkgo_core::application::CgyyData::Day(day)) => {
            response.day = Some(CgyyDayDto {
                site_id: day.site_id,
                date: day.date,
                dates: day.dates,
                spaces: day
                    .spaces
                    .into_iter()
                    .map(|space| CgyySpaceDto {
                        name: space.name,
                        slots: space
                            .slots
                            .into_iter()
                            .map(|slot| CgyySlotDto {
                                time: slot.time,
                                status: slot.status,
                            })
                            .collect(),
                    })
                    .collect(),
            });
        }
        Some(ginkgo_core::application::CgyyData::Orders(orders)) => {
            response.orders = Some(orders.into_iter().map(order_dto).collect());
        }
        Some(ginkgo_core::application::CgyyData::Order(order)) => {
            response.order = Some(order_dto(order));
        }
        Some(ginkgo_core::application::CgyyData::LockCode(code)) => {
            response.lock_code = Some(CgyyLockCodeDto {
                qr_code: code.qr_code,
                due_date: code.due_date,
                trade_no: code.trade_no,
                venue_name: code.venue_name,
                site_name: code.site_name,
                space_name: code.space_name,
                order_name: code.order_name,
                reservation_date: code.reservation_date,
                reservation_date_detail: code.reservation_date_detail,
                reservation_start_date: code.reservation_start_date,
                reservation_end_date: code.reservation_end_date,
            });
        }
        None => {}
    }
    response
}

fn cgyy_action_response(
    result: Result<ginkgo_core::features::cgyy_booking::CgyyActionResult, AppError>,
) -> CgyyActionResultResponse {
    let (data, failure) = outcome(result);
    CgyyActionResultResponse {
        data: data.map(|result| {
            let options = result.options.map(|options| CgyyBookingOptionsDto {
                choices: options
                    .choices
                    .into_iter()
                    .map(|choice| CgyyBookingChoiceDto {
                        space_id: choice.space_id,
                        space_name: choice.space_name,
                        time_id: choice.time_id,
                        time: choice.time,
                    })
                    .collect(),
                purposes: options
                    .purposes
                    .into_iter()
                    .map(|purpose| CgyyPurposeDto {
                        id: purpose.id,
                        name: purpose.name,
                    })
                    .collect(),
                uses_fallback_purposes: options.uses_fallback_purposes,
            });
            let challenge = result.challenge.map(|challenge| CgyyChallengeDto {
                id: challenge.id,
                background: challenge.background,
                jigsaw: challenge.jigsaw,
            });
            let review = result.review.map(|review| CgyyReviewDto {
                id: review.id,
                orders: review.orders.into_iter().map(order_dto).collect(),
            });
            CgyyActionResultDto {
                state: result.state,
                message: result.message,
                options,
                challenge,
                review,
            }
        }),
        failure,
    }
}

pub(super) async fn load_cgyy(
    kind: String,
    site_id: i64,
    date: String,
    force_refresh: bool,
) -> CgyyLoadResponse {
    use ginkgo_core::application::CgyyQuery;
    let query = match kind.as_str() {
        "venues" => CgyyQuery::Venues,
        "day" => CgyyQuery::Day { site_id, date },
        "orders" => CgyyQuery::Orders,
        "order" => CgyyQuery::Order { order_id: site_id },
        "lockCode" => CgyyQuery::LockCode,
        _ => {
            return CgyyLoadResponse {
                venues: None,
                day: None,
                orders: None,
                order: None,
                lock_code: None,
                failure: Some(FailureCode::InvalidRequest),
            }
        }
    };
    let result = match service() {
        Ok(service) => {
            with_module_read(ModuleAccess::Cgyy, || {
                service.load_cgyy(query, force_refresh)
            })
            .await
        }
        Err(error) => Err(error),
    };
    let (data, failure) = outcome_data(result);
    cgyy_load_response(data, failure)
}

fn map_cgyy_submit_outcome(
    outcome: SubmitOutcome<Result<ginkgo_core::features::cgyy_booking::CgyyActionResult, AppError>>,
) -> Result<ginkgo_core::features::cgyy_booking::CgyyActionResult, AppError> {
    match outcome {
        SubmitOutcome::Completed(result) => result,
        SubmitOutcome::GateTimeout => Err(AppError::unavailable()),
        SubmitOutcome::InFlightTimeout => Ok(
            ginkgo_core::features::cgyy_booking::CgyyActionResult::message(
                "uncertain",
                "提交超时，结果待核实；请到我的预约回查，勿重复提交",
            ),
        ),
    }
}

pub(super) async fn execute_cgyy(command: String) -> CgyyActionResultResponse {
    let Ok(_write) = CGYY_WRITE.try_lock() else {
        // A second submit while one is in flight is a local backstop: report
        // busy without touching the school write endpoint again.
        return CgyyActionResultResponse {
            data: None,
            failure: Some(FailureCode::ServiceUnavailable),
        };
    };
    let result = match service() {
        // A dropped command may still have been submitted school-side; the
        // pending marker the command wrote survives the drop and the next
        // status read reports the outcome as unverified.
        Ok(service) => map_cgyy_submit_outcome(
            with_module_submit(ModuleAccess::Cgyy, || service.execute_cgyy_json(&command)).await,
        ),
        Err(error) => Err(error),
    };
    cgyy_action_response(result)
}

static CGYY_WRITE: tokio::sync::Mutex<()> = tokio::sync::Mutex::const_new(());

pub(super) fn load_demo_cgyy(kind: String) -> CgyyLoadResponse {
    let (data, failure) = outcome(ginkgo_runtime::demo::demo_campus::load_demo_cgyy(kind));
    cgyy_load_response(data, failure)
}

/// Public OPAC search. Read-only, anonymous and bounded by the service.
pub(super) async fn load_library_books(
    query: String,
    page: i64,
    sort: String,
    descending: bool,
) -> BookPageResponse {
    let result = match service() {
        Ok(service) => {
            with_session_read(|| service.search_library_books(query, page, sort, descending)).await
        }
        Err(error) => Err(error),
    };
    library_books_response(result)
}

fn library_books_response(
    result: Result<ginkgo_core::features::library_books::BookPage, AppError>,
) -> BookPageResponse {
    match result {
        Ok(page) => BookPageResponse {
            data: Some(BookPageDto {
                page: page.page,
                page_size: page.page_size,
                total: page.total,
                actual_total: page.actual_total,
                has_more: page.has_more,
                items: page
                    .items
                    .into_iter()
                    .map(|hit| BookHitDto {
                        bib_id: hit.bib_id,
                        title: hit.title,
                        author: hit.author,
                        publisher: hit.publisher,
                        year: hit.year,
                        callno: hit.callno,
                        isbn: hit.isbn,
                        items_available: hit.items_available,
                        item_count: hit.item_count,
                    })
                    .collect(),
            }),
            failure: None,
        },
        Err(error) => BookPageResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

/// Published shuttle timetable. Public page, no identity, no ticketing.
pub(super) async fn load_shuttle_timetable() -> ShuttleTimetableResponse {
    let result = match service() {
        Ok(service) => with_session_read(|| service.load_shuttle_timetable()).await,
        Err(error) => Err(error),
    };
    shuttle_timetable_response(result)
}

fn shuttle_timetable_response(
    result: Result<ginkgo_core::features::shuttle::ShuttleTimetable, AppError>,
) -> ShuttleTimetableResponse {
    match result {
        Ok(timetable) => ShuttleTimetableResponse {
            data: Some(ShuttleTimetableDto {
                source: timetable.source,
                live_source: timetable.live_source,
                tables: timetable
                    .tables
                    .into_iter()
                    .map(|table| ShuttleTableDto {
                        left: table.left,
                        right: table.right,
                        sections: table
                            .sections
                            .into_iter()
                            .map(|section| ShuttleSectionDto {
                                label: section.label,
                                left: section.left.into_iter().map(shuttle_run_dto).collect(),
                                right: section.right.into_iter().map(shuttle_run_dto).collect(),
                            })
                            .collect(),
                    })
                    .collect(),
            }),
            failure: None,
        },
        Err(error) => ShuttleTimetableResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

fn shuttle_run_dto(run: ginkgo_core::features::shuttle::ShuttleRun) -> ShuttleRunDto {
    ShuttleRunDto {
        index: run.index,
        time: run.time,
        capacity: run.capacity,
    }
}

/// Public holdings for one bib id. The nested JSON string is decoded in Rust.
pub(super) async fn load_library_holdings(bib_id: String) -> BookHoldingsResponse {
    let result = match service() {
        Ok(service) => with_session_read(|| service.load_book_holdings(bib_id)).await,
        Err(error) => Err(error),
    };
    book_holdings_response(result)
}

fn book_holdings_response(
    result: Result<Vec<ginkgo_core::features::library_books::BookHolding>, AppError>,
) -> BookHoldingsResponse {
    match result {
        Ok(rows) => BookHoldingsResponse {
            data: Some(
                rows.into_iter()
                    .map(|row| BookHoldingDto {
                        call_no: row.call_no,
                        bar_code: row.bar_code,
                        library: row.library,
                        location: row.location,
                        status: row.status,
                    })
                    .collect(),
            ),
            failure: None,
        },
        Err(error) => BookHoldingsResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

pub(super) async fn export_learning_snapshots(expected: String) -> LearningSnapshotResponse {
    let result = with_session_read(|| async {
        let s = service()?;
        if expected.is_empty() || s.status().account.as_deref() != Some(expected.as_str()) {
            return Err(AppError::session_expired());
        }
        s.export_learning_snapshots()
    })
    .await;
    match result {
        Ok(bytes) => LearningSnapshotResponse {
            bytes: Some(bytes),
            failure: None,
        },
        Err(e) => LearningSnapshotResponse {
            bytes: None,
            failure: Some(e.code.into()),
        },
    }
}
pub(super) async fn import_learning_snapshots(
    expected: String,
    bytes: Vec<u8>,
) -> SnapshotImportResponse {
    // Import must not race a network command or session/cache invalidation.
    let result = with_session_write(|| async {
        let s = service()?;
        if expected.is_empty() || s.status().account.as_deref() != Some(expected.as_str()) {
            return Err(AppError::session_expired());
        }
        s.import_learning_snapshots(&bytes)
    })
    .await;
    match result {
        Ok(imported) => SnapshotImportResponse {
            imported: Some(imported),
            failure: None,
        },
        Err(error) => SnapshotImportResponse {
            imported: None,
            failure: Some(error.code.into()),
        },
    }
}

pub(super) async fn load_library_loans(expected: String, page: u32) -> LibraryLoansResponse {
    let result = with_session_read(|| async {
        let s = service()?;
        if expected.is_empty() || s.status().account.as_deref() != Some(expected.as_str()) {
            return Err(AppError::session_expired());
        }
        s.load_library_loans(page).await
    })
    .await;
    library_loans_response(result)
}

fn library_loans_response(
    result: Result<ginkgo_core::features::library_loans::LibraryLoanPage, AppError>,
) -> LibraryLoansResponse {
    match result {
        Ok(page) => LibraryLoansResponse {
            data: Some(LibraryLoanPageDto {
                page: page.page,
                total: page.total,
                has_more: page.has_more,
                items: page
                    .items
                    .into_iter()
                    .map(|loan| LibraryLoanDto {
                        id: loan.id,
                        title: loan.title,
                        author: loan.author,
                        call_number: loan.call_number,
                        borrowed_at: loan.borrowed_at,
                        due_at: loan.due_at,
                    })
                    .collect(),
            }),
            failure: None,
        },
        Err(error) => LibraryLoansResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

pub(super) async fn check_android_update(current: String) -> UpdateResponse {
    update_response(ginkgo_runtime::check_update(&current).await)
}

fn update_response(
    result: Result<ginkgo_core::features::updates::UpdateSummary, AppError>,
) -> UpdateResponse {
    match result {
        Ok(summary) => UpdateResponse {
            data: Some(UpdateSummaryDto {
                current: summary.current,
                latest: summary.latest,
                available: summary.available,
                page_url: summary.page_url,
                notes: summary.notes,
                apk_available: summary.apk_available,
                download: summary.download.map(|asset| AndroidDownloadDto {
                    version: asset.version,
                    name: asset.name,
                    url: asset.url,
                    api_url: asset.api_url,
                    size: asset.size as i64,
                    sha256: asset.sha256,
                }),
            }),
            failure: None,
        },
        Err(error) => UpdateResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

#[cfg(test)]
mod tests;

#[cfg(test)]
mod cgyy_submit_tests {
    use super::*;
    use std::sync::{
        atomic::{AtomicBool, Ordering},
        Arc,
    };

    #[test]
    fn cgyy_submit_timeout_distinguishes_gate_unavailable_from_in_flight_uncertain() {
        let gate = cgyy_action_response(map_cgyy_submit_outcome(SubmitOutcome::GateTimeout));
        assert!(gate.data.is_none());
        assert!(matches!(
            gate.failure,
            Some(FailureCode::ServiceUnavailable)
        ));

        let in_flight =
            cgyy_action_response(map_cgyy_submit_outcome(SubmitOutcome::InFlightTimeout));
        assert!(in_flight.failure.is_none());
        let data = in_flight
            .data
            .expect("in-flight timeout returns uncertain payload");
        assert_eq!(data.state, "uncertain");
        assert!(!data.message.is_empty());
    }

    #[tokio::test(start_paused = true)]
    async fn cgyy_in_flight_timeout_drops_future_before_releasing_locks() {
        let _serial = TEST_GATE.lock().await;
        let dropped_while_locked = Arc::new(AtomicBool::new(false));
        let flag = Arc::clone(&dropped_while_locked);

        struct LockCheckDrop(Arc<AtomicBool>);
        impl Drop for LockCheckDrop {
            fn drop(&mut self) {
                // Both SESSION_ACCESS (read) and CGYY_ACCESS (write) must still
                // be held when the timed-out CGYY future is cancelled/dropped.
                let session_held = SESSION_ACCESS.try_write().is_err();
                let cgyy_held = CGYY_ACCESS.try_read().is_err();
                self.0.store(session_held && cgyy_held, Ordering::SeqCst);
            }
        }

        let outcome = with_module_submit(ModuleAccess::Cgyy, || async move {
            let _guard = LockCheckDrop(flag);
            std::future::pending::<
                Result<ginkgo_core::features::cgyy_booking::CgyyActionResult, AppError>,
            >()
            .await
        })
        .await;
        let response = cgyy_action_response(map_cgyy_submit_outcome(outcome));
        assert!(response.failure.is_none());
        assert_eq!(response.data.expect("uncertain").state, "uncertain");
        assert!(
            dropped_while_locked.load(Ordering::SeqCst),
            "in-flight CGYY future must be dropped while module/session locks are held"
        );
        assert!(SESSION_ACCESS.try_write().is_ok());
        assert!(CGYY_ACCESS.try_write().is_ok());
    }
}
