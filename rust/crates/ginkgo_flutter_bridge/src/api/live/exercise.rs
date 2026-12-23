use super::*;

pub struct ExerciseCountsDto {
    pub credited: Option<u32>,
    pub submitted: Option<u32>,
    pub td: Option<u32>,
    pub rewards: Option<u32>,
    pub week: Option<u32>,
    pub week_limit: Option<u32>,
    pub target: Option<u32>,
    pub total: Option<u32>,
}
pub struct ExerciseResponse {
    pub data: Option<ExerciseCountsDto>,
    pub failure: Option<FailureCode>,
}

pub async fn load_exercise_counts(expected_account: String) -> ExerciseResponse {
    let result =
        with_session_read(|| async { bound_service(&expected_account)?.exercise_counts().await })
            .await;
    match result {
        Ok(counts) => ExerciseResponse {
            data: Some(ExerciseCountsDto {
                credited: counts.credited,
                submitted: counts.submitted,
                td: counts.td,
                rewards: counts.rewards,
                week: counts.capped_week(),
                week_limit: counts.week_limit,
                target: counts.term_target,
                total: counts.total(),
            }),
            failure: None,
        },
        Err(error) => ExerciseResponse {
            data: None,
            failure: Some(error.code.into()),
        },
    }
}
