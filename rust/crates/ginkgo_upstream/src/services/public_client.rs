//! Lightweight anonymous public campus client without account identity or vault.
//!
//! Serves public read-only sources (`notices`, `career`, `campus_activities`,
//! `library_stats`, `library_books`, `shuttle`) using an isolated anonymous
//! `Session<T>` so public reads never trigger credential vault or account
//! session initialization.
use super::{
    cache::{now_shanghai, read_with_snapshot, SnapshotCache},
    campus_activities_service::CampusActivitiesCache,
    career_service::CareerEventsCache,
    library_stats_service::LibraryStatsCache,
    session_service::RoutePreference,
};
use crate::{
    adapters::{
        campus_activities_http, career_http, library_books_http, library_stats_http, notices_http,
        shuttle_http,
    },
    auth::session::{RouteMode, Session},
    codecs::notices::Notice,
    foundation::{http::HttpTransport, mutex::Mutex},
    AppError,
};
use ginkgo_domain::{
    features::{
        campus_activities::CampusActivities,
        career::CareerEvents,
        library_books::{BookHolding, BookPage},
        shuttle::ShuttleTimetable,
    },
    ports::*,
};

#[derive(Default)]
struct PublicSnapshots {
    notices: Mutex<SnapshotCache<String, Vec<Notice>>>,
    career: Mutex<CareerEventsCache>,
    activities: Mutex<CampusActivitiesCache>,
    library_stats: Mutex<LibraryStatsCache>,
}

impl PublicSnapshots {
    fn clear(&self) {
        self.notices.lock().clear();
        self.career.lock().clear();
        self.activities.lock().clear();
        self.library_stats.lock().clear();
    }

    fn poison_events(&self) -> u64 {
        self.notices.poison_count()
            + self.career.poison_count()
            + self.activities.poison_count()
            + self.library_stats.poison_count()
    }
}

/// Anonymous public campus client with zero credential vault or account state.
struct PublicClientInner<T: HttpTransport> {
    session: Session<T>,
    route: Mutex<RoutePreference>,
    snapshots: PublicSnapshots,
}

/// Anonymous public campus client with zero credential vault or account state.
pub struct PublicClient<T: HttpTransport> {
    inner: std::sync::Arc<PublicClientInner<T>>,
}

impl<T: HttpTransport> Clone for PublicClient<T> {
    fn clone(&self) -> Self {
        Self {
            inner: std::sync::Arc::clone(&self.inner),
        }
    }
}

impl<T: HttpTransport + Send + Sync> PublicClient<T> {
    pub fn new(transport: T) -> Self {
        Self {
            inner: std::sync::Arc::new(PublicClientInner {
                session: Session::new(transport),
                route: Mutex::new(RoutePreference::Automatic),
                snapshots: PublicSnapshots::default(),
            }),
        }
    }

    pub fn preference(&self) -> RoutePreference {
        *self.inner.route.lock()
    }

    pub fn set_route(&self, preference: RoutePreference) {
        *self.inner.route.lock() = preference;
        self.inner.session.set_route(preference.into());
        self.inner.snapshots.clear();
    }

    pub fn clear_caches(&self) {
        self.inner.snapshots.clear();
    }

    pub fn lock_poison_events(&self) -> u64 {
        self.inner.route.poison_count()
            + self.inner.snapshots.poison_events()
            + self.inner.session.poison_events()
    }
}

pub(super) async fn load_notices_on<T: HttpTransport + Send + Sync>(
    session: &Session<T>,
    cache: &Mutex<SnapshotCache<String, Vec<Notice>>>,
    force: bool,
) -> Result<NoticesOutcome, AppError> {
    read_with_snapshot(
        cache,
        "public".to_owned(),
        force,
        notices_http::load(session),
    )
    .await
}

pub(super) async fn load_career_events_on<T: HttpTransport + Send + Sync>(
    session: &Session<T>,
    cache: &Mutex<CareerEventsCache>,
    month: &str,
    force: bool,
) -> Result<CareerEventsOutcome, AppError> {
    career_http::validate_month(month)?;
    read_with_snapshot(cache, month.to_owned(), force, async {
        let data = career_http::load(session, month).await?;
        Ok(CareerEvents {
            fetched_at: now_shanghai(),
            ..data
        })
    })
    .await
}

pub(super) async fn load_campus_activities_on<T: HttpTransport + Send + Sync>(
    session: &Session<T>,
    cache: &Mutex<CampusActivitiesCache>,
    page: i32,
    force: bool,
) -> Result<CampusActivitiesOutcome, AppError> {
    campus_activities_http::validate_page(page)?;
    read_with_snapshot(cache, page.to_string(), force, async {
        let data = campus_activities_http::load(session, page).await?;
        Ok(CampusActivities {
            fetched_at: now_shanghai(),
            ..data
        })
    })
    .await
}

pub(super) async fn load_library_stats_on<T: HttpTransport + Send + Sync>(
    session: &Session<T>,
    cache: &Mutex<LibraryStatsCache>,
    route: RouteMode,
    force: bool,
) -> Result<LibraryStatsOutcome, AppError> {
    read_with_snapshot(
        cache,
        "public".to_owned(),
        force,
        library_stats_http::load(session, route),
    )
    .await
}

pub(super) async fn search_books_on<T: HttpTransport + Send + Sync>(
    session: &Session<T>,
    route: RouteMode,
    query: String,
    page: i64,
    sort: String,
    descending: bool,
) -> Result<BookPage, AppError> {
    let query = query.trim();
    if query.is_empty()
        || query.chars().count() > QUERY_MAX_CHARS
        || !(PAGE_MIN..=PAGE_MAX).contains(&page)
    {
        return Err(AppError::invalid());
    }
    // Only fields that provably reorder live results are forwarded; an
    // unknown value is refused instead of being sent upstream.
    let sort = if sort.trim().is_empty() {
        DEFAULT_SORT.to_string()
    } else {
        sort.trim().to_string()
    };
    if !SORT_FIELDS.contains(&sort.as_str()) {
        return Err(AppError::invalid());
    }
    library_books_http::search(session, route, query, page, PAGE_SIZE, &sort, descending).await
}

pub(super) async fn book_holdings_on<T: HttpTransport + Send + Sync>(
    session: &Session<T>,
    route: RouteMode,
    bib_id: String,
) -> Result<Vec<BookHolding>, AppError> {
    // The identifier is opaque: only its shape is bounded, never reinterpreted.
    let bib_id = bib_id.trim();
    if bib_id.is_empty() || bib_id.len() > 128 || bib_id.chars().any(char::is_control) {
        return Err(AppError::invalid());
    }
    library_books_http::holdings(session, route, bib_id).await
}

pub(super) async fn load_shuttle_timetable_on<T: HttpTransport + Send + Sync>(
    session: &Session<T>,
    route: RouteMode,
) -> Result<ShuttleTimetable, AppError> {
    shuttle_http::load(session, route).await
}

impl<T: HttpTransport + Send + Sync> NoticeSource for PublicClient<T> {
    async fn load_notices(&self, force: bool) -> Result<NoticesOutcome, AppError> {
        load_notices_on(&self.inner.session, &self.inner.snapshots.notices, force).await
    }
}

impl<T: HttpTransport + Send + Sync> DepartmentNoticeSource for PublicClient<T> {
    async fn department_notices(
        &self,
        board: Department,
        force: bool,
    ) -> Result<NoticesOutcome, AppError> {
        read_with_snapshot(
            &self.inner.snapshots.notices,
            crate::endpoints::notice_board(board).to_owned(),
            force,
            notices_http::department(&self.inner.session, board),
        )
        .await
    }
}

impl<T: HttpTransport + Send + Sync> CareerEventsSource for PublicClient<T> {
    async fn load_career_events(
        &self,
        month: &str,
        force: bool,
    ) -> Result<CareerEventsOutcome, AppError> {
        load_career_events_on(
            &self.inner.session,
            &self.inner.snapshots.career,
            month,
            force,
        )
        .await
    }
}

impl<T: HttpTransport + Send + Sync> CampusActivitiesSource for PublicClient<T> {
    async fn load_campus_activities(
        &self,
        page: i32,
        force: bool,
    ) -> Result<CampusActivitiesOutcome, AppError> {
        load_campus_activities_on(
            &self.inner.session,
            &self.inner.snapshots.activities,
            page,
            force,
        )
        .await
    }
}

impl<T: HttpTransport + Send + Sync> LibraryStatsSource for PublicClient<T> {
    async fn load_library_stats(&self, force: bool) -> Result<LibraryStatsOutcome, AppError> {
        load_library_stats_on(
            &self.inner.session,
            &self.inner.snapshots.library_stats,
            self.preference().into(),
            force,
        )
        .await
    }
}

impl<T: HttpTransport + Send + Sync> LibraryCatalogSource for PublicClient<T> {
    async fn search_books(
        &self,
        query: String,
        page: i64,
        sort: String,
        descending: bool,
    ) -> Result<BookPage, AppError> {
        search_books_on(
            &self.inner.session,
            self.preference().into(),
            query,
            page,
            sort,
            descending,
        )
        .await
    }

    async fn book_holdings(&self, bib_id: String) -> Result<Vec<BookHolding>, AppError> {
        book_holdings_on(&self.inner.session, self.preference().into(), bib_id).await
    }
}

impl<T: HttpTransport + Send + Sync> ShuttleSource for PublicClient<T> {
    async fn load_shuttle_timetable(&self) -> Result<ShuttleTimetable, AppError> {
        load_shuttle_timetable_on(&self.inner.session, self.preference().into()).await
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::foundation::http::{HttpRequest, HttpResponse, TransportError};
    use std::sync::atomic::{AtomicUsize, Ordering};

    struct CountingNoticesTransport {
        calls: AtomicUsize,
    }

    impl HttpTransport for CountingNoticesTransport {
        async fn send(&self, request: HttpRequest) -> Result<HttpResponse, TransportError> {
            self.calls.fetch_add(1, Ordering::SeqCst);
            Ok(HttpResponse::new(
                200,
                request.url,
                r#"<ul><li><a href="info/1001/1.htm"><h3>合成公开通知</h3><div class="pub_date"><b>20</b><span>2026.10</span></div><p>合成摘要</p></a></li></ul>"#,
            ))
        }
    }

    #[tokio::test]
    async fn public_client_caches_anonymous_reads_and_resets_on_route_or_clear() {
        let client = PublicClient::new(CountingNoticesTransport {
            calls: AtomicUsize::new(0),
        });
        assert_eq!(client.preference(), RoutePreference::Automatic);
        assert_eq!(client.lock_poison_events(), 0);

        let first = client
            .load_notices(false)
            .await
            .expect("first notices read");
        assert!(!first.from_cache);
        assert_eq!(first.data.len(), 1);
        assert_eq!(first.data[0].title, "合成公开通知");
        let second = client.load_notices(false).await.expect("cached notices");
        assert!(second.from_cache);

        client.set_route(RoutePreference::WebVpn);
        assert_eq!(client.preference(), RoutePreference::WebVpn);
        let after_route = client
            .load_notices(false)
            .await
            .expect("notices after route change");
        assert!(
            !after_route.from_cache,
            "route change must invalidate public snapshots"
        );

        client.clear_caches();
        let after_clear = client
            .load_notices(false)
            .await
            .expect("notices after clear");
        assert!(
            !after_clear.from_cache,
            "clear_caches must invalidate public snapshots"
        );
    }
}

#[cfg(test)]
mod board_tests {
    use super::*;
    use crate::{
        foundation::http::{HttpMethod, HttpResponse},
        test_support::MockTransport,
    };
    #[tokio::test]
    async fn department_notices_have_isolated_anonymous_snapshots() {
        use Department::*;
        let academic = crate::endpoints::notice_board(Academic);
        let sports = crate::endpoints::notice_board(Sports);
        let transport = MockTransport::with_responses(vec![
            HttpResponse::new(
                200,
                academic,
                r#"<li><a href="../info/1016/1.htm"><h5>选课</h5><i>2026.11.11</i></a></li>"#,
            )
            .with_set_cookie("test=synthetic; Domain=buaa.edu.cn; Path=/; Secure"),
            HttpResponse::new(
                200,
                sports,
                r#"<li><a href="../../info/1116/1.htm"><span>2026.11.12</span><h3>体育课</h3></a></li>"#,
            ),
            HttpResponse::new(200, sports, "<html>login</html>"),
        ]);
        let client = PublicClient::new(transport.clone());
        client.set_route(RoutePreference::WebVpn);
        let first = client.department_notices(Academic, false).await.unwrap();
        assert_eq!(first.data[0].title, "选课");
        let second = client.department_notices(Sports, false).await.unwrap();
        assert_eq!(second.data[0].title, "体育课");
        assert!(
            client
                .department_notices(Academic, false)
                .await
                .unwrap()
                .from_cache
        );
        let stale = client.department_notices(Sports, true).await.unwrap();
        assert!(stale.stale && stale.failure.is_some());
        assert_eq!(stale.fetched_at, second.fetched_at);
        assert_eq!(stale.data[0].title, "体育课");
        let requests = transport.requests();
        assert_eq!(
            requests.iter().map(|r| r.url.as_str()).collect::<Vec<_>>(),
            [academic, sports, sports]
        );
        assert!(requests.iter().all(|r| r.method == HttpMethod::Get
            && r.header_value("cookie").is_none()
            && r.header_value("authorization").is_none()));
    }
}
