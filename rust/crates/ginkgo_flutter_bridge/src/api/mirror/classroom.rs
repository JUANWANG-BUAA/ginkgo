//! Synthetic use cases projected through the same public DTOs.
use super::*;
use crate::api::dto_mappers;

pub(super) fn load_demo_classrooms(query: ClassroomQuery) -> ClassroomResponse {
    let sort = dto_mappers::classroom_sort(query.sort);
    match application::demo_classrooms(
        query.search,
        query.section,
        query.minimum_free_sections,
        query.minimum_consecutive_sections,
        query.building,
        sort,
    ) {
        Ok(result) => dto_mappers::classroom_response_from_filter(result, None, false, None),
        Err(error) => dto_mappers::classroom_failure(&error),
    }
}

pub(super) fn load_query_dates(instant: String) -> QueryDates {
    match application::demo_repository::query_dates(&instant) {
        Ok((today, tomorrow)) => QueryDates {
            today,
            tomorrow,
            failure: None,
        },
        Err(error) => QueryDates {
            today: String::new(),
            tomorrow: String::new(),
            failure: Some(error.code.into()),
        },
    }
}

pub(super) fn query_demo_classrooms(scope: DemoScope, query: ClassroomQuery) -> ClassroomResponse {
    use std::sync::{Mutex, OnceLock};
    static REPOSITORY: OnceLock<Mutex<application::demo_repository::DemoRepository>> =
        OnceLock::new();
    let result = REPOSITORY
        .get_or_init(Default::default)
        .lock()
        .map_err(|_| ginkgo_core::AppError::changed())
        .and_then(|mut repository| {
            repository.query(
                scope.campus,
                &scope.date,
                scope.force_refresh,
                classroom_domain::FilterRequest {
                    source_rooms: Default::default(),
                    search: query.search,
                    section: query.section,
                    minimum_free_sections: query.minimum_free_sections,
                    minimum_consecutive_sections: query.minimum_consecutive_sections,
                    building: query.building,
                    sort: dto_mappers::classroom_sort(query.sort),
                },
            )
        });
    match result {
        Ok(result) => dto_mappers::classroom_response_from_filter(
            result.result,
            Some(result.fetched_at),
            result.from_cache,
            None,
        ),
        Err(error) => dto_mappers::classroom_failure(&error),
    }
}
