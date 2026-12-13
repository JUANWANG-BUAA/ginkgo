//! Today's courses orchestration (undergraduate portal + graduate schedule projection).
use super::{ScheduleQueryInput, TodayData, TodayOutcome};
use crate::{
    adapters::schedule_http::{self, Portal},
    auth::CredentialVault,
    codecs::today::TodayCourse,
    foundation::{http::HttpTransport, school_time},
    services::{
        cache::now_shanghai,
        recovery::{RecoveryPolicy, TrackedOwner},
        session_service::SchoolClient,
    },
    AppError,
};
use chrono::{Datelike, NaiveDate};
use ginkgo_domain::ports::TodaySource;

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    async fn load_today_from_schedule(
        &self,
        owner: &TrackedOwner,
        date: &str,
        force_refresh: bool,
    ) -> Result<TodayOutcome, AppError> {
        let schedule = self
            .load_schedule_owned(
                owner,
                &ScheduleQueryInput {
                    term_id: None,
                    week: None,
                    force_refresh,
                },
            )
            .await?;
        let today = NaiveDate::parse_from_str(date, "%Y-%m-%d").map_err(|_| AppError::changed())?;
        let weekday = today.weekday().number_from_monday() as i32;
        let in_term = schedule
            .data
            .weeks
            .iter()
            .any(|week| week.start_date <= today && today <= week.end_date);
        let courses = if in_term {
            schedule
                .data
                .courses
                .into_iter()
                .filter(|course| course.day == weekday)
                .map(|course| TodayCourse {
                    name: course.name,
                    place: course.place,
                    time: match (course.start_time, course.end_time) {
                        (Some(start), Some(end)) => Some(format!("{start}-{end}")),
                        _ => Some(format!(
                            "第{}-{}节",
                            course.start_section, course.end_section
                        )),
                    },
                    short_name: None,
                })
                .collect()
        } else {
            Vec::new()
        };
        Ok(TodayOutcome {
            data: TodayData {
                date: date.to_owned(),
                courses,
            },
            fetched_at: schedule.fetched_at,
            from_cache: schedule.from_cache,
            stale: schedule.stale,
            failure: schedule.failure,
        })
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> TodaySource for SchoolClient<T, V> {
    async fn load_today(&self, force_refresh: bool) -> Result<TodayOutcome, AppError> {
        let owner = TrackedOwner::capture(self)?;
        let day = school_time::beijing_day(&now_shanghai())?;
        let date = day.local_date;
        if !force_refresh {
            let cached = self.modules.snapshots.today.lock();
            if let Some(entry) = cached.fresh(&date) {
                return Ok(TodayOutcome {
                    data: TodayData {
                        date,
                        courses: entry.value.clone(),
                    },
                    fetched_at: entry.timestamp.clone(),
                    from_cache: true,
                    stale: false,
                    failure: None,
                });
            }
        }

        let graduate = owner.with_module_tokens(self, |tokens| tokens.graduate_schedule)?;
        let undergraduate = !graduate
            && matches!(
                schedule_http::detect_portal(&self.session).await,
                Ok(Portal::Undergraduate)
            );
        owner.check(self)?;
        if !undergraduate {
            let outcome = self
                .load_today_from_schedule(&owner, &date, force_refresh)
                .await;
            owner.check(self)?;
            return outcome;
        }

        let snapshot = self
            .read_snapshot_with_recovery(
                &self.modules.snapshots.today,
                date.clone(),
                force_refresh,
                &owner,
                RecoveryPolicy::SESSION_ONLY,
                || load_undergraduate_today(&self.session, &date),
            )
            .await?;
        Ok(TodayOutcome {
            data: TodayData {
                date,
                courses: snapshot.data,
            },
            fetched_at: snapshot.fetched_at,
            from_cache: snapshot.from_cache,
            stale: snapshot.stale,
            failure: snapshot.failure,
        })
    }
}

async fn load_undergraduate_today<T: HttpTransport>(
    session: &crate::auth::session::Session<T>,
    date: &str,
) -> Result<Vec<TodayCourse>, AppError> {
    let mut courses = schedule_http::load_today(session, date).await?;
    if courses.is_empty() && schedule_http::activate_portal(session).await.is_ok() {
        courses = schedule_http::load_today(session, date).await?;
    }
    Ok(courses)
}
