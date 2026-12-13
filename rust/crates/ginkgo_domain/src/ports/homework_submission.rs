//! Provider-neutral homework submission port.
pub use crate::features::homework::{
    validate_homework_file, HomeworkAttachment, HomeworkCapabilityEvidence,
    HomeworkCapabilityState, HomeworkDownload, HomeworkPendingSubmission, HomeworkUploadReceipt,
    HomeworkWorkspace, HOMEWORK_FILE_LIMIT,
};
use crate::{features::mutation::MutationOutcome, AppError};

pub trait HomeworkSubmissionSource: Send + Sync {
    /// Trusted application-private directory only; never a caller-selected document path.
    fn configure_homework_recovery(&self, _root: &str) -> Result<(), AppError> {
        Err(AppError::invalid())
    }
    fn pending_homework_submissions(
        &self,
    ) -> impl std::future::Future<Output = Result<Vec<HomeworkPendingSubmission>, AppError>> + Send
    {
        async { Ok(vec![]) }
    }
    fn homework_capabilities(
        &self,
        _id: &str,
    ) -> impl std::future::Future<Output = Vec<HomeworkCapabilityEvidence>> + Send {
        async {
            vec![HomeworkCapabilityEvidence {
                capability: "fileSubmit".into(),
                state: HomeworkCapabilityState::Unknown,
                reason: "此适配器未提供作业能力诊断".into(),
                evidence: "adapterNotProvided".into(),
            }]
        }
    }
    fn homework_workspace(
        &self,
        id: &str,
    ) -> impl std::future::Future<Output = Result<HomeworkWorkspace, AppError>> + Send;
    fn upload_homework_file(
        &self,
        id: &str,
        name: &str,
        bytes: Vec<u8>,
    ) -> impl std::future::Future<Output = Result<HomeworkUploadReceipt, AppError>> + Send;
    fn submit_homework_file(
        &self,
        handle: &str,
        confirmed: bool,
    ) -> impl std::future::Future<Output = MutationOutcome> + Send;
    fn download_homework_file(
        &self,
        id: &str,
        attachment_id: &str,
    ) -> impl std::future::Future<Output = Result<HomeworkDownload, AppError>> + Send;
    fn reconcile_homework_file(
        &self,
        handle: &str,
    ) -> impl std::future::Future<Output = MutationOutcome> + Send;
}
