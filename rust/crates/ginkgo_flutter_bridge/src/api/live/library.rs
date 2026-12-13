//! Feature implementation behind the stable live API.
use super::*;

pub struct LibraryHistoryResponse {
    pub bookings: Vec<crate::api::mirror::LibraryBooking>,
    pub page: i32,
    pub page_size: i32,
    pub total: Option<i32>,
    pub has_next: bool,
    pub fetched_at: Option<String>,
    pub from_cache: bool,
    pub stale: bool,
    pub failure: Option<FailureCode>,
    pub failure_detail: Option<String>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum LibraryQrKind {
    LibrarySeat,
    BookIsbn,
    Unsupported,
}

pub struct LibraryQrResolutionResponse {
    pub kind: LibraryQrKind,
    pub isbn: Option<String>,
    pub area_id: Option<String>,
    pub area_name: Option<String>,
    pub seat_id: Option<String>,
    pub seat: Option<crate::api::mirror::LibrarySeat>,
    pub slots: Vec<crate::api::mirror::LibrarySlot>,
    pub default_slot_id: Option<String>,
    pub matched_booking: Option<crate::api::mirror::LibraryBooking>,
    pub active_bookings: Vec<crate::api::mirror::LibraryBooking>,
    pub message: String,
    pub failure: Option<FailureCode>,
    pub failure_detail: Option<String>,
}

/// Public counts only. No school identity or library token is serialized.
pub struct CountPairDto {
    pub available: i32,
    pub total: i32,
}

pub struct ReadingRoomDto {
    pub name: String,
    pub people: i32,
}

pub struct LibraryCampusStatsDto {
    pub id: String,
    pub name: String,
    pub people: i32,
    pub reading_rooms: Vec<ReadingRoomDto>,
    /// Absent means the school did not publish that resource, not zero.
    pub seats: Option<CountPairDto>,
    pub study_rooms: Option<CountPairDto>,
    pub lockers: Option<CountPairDto>,
}

pub struct LibraryStatsDto {
    pub campuses: Vec<LibraryCampusStatsDto>,
    pub fetched_at: Option<String>,
    pub from_cache: bool,
}

pub struct LibraryStatsResponse {
    pub data: Option<LibraryStatsDto>,
    pub failure: Option<FailureCode>,
}

pub async fn load_library_venues(force_refresh: bool) -> LibraryVenuesResponse {
    match with_module_read_service(ModuleAccess::Library, |service| {
        service.load_library_venues(force_refresh)
    })
    .await
    {
        Ok(outcome) => {
            let (failure, failure_detail) = outcome
                .failure
                .as_ref()
                .map(failure)
                .unwrap_or((None, None));
            LibraryVenuesResponse {
                venues: outcome.data.into_iter().map(library_venue).collect(),
                fetched_at: Some(outcome.fetched_at),
                from_cache: outcome.from_cache,
                stale: outcome.stale,
                failure,
                failure_detail,
            }
        }
        Err(error) => LibraryVenuesResponse {
            venues: vec![],
            fetched_at: None,
            from_cache: false,
            stale: false,
            failure: Some(error.code.clone().into()),
            failure_detail: error.detail,
        },
    }
}

pub async fn load_library_areas(library_id: String) -> LibraryAreasResponse {
    match with_module_read_service(ModuleAccess::Library, |service| async move {
        service.load_library_areas(&library_id).await
    })
    .await
    {
        Ok(areas) => LibraryAreasResponse {
            areas: areas.into_iter().map(library_area).collect(),
            failure: None,
            failure_detail: None,
        },
        Err(error) => LibraryAreasResponse {
            areas: vec![],
            failure: Some(error.code.clone().into()),
            failure_detail: error.detail,
        },
    }
}

pub async fn load_library_slots(area_id: String) -> LibrarySlotsResponse {
    match with_module_read_service(ModuleAccess::Library, |service| async move {
        service.load_library_slots(&area_id).await
    })
    .await
    {
        Ok(slots) => LibrarySlotsResponse {
            slots: slots.into_iter().map(library_slot).collect(),
            failure: None,
            failure_detail: None,
        },
        Err(error) => LibrarySlotsResponse {
            slots: vec![],
            failure: Some(error.code.clone().into()),
            failure_detail: error.detail,
        },
    }
}

pub async fn load_library_seats(
    area_id: String,
    slot_id: String,
    day: String,
    start: String,
    end: String,
) -> LibrarySeatsResponse {
    match with_module_read_service(ModuleAccess::Library, |service| async move {
        service
            .load_library_seats(&area_id, &slot_id, &day, &start, &end)
            .await
    })
    .await
    {
        Ok(seats) => LibrarySeatsResponse {
            seats: seats.into_iter().map(library_seat).collect(),
            failure: None,
            failure_detail: None,
        },
        Err(error) => LibrarySeatsResponse {
            seats: vec![],
            failure: Some(error.code.clone().into()),
            failure_detail: error.detail,
        },
    }
}

pub async fn load_library_bookings(force_refresh: bool) -> LibraryBookingsResponse {
    match with_module_read_service(ModuleAccess::Library, |service| {
        service.load_library_bookings(force_refresh)
    })
    .await
    {
        Ok(outcome) => {
            let (failure, failure_detail) = outcome
                .failure
                .as_ref()
                .map(failure)
                .unwrap_or((None, None));
            LibraryBookingsResponse {
                bookings: outcome.data.into_iter().map(library_booking).collect(),
                fetched_at: Some(outcome.fetched_at),
                from_cache: outcome.from_cache,
                stale: outcome.stale,
                failure,
                failure_detail,
            }
        }
        Err(error) => LibraryBookingsResponse {
            bookings: vec![],
            fetched_at: None,
            from_cache: false,
            stale: false,
            failure: Some(error.code.clone().into()),
            failure_detail: error.detail,
        },
    }
}

pub async fn load_library_history(page: i32, force_refresh: bool) -> LibraryHistoryResponse {
    let result = with_module_read_service(ModuleAccess::Library, |service| {
        service.load_library_history(page, force_refresh)
    })
    .await;
    match result {
        Ok(outcome) => {
            let (failure, failure_detail) = outcome
                .failure
                .as_ref()
                .map(failure)
                .unwrap_or((None, None));
            LibraryHistoryResponse {
                bookings: outcome
                    .data
                    .bookings
                    .into_iter()
                    .map(library_booking)
                    .collect(),
                page: outcome.data.page,
                page_size: outcome.data.page_size,
                total: outcome.data.total.and_then(|n| i32::try_from(n).ok()),
                has_next: outcome.data.has_next,
                fetched_at: Some(outcome.fetched_at),
                from_cache: outcome.from_cache,
                stale: outcome.stale,
                failure,
                failure_detail,
            }
        }
        Err(error) => LibraryHistoryResponse {
            bookings: vec![],
            page,
            page_size: 40,
            total: None,
            has_next: false,
            fetched_at: None,
            from_cache: false,
            stale: false,
            failure: Some(error.code.clone().into()),
            failure_detail: error.detail,
        },
    }
}

/// Synthetic page runs the same domain parser as live history.
pub fn load_demo_library_history(page: i32) -> LibraryHistoryResponse {
    let result = ginkgo_runtime::demo::demo_campus::library_history(page);
    match result {
        Ok(data) => LibraryHistoryResponse {
            bookings: data.bookings.into_iter().map(library_booking).collect(),
            page: data.page,
            page_size: data.page_size,
            total: data.total.and_then(|n| i32::try_from(n).ok()),
            has_next: data.has_next,
            fetched_at: None,
            from_cache: false,
            stale: false,
            failure: None,
            failure_detail: None,
        },
        Err(error) => LibraryHistoryResponse {
            bookings: vec![],
            page,
            page_size: 40,
            total: None,
            has_next: false,
            fetched_at: None,
            from_cache: false,
            stale: false,
            failure: Some(error.code.into()),
            failure_detail: None,
        },
    }
}

pub fn resolve_demo_library_qr(raw: String) -> LibraryQrResolutionResponse {
    match ginkgo_runtime::demo::demo_library::resolve_qr(&raw) {
        Ok(res) => library_qr_response(res),
        Err(error) => {
            let (code, detail) = failure(&error);
            library_qr_failure(code, detail)
        }
    }
}

pub async fn resolve_library_qr(raw: String) -> LibraryQrResolutionResponse {
    if let Some(isbn) = ginkgo_core::features::library::parse_isbn13(&raw) {
        return library_qr_response(ginkgo_core::features::library::LibraryQrResolution::isbn(
            isbn,
        ));
    }
    let result = with_module_read_service(ModuleAccess::Library, |service| async move {
        service.resolve_library_qr(&raw).await
    })
    .await;
    match result {
        Ok(res) => library_qr_response(res),
        Err(error) => {
            let (code, detail) = failure(&error);
            library_qr_failure(code, detail)
        }
    }
}

fn library_qr_response(
    value: ginkgo_core::features::library::LibraryQrResolution,
) -> LibraryQrResolutionResponse {
    use ginkgo_core::features::library::LibraryQrKind as DomainKind;
    LibraryQrResolutionResponse {
        kind: match value.kind {
            DomainKind::LibrarySeat => LibraryQrKind::LibrarySeat,
            DomainKind::BookIsbn => LibraryQrKind::BookIsbn,
            DomainKind::Unsupported => LibraryQrKind::Unsupported,
        },
        isbn: value.isbn,
        area_id: value.area_id,
        area_name: value.area_name,
        seat_id: value.seat_id,
        seat: value.seat.map(library_seat),
        slots: value.slots.into_iter().map(library_slot).collect(),
        default_slot_id: value.default_slot_id,
        matched_booking: value.matched_booking.map(library_booking),
        active_bookings: value
            .active_bookings
            .into_iter()
            .map(library_booking)
            .collect(),
        message: value.message,
        failure: None,
        failure_detail: None,
    }
}

fn library_qr_failure(
    failure: Option<FailureCode>,
    failure_detail: Option<String>,
) -> LibraryQrResolutionResponse {
    LibraryQrResolutionResponse {
        kind: LibraryQrKind::Unsupported,
        isbn: None,
        area_id: None,
        area_name: None,
        seat_id: None,
        seat: None,
        slots: vec![],
        default_slot_id: None,
        matched_booking: None,
        active_bookings: vec![],
        message: String::new(),
        failure,
        failure_detail,
    }
}

pub async fn load_library_stats(force_refresh: bool) -> LibraryStatsResponse {
    let result = with_public_read(|public| public.load_library_stats(force_refresh)).await;
    match result {
        Ok(outcome) => LibraryStatsResponse {
            data: Some(LibraryStatsDto {
                campuses: outcome.data.into_iter().map(campus_stats_dto).collect(),
                fetched_at: Some(outcome.fetched_at),
                from_cache: outcome.from_cache,
            }),
            failure: outcome.failure.map(|e| e.code.into()),
        },
        Err(error) => LibraryStatsResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

fn count_pair_dto(pair: ginkgo_core::features::library_stats::CountPair) -> CountPairDto {
    CountPairDto {
        available: pair.available,
        total: pair.total,
    }
}

fn campus_stats_dto(
    stats: ginkgo_core::features::library_stats::CampusStats,
) -> LibraryCampusStatsDto {
    LibraryCampusStatsDto {
        id: stats.id,
        name: stats.name,
        people: stats.people,
        reading_rooms: stats
            .reading_rooms
            .into_iter()
            .map(|room| ReadingRoomDto {
                name: room.name,
                people: room.people,
            })
            .collect(),
        // An absent resource stays absent; it is never reported as zero.
        seats: stats.seats.map(count_pair_dto),
        study_rooms: stats.study_rooms.map(count_pair_dto),
        lockers: stats.lockers.map(count_pair_dto),
    }
}

pub fn load_demo_library_stats() -> LibraryStatsResponse {
    match ginkgo_runtime::demo::demo_campus::library_stats() {
        Ok(campuses) => LibraryStatsResponse {
            data: Some(LibraryStatsDto {
                campuses: campuses.into_iter().map(campus_stats_dto).collect(),
                fetched_at: None,
                from_cache: false,
            }),
            failure: None,
        },
        Err(error) => LibraryStatsResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

pub async fn reserve_library_seat(
    area_id: String,
    seat_id: String,
    slot: crate::api::mirror::LibrarySlot,
) -> MutationResponse {
    let Ok(_write) = LIBRARY_WRITE.try_lock() else {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "预约正在处理，请勿重复提交".into(),
        };
    };
    match service() {
        Ok(service) => {
            let booking = service.reserve_library_seat(
                &area_id,
                &seat_id,
                ginkgo_core::features::library::LibrarySlot {
                    id: slot.id,
                    day: slot.day,
                    start: slot.start,
                    end: slot.end,
                },
            );
            match with_module_submit(ModuleAccess::Library, || booking).await {
                SubmitOutcome::Completed(outcome) => mutation_response(outcome),
                SubmitOutcome::GateTimeout => MutationResponse {
                    state: "notSubmitted".into(),
                    message: "当前会话忙，未发送预约请求，请稍后重试".into(),
                },
                SubmitOutcome::InFlightTimeout => MutationResponse {
                    state: "uncertain".into(),
                    message: "提交超时，结果待核实；请刷新确认，勿重复提交".into(),
                },
            }
        }
        Err(_) => MutationResponse {
            state: "notSubmitted".into(),
            message: "本地服务不可用，未提交预约".into(),
        },
    }
}

pub async fn perform_library_action(booking_id: String, action: String) -> MutationResponse {
    let Ok(_write) = LIBRARY_WRITE.try_lock() else {
        return MutationResponse {
            state: "notSubmitted".into(),
            message: "预约正在处理，请勿重复提交".into(),
        };
    };
    match service() {
        Ok(service) => {
            match with_module_submit(ModuleAccess::Library, || {
                service.perform_library_action(&booking_id, &action)
            })
            .await
            {
                SubmitOutcome::Completed(outcome) => mutation_response(outcome),
                SubmitOutcome::GateTimeout => MutationResponse {
                    state: "notSubmitted".into(),
                    message: "当前会话忙，未发送操作请求，请稍后重试".into(),
                },
                SubmitOutcome::InFlightTimeout => MutationResponse {
                    state: "uncertain".into(),
                    message: "提交超时，结果待核实；请刷新确认，勿重复提交".into(),
                },
            }
        }
        Err(_) => MutationResponse {
            state: "notSubmitted".into(),
            message: "本地服务不可用，未提交操作".into(),
        },
    }
}

static LIBRARY_WRITE: tokio::sync::Mutex<()> = tokio::sync::Mutex::const_new(());

#[cfg(test)]
mod library_stats_tests {
    use super::*;

    #[test]
    fn campus_stats_keep_absent_resources_absent_and_nested_rooms_typed() {
        use ginkgo_core::features::library_stats::{CampusStats, CountPair, ReadingRoom};
        let dto = campus_stats_dto(CampusStats {
            id: "a1".into(),
            name: "学院路馆".into(),
            people: 812,
            reading_rooms: vec![ReadingRoom {
                name: "一层阅览室".into(),
                people: 120,
            }],
            seats: Some(CountPair {
                available: 40,
                total: 200,
            }),
            study_rooms: None,
            lockers: None,
        });
        assert_eq!((&*dto.id, &*dto.name, dto.people), ("a1", "学院路馆", 812));
        assert_eq!(dto.reading_rooms[0].name, "一层阅览室");
        assert_eq!(dto.seats.as_ref().map(|s| s.available), Some(40));
        // A resource the school did not publish stays absent, not zero.
        assert!(dto.study_rooms.is_none());
        assert!(dto.lockers.is_none());
    }

    #[test]
    fn demo_library_history_reflects_returned_pagination_fields() {
        let page1 = load_demo_library_history(1);
        let expected = ginkgo_runtime::demo::demo_campus::library_history(1).expect("demo history");
        assert!(page1.failure.is_none());
        assert_eq!(page1.page, expected.page);
        assert_eq!(page1.page_size, expected.page_size);
        assert_eq!(
            page1.total,
            expected.total.and_then(|n| i32::try_from(n).ok())
        );
        assert_eq!(page1.has_next, expected.has_next);
    }
}
