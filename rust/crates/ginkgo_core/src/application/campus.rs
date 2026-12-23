//! Campus life, public notices/shuttle, card balance, finance, and network
//! account commands. Depend only on narrow domain ports.
use super::*;
use crate::features::shuttle::ShuttleTimetable;
use ginkgo_domain::features::{
    campus_card::CampusCardBalance, finance::FinanceIncomeReport,
    network_account::NetworkAccountReport,
};

impl<U: CareerEventsSource> Workspace<U> {
    pub async fn load_career_events(
        &self,
        month: &str,
        force: bool,
    ) -> Result<CareerEventsOutcome, AppError> {
        self.upstream.load_career_events(month, force).await
    }
}

impl<U: CampusActivitiesSource> Workspace<U> {
    pub async fn load_campus_activities(
        &self,
        page: i32,
        force: bool,
    ) -> Result<CampusActivitiesOutcome, AppError> {
        self.upstream.load_campus_activities(page, force).await
    }
}

impl<U: NoticeSource> Workspace<U> {
    pub async fn load_notices(&self, force: bool) -> Result<NoticesOutcome, AppError> {
        self.upstream.load_notices(force).await
    }
}

impl<U: ShuttleSource> Workspace<U> {
    pub async fn load_shuttle_timetable(&self) -> Result<ShuttleTimetable, AppError> {
        self.upstream.load_shuttle_timetable().await
    }
}

impl<U: CampusCardBalanceSource> Workspace<U> {
    pub async fn campus_card_balance(&self) -> Result<CampusCardBalance, AppError> {
        self.upstream.campus_card_balance().await
    }
}

impl<U: FinanceIncomeSource> Workspace<U> {
    pub async fn load_finance_incomes(&self) -> Result<FinanceIncomeReport, AppError> {
        self.upstream.finance_incomes().await
    }
}

impl<U: NetworkAccountSource> Workspace<U> {
    pub async fn load_network_account(&self) -> Result<NetworkAccountReport, AppError> {
        self.upstream.network_account().await
    }
}

impl<U: DepartmentNoticeSource> Workspace<U> {
    pub async fn department_notices(
        &self,
        department: Department,
        force: bool,
    ) -> Result<NoticesOutcome, AppError> {
        self.upstream.department_notices(department, force).await
    }
}

impl<U: ExerciseSource> Workspace<U> {
    pub async fn exercise_counts(
        &self,
    ) -> Result<ginkgo_domain::features::exercise::ExerciseCounts, AppError> {
        self.upstream.exercise_counts().await
    }
}
