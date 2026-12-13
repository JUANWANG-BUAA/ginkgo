//! Business mapping and lifecycle gates only.
use super::homework::HomeworkFileDownloadResponse;
use super::*;

/// Learning queries return business DTO JSON, never school response envelopes.
pub struct LearningCourseDto {
    pub id: String,
    pub name: String,
    pub teacher: Option<String>,
    pub term: Option<String>,
    pub source_url: String,
}

pub struct LearningCoursesResponse {
    pub data: Option<Vec<LearningCourseDto>>,
    pub failure: Option<FailureCode>,
}

pub struct CourseAnnouncementDto {
    pub id: String,
    pub title: String,
    pub published_at: Option<String>,
}

pub struct CourseAnnouncementsResponse {
    pub data: Option<Vec<CourseAnnouncementDto>>,
    pub failure: Option<FailureCode>,
}

pub struct LearningAttachmentDto {
    pub id: String,
    pub name: String,
}

pub struct CourseAnnouncementDetailDto {
    pub id: String,
    pub title: String,
    pub content: Option<String>,
    pub attachments: Vec<LearningAttachmentDto>,
}

pub struct CourseAnnouncementDetailResponse {
    pub data: Option<CourseAnnouncementDetailDto>,
    pub failure: Option<FailureCode>,
}

pub struct CourseResourceDto {
    pub id: String,
    pub name: String,
    pub folder: bool,
    pub downloadable: bool,
    pub updated_at: Option<String>,
    pub extension: Option<String>,
}

pub struct CourseResourcePageDto {
    pub items: Vec<CourseResourceDto>,
    pub page: u32,
    pub has_next: bool,
}

pub struct CourseResourcePageResponse {
    pub data: Option<CourseResourcePageDto>,
    pub failure: Option<FailureCode>,
}

pub struct CourseAssessmentDto {
    pub id: String,
    pub title: String,
    pub starts_at: Option<String>,
    pub due_at: Option<String>,
    pub score: Option<String>,
    pub source_url: String,
}

pub struct CourseAssessmentsResponse {
    pub data: Option<Vec<CourseAssessmentDto>>,
    pub failure: Option<FailureCode>,
}

pub enum LearningColumnKindDto {
    Announcement,
    Assessment,
}

pub struct LearningColumnDto {
    pub id: String,
    pub name: String,
    pub kind: LearningColumnKindDto,
}

pub struct LearningColumnsResponse {
    pub data: Option<Vec<LearningColumnDto>>,
    pub failure: Option<FailureCode>,
}

pub enum LearningCapabilityStateDto {
    Unknown,
    Available,
    AuthRequired,
    TemporarilyUnavailable,
    ProtocolChanged,
    AccessDenied,
}

pub struct LearningCapabilitiesDto {
    pub columns: LearningCapabilityStateDto,
    pub announcements: LearningCapabilityStateDto,
    pub resources: LearningCapabilityStateDto,
    pub assessments: LearningCapabilityStateDto,
    pub resource_download: LearningCapabilityStateDto,
    pub announcement_download: LearningCapabilityStateDto,
}

pub struct LearningCapabilitiesResponse {
    pub data: Option<LearningCapabilitiesDto>,
    pub failure: Option<FailureCode>,
}

pub async fn learning_courses(expected_account: String, force: bool) -> LearningCoursesResponse {
    let (data, failure) = split_outcome(
        with_session_read(|| async {
            bound_service(&expected_account)?
                .learning_courses(force)
                .await
        })
        .await,
    );
    LearningCoursesResponse {
        data: data.map(|courses| {
            courses
                .into_iter()
                .map(|course| LearningCourseDto {
                    id: course.id,
                    name: course.name,
                    teacher: course.teacher,
                    term: course.term,
                    source_url: course.source_url,
                })
                .collect()
        }),
        failure,
    }
}

pub async fn course_announcements(
    expected_account: String,
    course: String,
    force: bool,
) -> CourseAnnouncementsResponse {
    let (data, failure) = split_outcome(
        with_session_read(|| async {
            bound_service(&expected_account)?
                .course_announcements(&course, force)
                .await
        })
        .await,
    );
    CourseAnnouncementsResponse {
        data: data.map(|rows| {
            rows.into_iter()
                .map(|row| CourseAnnouncementDto {
                    id: row.id,
                    title: row.title,
                    published_at: row.published_at,
                })
                .collect()
        }),
        failure,
    }
}

pub async fn course_resources(
    expected_account: String,
    course: String,
    folder: Option<String>,
    page: u32,
    force: bool,
) -> CourseResourcePageResponse {
    resources_response(
        with_session_read(|| async {
            bound_service(&expected_account)?
                .course_resources(&course, folder.as_deref(), page, force)
                .await
        })
        .await,
    )
}

fn resources_response(
    result: Result<
        ginkgo_core::application::DataOutcome<ginkgo_core::application::CourseResourcePage>,
        AppError,
    >,
) -> CourseResourcePageResponse {
    let (data, failure) = split_outcome(result);
    CourseResourcePageResponse {
        data: data.map(resource_page_dto),
        failure,
    }
}

pub async fn course_assessments(
    expected_account: String,
    course: String,
    force: bool,
) -> CourseAssessmentsResponse {
    let (data, failure) = split_outcome(
        with_session_read(|| async {
            bound_service(&expected_account)?
                .course_assessments(&course, force)
                .await
        })
        .await,
    );
    CourseAssessmentsResponse {
        data: data.map(|rows| {
            rows.into_iter()
                .map(|row| CourseAssessmentDto {
                    id: row.id,
                    title: row.title,
                    starts_at: row.starts_at,
                    due_at: row.due_at,
                    score: row.score,
                    source_url: row.source_url,
                })
                .collect()
        }),
        failure,
    }
}

pub async fn course_announcement_detail(
    expected_account: String,
    course: String,
    id: String,
) -> CourseAnnouncementDetailResponse {
    let (data, failure) = split_outcome(
        with_session_read(|| async {
            let data = bound_service(&expected_account)?
                .course_announcement_detail(&course, &id)
                .await?;
            Ok(ginkgo_core::application::DataOutcome {
                data,
                failure: None,
            })
        })
        .await,
    );
    CourseAnnouncementDetailResponse {
        data: data.map(detail_dto),
        failure,
    }
}

fn download(
    result: Result<ginkgo_core::application::LearningDownload, AppError>,
) -> HomeworkFileDownloadResponse {
    match result {
        Ok(file) => HomeworkFileDownloadResponse {
            name: Some(file.name),
            bytes: Some(file.bytes),
            failure: None,
        },
        Err(e) => HomeworkFileDownloadResponse {
            name: None,
            bytes: None,
            failure: Some(e.code.into()),
        },
    }
}

pub async fn course_resource_download(
    expected_account: String,
    course: String,
    folder: Option<String>,
    page: u32,
    id: String,
) -> HomeworkFileDownloadResponse {
    download(
        with_session_read(|| async {
            bound_service(&expected_account)?
                .course_resource_download(&course, folder.as_deref(), page, &id)
                .await
        })
        .await,
    )
}

pub async fn course_announcement_attachment(
    expected_account: String,
    course: String,
    id: String,
    file: String,
) -> HomeworkFileDownloadResponse {
    download(
        with_session_read(|| async {
            bound_service(&expected_account)?
                .course_announcement_attachment(&course, &id, &file)
                .await
        })
        .await,
    )
}

/// Explicit module context; all identifiers are revalidated by the source.
pub async fn course_learning_columns(
    expected_account: String,
    course: String,
    force: bool,
) -> LearningColumnsResponse {
    let (data, failure) = split_outcome(
        with_session_read(|| async {
            bound_service(&expected_account)?
                .course_learning_columns(&course, force)
                .await
        })
        .await,
    );
    LearningColumnsResponse {
        data: data.map(|rows| {
            rows.into_iter()
                .map(|row| LearningColumnDto {
                    id: row.id,
                    name: row.name,
                    kind: match row.kind {
                        ginkgo_core::application::LearningColumnKind::Announcement => {
                            LearningColumnKindDto::Announcement
                        }
                        ginkgo_core::application::LearningColumnKind::Assessment => {
                            LearningColumnKindDto::Assessment
                        }
                    },
                })
                .collect()
        }),
        failure,
    }
}

pub async fn course_learning_capabilities(
    expected_account: String,
    course: String,
) -> LearningCapabilitiesResponse {
    let (data, failure) = split_outcome(
        with_session_read(|| async {
            let data = bound_service(&expected_account)?
                .course_learning_capabilities(&course)
                .await?;
            Ok(ginkgo_core::application::DataOutcome {
                data,
                failure: None,
            })
        })
        .await,
    );
    LearningCapabilitiesResponse {
        data: data.map(capability_dto),
        failure,
    }
}

pub async fn course_announcements_in(
    expected_account: String,
    course: String,
    column: String,
    force: bool,
) -> CourseAnnouncementsResponse {
    let (data, failure) = split_outcome(
        with_session_read(|| async {
            bound_service(&expected_account)?
                .course_announcements_in(&course, &column, force)
                .await
        })
        .await,
    );
    CourseAnnouncementsResponse {
        data: data.map(|rows| {
            rows.into_iter()
                .map(|row| CourseAnnouncementDto {
                    id: row.id,
                    title: row.title,
                    published_at: row.published_at,
                })
                .collect()
        }),
        failure,
    }
}

pub async fn course_assessments_in(
    expected_account: String,
    course: String,
    column: String,
    force: bool,
) -> CourseAssessmentsResponse {
    let (data, failure) = split_outcome(
        with_session_read(|| async {
            bound_service(&expected_account)?
                .course_assessments_in(&course, &column, force)
                .await
        })
        .await,
    );
    CourseAssessmentsResponse {
        data: data.map(|rows| {
            rows.into_iter()
                .map(|row| CourseAssessmentDto {
                    id: row.id,
                    title: row.title,
                    starts_at: row.starts_at,
                    due_at: row.due_at,
                    score: row.score,
                    source_url: row.source_url,
                })
                .collect()
        }),
        failure,
    }
}

pub async fn course_announcement_detail_in(
    expected_account: String,
    course: String,
    column: String,
    id: String,
) -> CourseAnnouncementDetailResponse {
    let (data, failure) = split_outcome(
        with_session_read(|| async {
            let data = bound_service(&expected_account)?
                .course_announcement_detail_in(&course, &column, &id)
                .await?;
            Ok(ginkgo_core::application::DataOutcome {
                data,
                failure: None,
            })
        })
        .await,
    );
    CourseAnnouncementDetailResponse {
        data: data.map(detail_dto),
        failure,
    }
}

pub async fn course_announcement_attachment_in(
    expected_account: String,
    course: String,
    column: String,
    id: String,
    file: String,
) -> HomeworkFileDownloadResponse {
    download(
        with_session_read(|| async {
            bound_service(&expected_account)?
                .course_announcement_attachment_in(&course, &column, &id, &file)
                .await
        })
        .await,
    )
}

pub async fn course_resources_at(
    expected_account: String,
    course: String,
    path: Vec<String>,
    page: u32,
    force: bool,
) -> CourseResourcePageResponse {
    let (data, failure) = split_outcome(
        with_session_read(|| async {
            bound_service(&expected_account)?
                .course_resources_at(&course, &path, page, force)
                .await
        })
        .await,
    );
    CourseResourcePageResponse {
        data: data.map(resource_page_dto),
        failure,
    }
}

pub async fn course_resource_download_at(
    expected_account: String,
    course: String,
    path: Vec<String>,
    page: u32,
    id: String,
) -> HomeworkFileDownloadResponse {
    download(
        with_session_read(|| async {
            bound_service(&expected_account)?
                .course_resource_download_at(&course, &path, page, &id)
                .await
        })
        .await,
    )
}

fn resource_page_dto(page: ginkgo_core::application::CourseResourcePage) -> CourseResourcePageDto {
    CourseResourcePageDto {
        page: page.page,
        has_next: page.has_next,
        items: page
            .items
            .into_iter()
            .map(|item| CourseResourceDto {
                id: item.id,
                name: item.name,
                folder: item.folder,
                downloadable: item.downloadable,
                updated_at: item.updated_at,
                extension: item.extension,
            })
            .collect(),
    }
}

fn detail_dto(
    detail: ginkgo_core::application::CourseAnnouncementDetail,
) -> CourseAnnouncementDetailDto {
    CourseAnnouncementDetailDto {
        id: detail.id,
        title: detail.title,
        content: detail.content,
        attachments: detail
            .attachments
            .into_iter()
            .map(|a| LearningAttachmentDto {
                id: a.id,
                name: a.name,
            })
            .collect(),
    }
}

fn capability_dto(caps: ginkgo_core::application::LearningCapabilities) -> LearningCapabilitiesDto {
    fn state(
        value: ginkgo_core::application::LearningCapabilityState,
    ) -> LearningCapabilityStateDto {
        match value {
            ginkgo_core::application::LearningCapabilityState::Unknown => {
                LearningCapabilityStateDto::Unknown
            }
            ginkgo_core::application::LearningCapabilityState::Available => {
                LearningCapabilityStateDto::Available
            }
            ginkgo_core::application::LearningCapabilityState::AuthRequired => {
                LearningCapabilityStateDto::AuthRequired
            }
            ginkgo_core::application::LearningCapabilityState::TemporarilyUnavailable => {
                LearningCapabilityStateDto::TemporarilyUnavailable
            }
            ginkgo_core::application::LearningCapabilityState::ProtocolChanged => {
                LearningCapabilityStateDto::ProtocolChanged
            }
            ginkgo_core::application::LearningCapabilityState::AccessDenied => {
                LearningCapabilityStateDto::AccessDenied
            }
        }
    }
    LearningCapabilitiesDto {
        columns: state(caps.columns),
        announcements: state(caps.announcements),
        resources: state(caps.resources),
        assessments: state(caps.assessments),
        resource_download: state(caps.resource_download),
        announcement_download: state(caps.announcement_download),
    }
}

#[cfg(test)]
#[path = "learning_tests.rs"]
mod tests;
