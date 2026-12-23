use crate::{features::exercise::ExerciseCounts, AppError};
pub trait ExerciseSource: Send + Sync {
    fn exercise_counts(
        &self,
    ) -> impl std::future::Future<Output = Result<ExerciseCounts, AppError>> + Send;
}
