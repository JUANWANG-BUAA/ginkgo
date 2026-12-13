//! Learning business orchestration. Protocol modules can change without changing core/UI.
use super::{
    cache::SnapshotCache,
    recovery::{RecoveryPolicy, TrackedOwner},
    session_service::SchoolClient,
};
use crate::{
    adapters::learning as protocol,
    auth::CredentialVault,
    foundation::{http::HttpTransport, mutex::Mutex},
    AppError,
};
use ginkgo_domain::ports::*;
use std::{
    collections::BTreeMap,
    future::Future,
    sync::atomic::{AtomicBool, AtomicU64, Ordering},
};

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub(super) struct ScopedKey<Q> {
    pub account: String,
    pub generation: u64,
    pub query: Q,
}

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
struct CapabilityKey {
    account: String,
    generation: u64,
    epoch: u64,
    course: String,
}

pub(super) type CourseKey = String;
pub(super) type ColumnScopedKey = (String, Option<String>);
pub(super) type ResourceQueryKey = (String, Vec<String>, u32);

#[derive(Default)]
pub(crate) struct LearningSnapshots {
    epoch: AtomicU64,
    courses: Mutex<SnapshotCache<ScopedKey<CourseKey>, Vec<LearningCourse>>>,
    columns: Mutex<SnapshotCache<ScopedKey<CourseKey>, Vec<LearningColumn>>>,
    capabilities: Mutex<BTreeMap<CapabilityKey, LearningCapabilities>>,
    announcements: Mutex<SnapshotCache<ScopedKey<ColumnScopedKey>, Vec<CourseAnnouncement>>>,
    resources: Mutex<SnapshotCache<ScopedKey<ResourceQueryKey>, CourseResourcePage>>,
    assessments: Mutex<SnapshotCache<ScopedKey<ColumnScopedKey>, Vec<CourseAssessment>>>,
}

impl LearningSnapshots {
    pub fn clear(&self) {
        self.epoch.fetch_add(1, Ordering::AcqRel);
        self.courses.lock().clear();
        self.columns.lock().clear();
        self.capabilities.lock().clear();
        self.announcements.lock().clear();
        self.resources.lock().clear();
        self.assessments.lock().clear();
    }

    pub fn poison_events(&self) -> u64 {
        self.courses.poison_count()
            + self.columns.poison_count()
            + self.capabilities.poison_count()
            + self.announcements.poison_count()
            + self.resources.poison_count()
            + self.assessments.poison_count()
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    fn learning_epoch(&self) -> u64 {
        self.modules
            .snapshots
            .learning
            .epoch
            .load(Ordering::Acquire)
    }

    fn learning_check(&self, owner: &TrackedOwner, epoch: u64) -> Result<(), AppError> {
        owner.check(self)?;
        if self.learning_epoch() != epoch {
            return Err(AppError::session_expired());
        }
        Ok(())
    }

    async fn learning_read_with_owner<R, F, Fut>(
        &self,
        owner: &TrackedOwner,
        epoch: u64,
        fetch: F,
    ) -> Result<R, AppError>
    where
        F: Fn() -> Fut,
        Fut: Future<Output = Result<R, AppError>>,
    {
        let result = self
            .run_with_recovery(owner, RecoveryPolicy::WEBVPN_AND_ANY_SESSION, || async {
                let outcome = fetch().await;
                self.learning_check(owner, epoch)?;
                outcome
            })
            .await;
        self.learning_check(owner, epoch)?;
        result
    }

    #[cfg(test)]
    async fn learning_read<R, F, Fut>(&self, fetch: F) -> Result<R, AppError>
    where
        F: Fn() -> Fut,
        Fut: Future<Output = Result<R, AppError>>,
    {
        let owner = TrackedOwner::capture(self)?;
        let epoch = self.learning_epoch();
        self.learning_read_with_owner(&owner, epoch, fetch).await
    }

    async fn learning_cached_with_owner<Q, R, F, Fut>(
        &self,
        owner: &TrackedOwner,
        epoch: u64,
        cache: &Mutex<SnapshotCache<ScopedKey<Q>, R>>,
        query: Q,
        force: bool,
        fetch: F,
    ) -> Result<DataOutcome<R>, AppError>
    where
        Q: Ord + Clone,
        R: Clone + Send,
        F: Fn() -> Fut,
        Fut: Future<Output = Result<R, AppError>>,
    {
        let initial_gen = owner.generation();
        // Identity generation prevents even A -> B -> A cache reuse. Do not
        // trust callers to have cleared snapshots before publishing identity.
        let key = ScopedKey {
            account: owner.account().to_owned(),
            generation: initial_gen,
            query: query.clone(),
        };
        if !force && let Some(c) = cache.lock().fresh(&key) {
            return Ok(DataOutcome {
                data: c.value.clone(),
                failure: None,
            });
        }
        let ticket = cache.lock().begin(&key);
        let result = self.learning_read_with_owner(owner, epoch, fetch).await;
        if self.learning_epoch() != epoch {
            cache.lock().release_ticket(&key, ticket);
            return Err(AppError::session_expired());
        }
        if result
            .as_ref()
            .is_err_and(|e| e.code == crate::ErrorCode::SessionExpired)
        {
            cache.lock().release_ticket(&key, ticket);
            return result.map(|data| DataOutcome {
                data,
                failure: None,
            });
        }
        // Hold identity through the cache commit: account publication cannot
        // slip between the post-await owner check and snapshot insertion.
        let identity = self.identity.lock();
        if self.learning_epoch() != epoch
            || owner.reconcile_locked(&identity, &self.modules).is_err()
        {
            cache.lock().release_ticket(&key, ticket);
            return Err(AppError::session_expired());
        }
        let Some(current) = identity.authenticated.as_ref() else {
            cache.lock().release_ticket(&key, ticket);
            return Err(AppError::session_expired());
        };
        let mut cache = cache.lock();
        if identity.generation == initial_gen {
            cache.resolve_current(key, ticket, result)
        } else if result.is_ok()
            && self.modules.is_silent_login_chain_with_identity(
                owner.account(),
                initial_gen,
                identity.generation,
                identity.active_route,
                identity.persisted_started_at_ms,
            )
        {
            // Release the pre-recovery ticket before publishing under the
            // recovered-owner key so `tickets` never leaks across recoveries.
            cache.release_ticket(&key, ticket);
            let recovered_key = ScopedKey {
                account: current.account.clone(),
                generation: identity.generation,
                query,
            };
            let recovered_ticket = cache.begin(&recovered_key);
            cache.resolve_current(recovered_key, recovered_ticket, result)
        } else {
            cache.release_ticket(&key, ticket);
            Err(AppError::session_expired())
        }
    }

    #[cfg(test)]
    async fn learning_cached<Q, R, F, Fut>(
        &self,
        cache: &Mutex<SnapshotCache<ScopedKey<Q>, R>>,
        query: Q,
        force: bool,
        fetch: F,
    ) -> Result<DataOutcome<R>, AppError>
    where
        Q: Ord + Clone,
        R: Clone + Send,
        F: Fn() -> Fut,
        Fut: Future<Output = Result<R, AppError>>,
    {
        let owner = TrackedOwner::capture(self)?;
        let epoch = self.learning_epoch();
        self.learning_cached_with_owner(&owner, epoch, cache, query, force, fetch)
            .await
    }

    async fn read_observed_cached<Q, R, F, Fut>(
        &self,
        course: &str,
        cache: &Mutex<SnapshotCache<ScopedKey<Q>, R>>,
        query: Q,
        force: bool,
        field: fn(&mut LearningCapabilities) -> &mut LearningCapabilityState,
        fetch: F,
    ) -> Result<DataOutcome<R>, AppError>
    where
        Q: Ord + Clone,
        R: Clone + Send,
        F: Fn() -> Fut,
        Fut: Future<Output = Result<R, AppError>>,
    {
        let _gate = self.modules.learning_gate.lock().await;
        let owner = TrackedOwner::capture(self)?;
        let epoch = self.learning_epoch();
        let fetched = AtomicBool::new(false);
        let result = self
            .learning_cached_with_owner(&owner, epoch, cache, query, force, || {
                fetched.store(true, Ordering::Relaxed);
                fetch()
            })
            .await;
        if fetched.load(Ordering::Relaxed) {
            self.learning_observe(course, &owner, epoch, field, outcome_failure(&result));
        }
        result
    }

    async fn learning_auth(
        &self,
        course: &str,
    ) -> Result<crate::adapters::homework_http::SpocAuth, AppError> {
        if course.is_empty() || course.len() > 256 {
            return Err(AppError::invalid());
        }
        let a = protocol::auth(&self.session).await?;
        protocol::ensure_course(&self.session, &a, course).await?;
        Ok(a)
    }

    fn learning_observe(
        &self,
        course: &str,
        owner: &TrackedOwner,
        epoch: u64,
        field: fn(&mut LearningCapabilities) -> &mut LearningCapabilityState,
        failure: Option<&AppError>,
    ) {
        // Observation is deliberately passive. No HEAD, synthetic query or writes.
        // A failed/late old-account call must not publish health for the new one,
        // while a valid in-flight silent_login recovery keeps the updated owner.
        let identity = self.identity.lock();
        if self.learning_epoch() != epoch
            || owner.reconcile_locked(&identity, &self.modules).is_err()
        {
            return;
        }
        let Some(current) = identity.authenticated.as_ref() else {
            return;
        };
        let generation = identity.generation;
        let state = match failure.map(|e| &e.code) {
            None => LearningCapabilityState::Available,
            Some(
                crate::ErrorCode::SessionExpired
                | crate::ErrorCode::CaptchaRequired
                | crate::ErrorCode::InvalidCredentials
                | crate::ErrorCode::PreLoginTip,
            ) => LearningCapabilityState::AuthRequired,
            Some(crate::ErrorCode::ChangedResponse | crate::ErrorCode::UnsupportedContract) => {
                LearningCapabilityState::ProtocolChanged
            }
            Some(crate::ErrorCode::AccessPolicyDenied) => LearningCapabilityState::AccessDenied,
            Some(crate::ErrorCode::InvalidRequest) => LearningCapabilityState::Unknown,
            Some(_) => LearningCapabilityState::TemporarilyUnavailable,
        };
        let key = CapabilityKey {
            account: current.account.clone(),
            generation,
            epoch,
            course: course.to_owned(),
        };
        let mut observations = self.modules.snapshots.learning.capabilities.lock();
        if !observations.contains_key(&key) && observations.len() >= 100 {
            observations.pop_first();
        }
        *field(observations.entry(key).or_default()) = state;
    }

    async fn learning_announcements_in(
        &self,
        course: &str,
        selected: Option<&str>,
        force: bool,
    ) -> Result<DataOutcome<Vec<CourseAnnouncement>>, AppError> {
        let query = (course.to_owned(), selected.map(str::to_owned));
        self.read_observed_cached(
            course,
            &self.modules.snapshots.learning.announcements,
            query,
            force,
            |c| &mut c.announcements,
            || async {
                let a = self.learning_auth(course).await?;
                protocol::announcements::list_in(&self.session, &a, course, selected).await
            },
        )
        .await
    }

    async fn announcement_checked(
        &self,
        course: &str,
        selected: Option<&str>,
        id: &str,
    ) -> Result<
        (
            crate::adapters::homework_http::SpocAuth,
            CourseAnnouncementDetail,
        ),
        AppError,
    > {
        if id.is_empty() || id.len() > 256 {
            return Err(AppError::invalid());
        }
        let a = self.learning_auth(course).await?;
        let rows = protocol::announcements::list_in(&self.session, &a, course, selected).await?;
        if rows.iter().filter(|r| r.id == id).count() != 1 {
            return Err(AppError::invalid());
        }
        let detail = protocol::announcements::detail(&self.session, &a, id).await?;
        Ok((a, detail))
    }

    async fn learning_detail_in(
        &self,
        course: &str,
        selected: Option<&str>,
        id: &str,
    ) -> Result<CourseAnnouncementDetail, AppError> {
        let _gate = self.modules.learning_gate.lock().await;
        let owner = TrackedOwner::capture(self)?;
        let epoch = self.learning_epoch();
        self.learning_read_with_owner(&owner, epoch, || async {
            Ok(self.announcement_checked(course, selected, id).await?.1)
        })
        .await
    }

    async fn learning_attachment_in(
        &self,
        course: &str,
        selected: Option<&str>,
        id: &str,
        file: &str,
    ) -> Result<LearningDownload, AppError> {
        let _gate = self.modules.learning_gate.lock().await;
        let owner = TrackedOwner::capture(self)?;
        let epoch = self.learning_epoch();
        let result = self
            .learning_read_with_owner(&owner, epoch, || async {
                if file.is_empty() || file.len() > 256 {
                    return Err(AppError::invalid());
                }
                let (a, detail) = self.announcement_checked(course, selected, id).await?;
                let attachments: Vec<_> =
                    detail.attachments.iter().filter(|a| a.id == file).collect();
                if attachments.len() != 1 {
                    return Err(AppError::invalid());
                }
                let bytes = protocol::announcements::download(&self.session, &a, file).await?;
                Ok(LearningDownload {
                    name: attachments[0].name.clone(),
                    bytes,
                })
            })
            .await;
        self.learning_observe(
            course,
            &owner,
            epoch,
            |c| &mut c.announcement_download,
            result.as_ref().err(),
        );
        result
    }

    async fn learning_assessments_in(
        &self,
        course: &str,
        selected: Option<&str>,
        force: bool,
    ) -> Result<DataOutcome<Vec<CourseAssessment>>, AppError> {
        let query = (course.to_owned(), selected.map(str::to_owned));
        self.read_observed_cached(
            course,
            &self.modules.snapshots.learning.assessments,
            query,
            force,
            |c| &mut c.assessments,
            || async {
                let a = self.learning_auth(course).await?;
                protocol::assessments::list_in(&self.session, &a, course, selected).await
            },
        )
        .await
    }
}

fn outcome_failure<R>(result: &Result<DataOutcome<R>, AppError>) -> Option<&AppError> {
    match result {
        Ok(outcome) => outcome.failure.as_ref(),
        Err(error) => Some(error),
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> LearningCourseSource
    for SchoolClient<T, V>
{
    async fn learning_courses(
        &self,
        force: bool,
    ) -> Result<DataOutcome<Vec<LearningCourse>>, AppError> {
        let _gate = self.modules.learning_gate.lock().await;
        let owner = TrackedOwner::capture(self)?;
        let epoch = self.learning_epoch();
        self.learning_cached_with_owner(
            &owner,
            epoch,
            &self.modules.snapshots.learning.courses,
            "student".into(),
            force,
            || async {
                let a = protocol::auth(&self.session).await?;
                protocol::courses(&self.session, &a).await
            },
        )
        .await
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> CourseAnnouncementSource
    for SchoolClient<T, V>
{
    async fn course_announcements(
        &self,
        course: &str,
        force: bool,
    ) -> Result<DataOutcome<Vec<CourseAnnouncement>>, AppError> {
        self.learning_announcements_in(course, None, force).await
    }
    async fn course_announcement_detail(
        &self,
        course: &str,
        id: &str,
    ) -> Result<CourseAnnouncementDetail, AppError> {
        self.learning_detail_in(course, None, id).await
    }
    async fn course_announcement_attachment(
        &self,
        course: &str,
        id: &str,
        file: &str,
    ) -> Result<LearningDownload, AppError> {
        self.learning_attachment_in(course, None, id, file).await
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> CourseResourceSource
    for SchoolClient<T, V>
{
    async fn course_resources(
        &self,
        course: &str,
        folder: Option<&str>,
        page: u32,
        force: bool,
    ) -> Result<DataOutcome<CourseResourcePage>, AppError> {
        let path: Vec<String> = folder.into_iter().map(str::to_owned).collect();
        self.course_resources_at(course, &path, page, force).await
    }
    async fn course_resource_download(
        &self,
        course: &str,
        folder: Option<&str>,
        page: u32,
        id: &str,
    ) -> Result<LearningDownload, AppError> {
        let path: Vec<String> = folder.into_iter().map(str::to_owned).collect();
        self.course_resource_download_at(course, &path, page, id)
            .await
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> CourseAssessmentSource
    for SchoolClient<T, V>
{
    async fn course_assessments(
        &self,
        course: &str,
        force: bool,
    ) -> Result<DataOutcome<Vec<CourseAssessment>>, AppError> {
        self.learning_assessments_in(course, None, force).await
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> CourseLearningContextSource
    for SchoolClient<T, V>
{
    async fn course_learning_columns(
        &self,
        course: &str,
        force: bool,
    ) -> Result<DataOutcome<Vec<LearningColumn>>, AppError> {
        self.read_observed_cached(
            course,
            &self.modules.snapshots.learning.columns,
            course.into(),
            force,
            |c| &mut c.columns,
            || async {
                let a = self.learning_auth(course).await?;
                protocol::columns(&self.session, &a, course).await
            },
        )
        .await
    }
    async fn course_announcements_in(
        &self,
        course: &str,
        column: &str,
        force: bool,
    ) -> Result<DataOutcome<Vec<CourseAnnouncement>>, AppError> {
        self.learning_announcements_in(course, Some(column), force)
            .await
    }
    async fn course_announcement_detail_in(
        &self,
        course: &str,
        column: &str,
        id: &str,
    ) -> Result<CourseAnnouncementDetail, AppError> {
        self.learning_detail_in(course, Some(column), id).await
    }
    async fn course_announcement_attachment_in(
        &self,
        course: &str,
        column: &str,
        id: &str,
        file: &str,
    ) -> Result<LearningDownload, AppError> {
        self.learning_attachment_in(course, Some(column), id, file)
            .await
    }
    async fn course_assessments_in(
        &self,
        course: &str,
        column: &str,
        force: bool,
    ) -> Result<DataOutcome<Vec<CourseAssessment>>, AppError> {
        self.learning_assessments_in(course, Some(column), force)
            .await
    }
    async fn course_resources_at(
        &self,
        course: &str,
        path: &[String],
        page: u32,
        force: bool,
    ) -> Result<DataOutcome<CourseResourcePage>, AppError> {
        let query = (course.to_owned(), path.to_vec(), page);
        self.read_observed_cached(
            course,
            &self.modules.snapshots.learning.resources,
            query,
            force,
            |c| &mut c.resources,
            || async {
                let a = self.learning_auth(course).await?;
                protocol::resources::page_at(&self.session, &a, course, path, page).await
            },
        )
        .await
    }
    async fn course_resource_download_at(
        &self,
        course: &str,
        path: &[String],
        page: u32,
        id: &str,
    ) -> Result<LearningDownload, AppError> {
        let _gate = self.modules.learning_gate.lock().await;
        let owner = TrackedOwner::capture(self)?;
        let epoch = self.learning_epoch();
        let result = self
            .learning_read_with_owner(&owner, epoch, || async {
                if id.is_empty() || id.len() > 256 {
                    return Err(AppError::invalid());
                }
                let a = self.learning_auth(course).await?;
                let listing =
                    protocol::resources::page_at(&self.session, &a, course, path, page).await?;
                let file = listing
                    .items
                    .iter()
                    .find(|r| r.id == id && r.downloadable && !r.folder)
                    .ok_or_else(AppError::invalid)?;
                let bytes = protocol::resources::download(&self.session, &a, id).await?;
                Ok(LearningDownload {
                    name: file.name.clone(),
                    bytes,
                })
            })
            .await;
        self.learning_observe(
            course,
            &owner,
            epoch,
            |c| &mut c.resource_download,
            result.as_ref().err(),
        );
        result
    }
    async fn course_learning_capabilities(
        &self,
        course: &str,
    ) -> Result<LearningCapabilities, AppError> {
        if course.is_empty() || course.len() > 256 {
            return Err(AppError::invalid());
        }
        let owner = self.account_owner()?;
        let key = CapabilityKey {
            account: owner.account,
            generation: owner.generation,
            epoch: self.learning_epoch(),
            course: course.to_owned(),
        };
        Ok(self
            .modules
            .snapshots
            .learning
            .capabilities
            .lock()
            .get(&key)
            .cloned()
            .unwrap_or_default())
    }
}

mod persistence;

#[cfg(test)]
mod tests;
