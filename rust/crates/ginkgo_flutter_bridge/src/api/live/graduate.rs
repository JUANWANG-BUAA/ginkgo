//! Feature implementation behind the stable live API.
use super::*;

pub struct GraduateRowDto {
    pub title: String,
    pub detail: String,
    /// Explicitly distinguishes a course with an unknown result from metadata.
    pub is_course: bool,
    pub completed: Option<bool>,
    pub credit: Option<f64>,
    pub semester: Option<String>,
}

pub struct GraduateProgressDto {
    pub required: Option<f64>,
    pub earned: Option<f64>,
    pub pending: Option<f64>,
}

pub struct GraduateSectionDto {
    pub title: String,
    pub rows: Vec<GraduateRowDto>,
    pub progress: Option<GraduateProgressDto>,
}

pub struct AcademicDataDto {
    pub sections: Vec<GraduateSectionDto>,
    pub notice: Option<String>,
}

pub struct GraduateResponse {
    pub data: Option<AcademicDataDto>,
    pub failure: Option<FailureCode>,
}

pub enum GraduateCreditStateDto {
    Unknown,
    NoMinimum,
    Incomplete,
    RequirementMet,
}

pub struct GraduateCreditMetricsDto {
    pub state: GraduateCreditStateDto,
    pub required: Option<f64>,
    pub earned: Option<f64>,
    pub pending: Option<f64>,
    /// Derived only from this node's official requirement and earned credits.
    pub remaining: Option<f64>,
    pub ratio: Option<f64>,
}

pub struct GraduateCreditRowDto {
    pub title: String,
    pub detail: String,
    pub is_course: bool,
    pub completed: Option<bool>,
    pub credit: Option<f64>,
    pub semester: Option<String>,
}

pub struct GraduateCreditNodeDto {
    /// Source ordinal, not an inferred category/group relationship.
    pub source_index: u32,
    pub title: String,
    pub progress: Option<GraduateCreditMetricsDto>,
    pub rows: Vec<GraduateCreditRowDto>,
}

pub struct GraduateCreditMapDto {
    pub summary: Option<GraduateCreditNodeDto>,
    pub nodes: Vec<GraduateCreditNodeDto>,
    pub notice: Option<String>,
}

pub struct GraduateCreditMapResponse {
    pub data: Option<GraduateCreditMapDto>,
    pub failure: Option<FailureCode>,
}

/// Independently cached sections, allowing Flutter to render the first response
/// while the remaining academic request is still in flight.
pub async fn load_graduate_part(report: bool, force_refresh: bool) -> GraduateResponse {
    use ginkgo_core::application::GraduatePart;
    let result = with_session_read_service(|service| {
        service.load_graduate_part(
            if report {
                GraduatePart::Report
            } else {
                GraduatePart::Status
            },
            force_refresh,
        )
    })
    .await;
    graduate_response(result)
}

pub fn load_demo_graduate_status() -> GraduateResponse {
    graduate_response(
        ginkgo_runtime::demo::demo_campus::graduate_status().map(|data| {
            ginkgo_core::application::DataOutcome {
                data,
                failure: None,
            }
        }),
    )
}

pub fn load_demo_graduate() -> GraduateResponse {
    graduate_response(
        ginkgo_runtime::demo::demo_campus::load_demo_graduate().map(|data| {
            ginkgo_core::application::DataOutcome {
                data,
                failure: None,
            }
        }),
    )
}

fn graduate_response(
    result: Result<ginkgo_core::application::GraduateOutcome, AppError>,
) -> GraduateResponse {
    match result {
        Ok(outcome) => GraduateResponse {
            data: Some(AcademicDataDto {
                notice: outcome.data.notice,
                sections: outcome
                    .data
                    .sections
                    .into_iter()
                    .map(|section| GraduateSectionDto {
                        title: section.title,
                        progress: section.progress.map(|progress| GraduateProgressDto {
                            required: progress.required,
                            earned: progress.earned,
                            pending: progress.pending,
                        }),
                        rows: section
                            .rows
                            .into_iter()
                            .map(|row| GraduateRowDto {
                                title: row.title,
                                detail: row.detail,
                                is_course: row.is_course,
                                completed: row.completed,
                                credit: row.credit,
                                semester: row.semester,
                            })
                            .collect(),
                    })
                    .collect(),
            }),
            failure: outcome.failure.map(|e| e.code.into()),
        },
        Err(error) => GraduateResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

pub async fn load_graduate_credit_map(
    expected_account: String,
    force_refresh: bool,
) -> GraduateCreditMapResponse {
    let result = with_session_read(|| async {
        let s = bound_service(&expected_account)?;
        s.load_graduate_credit_map(force_refresh).await
    })
    .await;
    match result {
        Ok(outcome) => GraduateCreditMapResponse {
            data: Some(credit_map_dto(outcome.data)),
            failure: outcome.failure.map(|e| e.code.into()),
        },
        Err(error) => GraduateCreditMapResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}

fn credit_map_dto(
    map: ginkgo_core::application::graduate_credit_map::GraduateCreditMap,
) -> GraduateCreditMapDto {
    GraduateCreditMapDto {
        summary: map.summary.map(credit_node_dto),
        nodes: map.nodes.into_iter().map(credit_node_dto).collect(),
        notice: map.notice,
    }
}

fn credit_node_dto(
    node: ginkgo_core::application::graduate_credit_map::GraduateCreditNode,
) -> GraduateCreditNodeDto {
    GraduateCreditNodeDto {
        source_index: node.source_index,
        title: node.title,
        progress: node.progress.map(|metrics| GraduateCreditMetricsDto {
            state: match metrics.state {
                ginkgo_core::application::graduate_credit_map::GraduateCreditState::Unknown => {
                    GraduateCreditStateDto::Unknown
                }
                ginkgo_core::application::graduate_credit_map::GraduateCreditState::NoMinimum => {
                    GraduateCreditStateDto::NoMinimum
                }
                ginkgo_core::application::graduate_credit_map::GraduateCreditState::Incomplete => {
                    GraduateCreditStateDto::Incomplete
                }
                ginkgo_core::application::graduate_credit_map::GraduateCreditState::RequirementMet => {
                    GraduateCreditStateDto::RequirementMet
                }
            },
            required: metrics.required,
            earned: metrics.earned,
            pending: metrics.pending,
            remaining: metrics.remaining,
            ratio: metrics.ratio,
        }),
        rows: node
            .rows
            .into_iter()
            .map(|row| GraduateCreditRowDto {
                title: row.title,
                detail: row.detail,
                is_course: row.is_course,
                completed: row.completed,
                credit: row.credit,
                semester: row.semester,
            })
            .collect(),
    }
}
