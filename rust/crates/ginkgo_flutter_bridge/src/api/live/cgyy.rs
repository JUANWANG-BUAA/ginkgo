//! CGYY seminar room queries and user-confirmed reservation actions.
use super::*;

pub struct CgyySiteDto {
    pub id: i64,
    pub name: String,
    pub venue: String,
    pub campus: String,
    pub seats: Option<i64>,
    pub open_start: String,
    pub open_end: String,
}

pub struct CgyySlotDto {
    pub time: String,
    pub status: String,
}

pub struct CgyySpaceDto {
    pub name: String,
    pub slots: Vec<CgyySlotDto>,
}

pub struct CgyyDayDto {
    pub site_id: i64,
    pub date: String,
    pub dates: Vec<String>,
    pub spaces: Vec<CgyySpaceDto>,
}

pub struct CgyyOrderDto {
    pub order_status: Option<i64>,
    pub check_status: Option<i64>,
    pub can_cancel: bool,
    pub id: i64,
    pub place: String,
    pub date: String,
    pub time: String,
    pub status: String,
}

pub struct CgyyLockCodeDto {
    pub qr_code: Option<String>,
    pub due_date: Option<String>,
    pub trade_no: Option<String>,
    pub venue_name: Option<String>,
    pub site_name: Option<String>,
    pub space_name: Option<String>,
    pub order_name: Option<String>,
    pub reservation_date: Option<String>,
    pub reservation_date_detail: Option<String>,
    pub reservation_start_date: Option<String>,
    pub reservation_end_date: Option<String>,
}

/// Exactly one shape field is `Some`; the rest stay `None` so Dart can switch
/// on the shape without re-parsing a payload string.
pub struct CgyyLoadResponse {
    pub venues: Option<Vec<CgyySiteDto>>,
    pub day: Option<CgyyDayDto>,
    pub orders: Option<Vec<CgyyOrderDto>>,
    pub order: Option<CgyyOrderDto>,
    pub lock_code: Option<CgyyLockCodeDto>,
    pub failure: Option<FailureCode>,
}

pub struct CgyyBookingChoiceDto {
    pub space_id: i64,
    pub space_name: String,
    pub time_id: i64,
    pub time: String,
}

pub struct CgyyPurposeDto {
    pub id: i64,
    pub name: String,
}

pub struct CgyyBookingOptionsDto {
    pub choices: Vec<CgyyBookingChoiceDto>,
    pub purposes: Vec<CgyyPurposeDto>,
    pub uses_fallback_purposes: bool,
}

pub struct CgyyChallengeDto {
    pub id: String,
    pub background: String,
    pub jigsaw: String,
}

pub struct CgyyReviewDto {
    pub id: String,
    pub orders: Vec<CgyyOrderDto>,
}

pub struct CgyyActionResultDto {
    pub state: String,
    pub message: String,
    pub options: Option<CgyyBookingOptionsDto>,
    pub challenge: Option<CgyyChallengeDto>,
    pub review: Option<CgyyReviewDto>,
}

pub struct CgyyActionResultResponse {
    pub data: Option<CgyyActionResultDto>,
    pub failure: Option<FailureCode>,
}

static CGYY_WRITE: tokio::sync::Mutex<()> = tokio::sync::Mutex::const_new(());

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
    let (data, failure) = split_result(result);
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

pub async fn load_cgyy(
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
            };
        }
    };
    let result = with_module_read_service(ModuleAccess::Cgyy, |service| {
        service.load_cgyy(query, force_refresh)
    })
    .await;
    let (data, failure) = split_outcome(result);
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

struct TokioCgyyPendingStore;

impl ginkgo_core::application::CgyyPendingStore for TokioCgyyPendingStore {
    async fn inspect(
        &self,
        root: &std::path::Path,
        account: &str,
    ) -> Result<ginkgo_core::application::CgyyPendingState, AppError> {
        let root = root.to_path_buf();
        let account = account.to_owned();
        tokio::task::spawn_blocking(move || {
            ginkgo_core::application::PendingStore::new(&root, &account)?.inspect()
        })
        .await
        .unwrap_or_else(|_| Err(AppError::unavailable()))
    }

    async fn create(&self, root: &std::path::Path, account: &str) -> Result<bool, AppError> {
        let root = root.to_path_buf();
        let account = account.to_owned();
        tokio::task::spawn_blocking(move || {
            ginkgo_core::application::PendingStore::new(&root, &account)?.create()
        })
        .await
        .unwrap_or_else(|_| Err(AppError::unavailable()))
    }

    async fn clear(&self, root: &std::path::Path, account: &str) -> Result<(), AppError> {
        let root = root.to_path_buf();
        let account = account.to_owned();
        tokio::task::spawn_blocking(move || {
            ginkgo_core::application::PendingStore::new(&root, &account)?.clear()
        })
        .await
        .unwrap_or_else(|_| Err(AppError::unavailable()))
    }
}

/// User-confirmed CGYY commands; payload contains no upstream credentials.
pub async fn execute_cgyy(command: String) -> CgyyActionResultResponse {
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
            with_module_submit(ModuleAccess::Cgyy, || {
                service.execute_cgyy_json_with_store(&command, &TokioCgyyPendingStore)
            })
            .await,
        ),
        Err(error) => Err(error),
    };
    cgyy_action_response(result)
}

pub fn load_demo_cgyy(kind: String) -> CgyyLoadResponse {
    let (data, failure) = split_result(ginkgo_runtime::demo::demo_campus::load_demo_cgyy(kind));
    cgyy_load_response(data, failure)
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::{
        future::Future,
        pin::pin,
        sync::{
            atomic::{AtomicBool, Ordering},
            Arc,
        },
        task::{Context, Poll, Waker},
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

    #[test]
    fn a_second_cgyy_submit_is_rejected_locally_without_queueing() {
        let _first = CGYY_WRITE.try_lock().expect("first submit holds the gate");
        let mut second = pin!(execute_cgyy("{}".into()));
        let mut context = Context::from_waker(Waker::noop());
        let Poll::Ready(response) = second.as_mut().poll(&mut context) else {
            panic!("the busy backstop must not queue a second write");
        };
        assert!(matches!(
            response.failure,
            Some(FailureCode::ServiceUnavailable)
        ));
        assert!(response.data.is_none());
    }

    #[tokio::test]
    async fn tokio_cgyy_pending_store_offloads_create_inspect_and_clear() {
        use ginkgo_core::application::{CgyyPendingState, CgyyPendingStore};
        let root = std::env::temp_dir().join(format!(
            "ginkgo-bridge-cgyy-{}-{}",
            std::process::id(),
            std::time::SystemTime::now()
                .duration_since(std::time::UNIX_EPOCH)
                .expect("clock")
                .as_nanos()
        ));
        std::fs::create_dir_all(&root).expect("create temp root");
        let store = TokioCgyyPendingStore;
        assert_eq!(
            store
                .inspect(&root, "synthetic-bridge")
                .await
                .expect("inspect"),
            CgyyPendingState::Missing
        );
        assert!(store
            .create(&root, "synthetic-bridge")
            .await
            .expect("create"));
        assert!(!store
            .create(&root, "synthetic-bridge")
            .await
            .expect("second create"));
        assert_eq!(
            store
                .inspect(&root, "synthetic-bridge")
                .await
                .expect("inspect"),
            CgyyPendingState::Present
        );
        store.clear(&root, "synthetic-bridge").await.expect("clear");
        assert_eq!(
            store
                .inspect(&root, "synthetic-bridge")
                .await
                .expect("inspect"),
            CgyyPendingState::Missing
        );
        std::fs::remove_dir_all(&root).expect("cleanup temp root");
    }
}
