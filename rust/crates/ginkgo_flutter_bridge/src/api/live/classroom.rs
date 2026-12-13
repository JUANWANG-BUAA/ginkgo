//! Feature implementation behind the stable live API.
use super::*;

pub(super) async fn load_classrooms(scope: LiveScope, query: ClassroomQuery) -> ClassroomResponse {
    let input = ClassroomQueryInput {
        campus: scope.campus,
        date: scope.date,
        force_refresh: scope.force_refresh,
        search: query.search,
        section: query.section,
        minimum_free_sections: query.minimum_free_sections,
        minimum_consecutive_sections: query.minimum_consecutive_sections,
        building: query.building,
        sort: classroom_sort(query.sort),
    };
    match with_session_read_service(|service| async move { service.load_classrooms(&input).await })
        .await
    {
        Ok(outcome) => classroom_response(outcome),
        Err(error) => crate::api::dto_mappers::classroom_failure(&error),
    }
}
