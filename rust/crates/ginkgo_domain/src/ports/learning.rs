//! Platform-independent learning queries; each capability can be implemented independently.
use super::DataOutcome;
pub use crate::features::learning::*;
use crate::AppError;

pub trait LearningCourseSource: Send + Sync {
    fn learning_courses(
        &self,
        force: bool,
    ) -> impl std::future::Future<Output = Result<DataOutcome<Vec<LearningCourse>>, AppError>> + Send;
}

pub trait CourseAnnouncementSource: Send + Sync {
    fn course_announcements(
        &self,
        course: &str,
        force: bool,
    ) -> impl std::future::Future<Output = Result<DataOutcome<Vec<CourseAnnouncement>>, AppError>> + Send;
    fn course_announcement_detail(
        &self,
        course: &str,
        id: &str,
    ) -> impl std::future::Future<Output = Result<CourseAnnouncementDetail, AppError>> + Send;
    fn course_announcement_attachment(
        &self,
        course: &str,
        id: &str,
        file: &str,
    ) -> impl std::future::Future<Output = Result<LearningDownload, AppError>> + Send;
}

pub trait CourseResourceSource: Send + Sync {
    fn course_resources(
        &self,
        course: &str,
        folder: Option<&str>,
        page: u32,
        force: bool,
    ) -> impl std::future::Future<Output = Result<DataOutcome<CourseResourcePage>, AppError>> + Send;
    fn course_resource_download(
        &self,
        course: &str,
        folder: Option<&str>,
        page: u32,
        id: &str,
    ) -> impl std::future::Future<Output = Result<LearningDownload, AppError>> + Send;
}

pub trait CourseAssessmentSource: Send + Sync {
    fn course_assessments(
        &self,
        course: &str,
        force: bool,
    ) -> impl std::future::Future<Output = Result<DataOutcome<Vec<CourseAssessment>>, AppError>> + Send;
}

/// Additional contextual queries; original independent source traits remain compatible.
pub trait CourseLearningContextSource: Send + Sync {
    fn course_learning_columns(
        &self,
        course: &str,
        force: bool,
    ) -> impl std::future::Future<Output = Result<DataOutcome<Vec<LearningColumn>>, AppError>> + Send;
    fn course_announcements_in(
        &self,
        course: &str,
        column: &str,
        force: bool,
    ) -> impl std::future::Future<Output = Result<DataOutcome<Vec<CourseAnnouncement>>, AppError>> + Send;
    fn course_announcement_detail_in(
        &self,
        course: &str,
        column: &str,
        id: &str,
    ) -> impl std::future::Future<Output = Result<CourseAnnouncementDetail, AppError>> + Send;
    fn course_announcement_attachment_in(
        &self,
        course: &str,
        column: &str,
        id: &str,
        file: &str,
    ) -> impl std::future::Future<Output = Result<LearningDownload, AppError>> + Send;
    fn course_assessments_in(
        &self,
        course: &str,
        column: &str,
        force: bool,
    ) -> impl std::future::Future<Output = Result<DataOutcome<Vec<CourseAssessment>>, AppError>> + Send;
    fn course_resources_at(
        &self,
        course: &str,
        path: &[String],
        page: u32,
        force: bool,
    ) -> impl std::future::Future<Output = Result<DataOutcome<CourseResourcePage>, AppError>> + Send;
    fn course_resource_download_at(
        &self,
        course: &str,
        path: &[String],
        page: u32,
        id: &str,
    ) -> impl std::future::Future<Output = Result<LearningDownload, AppError>> + Send;
    fn course_learning_capabilities(
        &self,
        course: &str,
    ) -> impl std::future::Future<Output = Result<LearningCapabilities, AppError>> + Send;
}
