//! Academic, coursework, attendance, and evaluation application commands.
//! Depend only on business ports — no HTTP or school protocol code.
use super::*;

impl<U: ScheduleSource> Workspace<U> {
    pub async fn load_schedule(
        &self,
        input: &ScheduleQueryInput,
    ) -> Result<ScheduleOutcome, AppError> {
        self.upstream.load_schedule(input).await
    }
}

impl<U: TodaySource> Workspace<U> {
    pub async fn load_today(&self, force_refresh: bool) -> Result<TodayOutcome, AppError> {
        self.upstream.load_today(force_refresh).await
    }
}

impl<U: GradeSource> Workspace<U> {
    pub async fn load_grades(
        &self,
        term_code: Option<&str>,
        force_refresh: bool,
    ) -> Result<GradeOutcome, AppError> {
        self.upstream.load_grades(term_code, force_refresh).await
    }
    pub async fn load_grade_terms(&self) -> Result<Vec<Term>, AppError> {
        self.upstream.load_grade_terms().await
    }
}

impl<U: GraduateSource> Workspace<U> {
    pub async fn load_graduate(&self, force: bool) -> Result<GraduateOutcome, AppError> {
        self.upstream.load_graduate(force).await
    }
    pub async fn load_graduate_part(
        &self,
        part: GraduatePart,
        force: bool,
    ) -> Result<GraduateOutcome, AppError> {
        self.upstream.load_graduate_part(part, force).await
    }
}

impl<U: BykcSource> Workspace<U> {
    pub async fn load_bykc(&self, force: bool) -> Result<BykcOutcome, AppError> {
        self.upstream.load_bykc(force).await
    }
    pub async fn load_bykc_chosen(&self, force: bool) -> Result<BykcChosenOutcome, AppError> {
        self.upstream.load_bykc_chosen(force).await
    }
    pub async fn load_bykc_statistics(
        &self,
        force: bool,
    ) -> Result<BykcStatisticsOutcome, AppError> {
        self.upstream.load_bykc_statistics(force).await
    }
}

impl<U: CheckInSource> Workspace<U> {
    pub fn checkin_load_progress(&self) -> CheckInLoadProgress {
        self.upstream.checkin_load_progress()
    }
    pub async fn load_checkin(&self, force_refresh: bool) -> Result<CheckInOutcome, AppError> {
        self.upstream.load_checkin(force_refresh).await
    }
    pub async fn load_checkin_on_date(
        &self,
        date: Option<String>,
        force_refresh: bool,
    ) -> Result<CheckInOutcome, AppError> {
        self.upstream
            .load_checkin_on_date(date, force_refresh)
            .await
    }
}

impl<U: CheckInQrSource> Workspace<U> {
    pub async fn prepare_checkin_qr(
        &self,
        course_id: &str,
        revalidate_course: bool,
        offset_ms: u32,
    ) -> Result<crate::features::checkin::CheckInQrTicket, AppError> {
        self.upstream
            .prepare_checkin_qr(course_id, revalidate_course, offset_ms)
            .await
    }
}

impl<U: ClassroomSource> Workspace<U> {
    pub async fn load_classrooms(
        &self,
        input: &ClassroomQueryInput,
    ) -> Result<ClassroomOutcome, AppError> {
        self.upstream.load_classrooms(input).await
    }
}

/// Read-only teaching evaluation status query through an isolated narrow port.
/// Never exposes form questions or evaluation submission endpoints.
impl<U: TeachingEvaluationSource> Workspace<U> {
    pub async fn load_teaching_evaluation(
        &self,
        force_refresh: bool,
    ) -> Result<TeachingEvaluationOutcome, AppError> {
        self.upstream.load_teaching_evaluation(force_refresh).await
    }
}
