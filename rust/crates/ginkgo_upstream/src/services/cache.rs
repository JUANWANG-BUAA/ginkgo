//! Small in-memory snapshot cache with TTL and bounded size.
//!
//! This mirrors the Apple "failed refresh keeps the previous snapshot" rule
//! without reading or writing the Swift cache files.
use chrono::{DateTime, Utc};
use std::{
    collections::BTreeMap,
    time::{Duration, Instant, SystemTime},
};

pub(crate) const CACHE_TTL: Duration = Duration::from_secs(300);
const CAPACITY: usize = 32;

pub(crate) struct Timed<T> {
    pub fetched_at: Instant,
    pub timestamp: String,
    pub value: T,
    /// Restored disk values never count as a fresh network/cache success.
    pub restored: bool,
    /// Age carried from a restored archive, avoiding `Instant::now() - age`
    /// which panics when `age` exceeds system uptime.
    restored_age: Duration,
}

impl<T> Timed<T> {
    fn age_at(&self, now: Instant) -> Duration {
        self.restored_age
            .saturating_add(now.saturating_duration_since(self.fetched_at))
    }

    pub(crate) fn age(&self) -> Duration {
        self.age_at(Instant::now())
    }
}

pub(crate) struct SnapshotCache<K, V> {
    entries: BTreeMap<K, Timed<V>>,
    /// Latest writer ticket per key, drawn from one monotonic counter. A
    /// request captures its ticket before the network read; only the most
    /// recently issued ticket may insert, so an older response that finishes
    /// later can never replace a newer result. clear() drops the table so
    /// tickets from a cleared generation (for example another account) can no
    /// longer write at all.
    tickets: BTreeMap<K, u64>,
    next_ticket: u64,
}

impl<K: Ord + Clone, V> Default for SnapshotCache<K, V> {
    fn default() -> Self {
        Self {
            entries: BTreeMap::new(),
            tickets: BTreeMap::new(),
            next_ticket: 0,
        }
    }
}

impl<K: Ord + Clone, V> SnapshotCache<K, V> {
    pub fn fresh(&self, key: &K) -> Option<&Timed<V>> {
        self.entries
            .get(key)
            .filter(|entry| !entry.restored && entry.age() < CACHE_TTL)
    }

    pub fn any(&self, key: &K) -> Option<&Timed<V>> {
        self.entries.get(key)
    }

    /// Issue the writer ticket for a new request on this key. Call it before
    /// the network read starts.
    pub fn begin(&mut self, key: &K) -> u64 {
        self.next_ticket = self.next_ticket.wrapping_add(1);
        let ticket = self.next_ticket;
        self.tickets.insert(key.clone(), ticket);
        ticket
    }

    fn take_if_current(&mut self, key: &K, ticket: u64) -> bool {
        if self.tickets.get(key).copied() == Some(ticket) {
            self.tickets.remove(key);
            true
        } else {
            false
        }
    }

    /// Explicitly release a writer ticket when a caller abandons or migrates
    /// its key (e.g. after a silent-login generation bump).
    pub(crate) fn release_ticket(&mut self, key: &K, ticket: u64) {
        self.take_if_current(key, ticket);
    }

    #[cfg(test)]
    pub(crate) fn ticket_count(&self) -> usize {
        self.tickets.len()
    }

    /// Insert only when no newer request for the same key has started. The
    /// returned timestamp describes this response either way; a superseded
    /// caller reports its own result without touching the cached snapshot.
    pub fn insert_if_current(&mut self, key: K, ticket: u64, value: V) -> String {
        let timestamp = now_shanghai();
        if self.take_if_current(&key, ticket) {
            self.insert_with_timestamp(key, value, timestamp.clone());
        }
        timestamp
    }

    /// Test seeding helper: writes unconditionally, bypassing the ticket rule
    /// that production readers go through.
    #[cfg(test)]
    pub fn insert(&mut self, key: K, value: V) -> String {
        let timestamp = now_shanghai();
        self.insert_with_timestamp(key, value, timestamp.clone());
        timestamp
    }

    fn insert_with_timestamp(&mut self, key: K, value: V, timestamp: String) {
        let now = Instant::now();
        if self.entries.len() >= CAPACITY
            && !self.entries.contains_key(&key)
            && let Some(oldest) = self
                .entries
                .iter()
                .max_by_key(|(_, entry)| entry.age_at(now))
                .map(|(key, _)| key.clone())
        {
            self.entries.remove(&oldest);
        }
        self.entries.insert(
            key,
            Timed {
                fetched_at: now,
                timestamp,
                value,
                restored: false,
                restored_age: Duration::ZERO,
            },
        );
    }

    pub(super) fn entries(&self) -> impl Iterator<Item = (&K, &Timed<V>)> {
        self.entries.iter()
    }

    /// Rebind only after archive validation and current authenticated-owner checks.
    /// Disk values are fallback-only, never a fresh hit, and preserve source time.
    pub(super) fn restore(&mut self, key: K, value: V, timestamp: String, age: Duration) {
        if age >= CACHE_TTL || self.entries.contains_key(&key) {
            return;
        }
        self.insert_with_timestamp(key.clone(), value, timestamp);
        if let Some(entry) = self.entries.get_mut(&key) {
            entry.restored = true;
            entry.restored_age = age;
        }
    }

    pub fn clear(&mut self) {
        self.entries.clear();
        self.tickets.clear();
    }
}

impl<K: Ord + Clone, V: Clone> SnapshotCache<K, V> {
    /// Replace on success, including an empty value, unless a newer request
    /// for the same key started meanwhile. A failed read neither replaces nor
    /// refreshes the age of the fallback snapshot.
    pub fn resolve_current(
        &mut self,
        key: K,
        ticket: u64,
        result: Result<V, crate::AppError>,
    ) -> Result<super::DataOutcome<V>, crate::AppError> {
        match result {
            Ok(data) => {
                self.insert_if_current(key, ticket, data.clone());
                Ok(super::DataOutcome {
                    data,
                    failure: None,
                })
            }
            Err(error) => {
                self.take_if_current(&key, ticket);
                match self.any(&key) {
                    Some(entry)
                        if entry.restored
                            && (!error.allows_stale_snapshot() || entry.age() >= CACHE_TTL) =>
                    {
                        Err(error)
                    }
                    Some(entry) => Ok(super::DataOutcome {
                        data: entry.value.clone(),
                        failure: Some(error),
                    }),
                    None => Err(error),
                }
            }
        }
    }
}

pub(crate) async fn read_with_snapshot<K, V, F>(
    cache: &crate::foundation::mutex::Mutex<SnapshotCache<K, V>>,
    key: K,
    force: bool,
    read: F,
) -> Result<ginkgo_domain::ports::ReadSnapshot<V>, crate::AppError>
where
    K: Ord + Clone + Send + Sync,
    V: Clone + Send + Sync,
    F: std::future::Future<Output = Result<V, crate::AppError>>,
{
    read_with_snapshot_checked(cache, key, force, read, || Ok(())).await
}

pub(crate) async fn read_with_snapshot_checked<K, V, F, G>(
    cache: &crate::foundation::mutex::Mutex<SnapshotCache<K, V>>,
    key: K,
    force: bool,
    read: F,
    check: G,
) -> Result<ginkgo_domain::ports::ReadSnapshot<V>, crate::AppError>
where
    K: Ord + Clone + Send + Sync,
    V: Clone + Send + Sync,
    F: std::future::Future<Output = Result<V, crate::AppError>>,
    G: FnOnce() -> Result<(), crate::AppError>,
{
    if !force && let Some(entry) = cache.lock().fresh(&key) {
        return Ok(ginkgo_domain::ports::ReadSnapshot {
            data: entry.value.clone(),
            fetched_at: entry.timestamp.clone(),
            from_cache: true,
            stale: false,
            failure: None,
        });
    }
    let ticket = cache.lock().begin(&key);
    let result = read.await;
    check()?;
    let mut cache = cache.lock();
    match result {
        Ok(data) => {
            let fetched_at = cache.insert_if_current(key, ticket, data.clone());
            Ok(ginkgo_domain::ports::ReadSnapshot {
                data,
                fetched_at,
                from_cache: false,
                stale: false,
                failure: None,
            })
        }
        Err(error) => {
            cache.take_if_current(&key, ticket);
            match cache.any(&key) {
                Some(entry)
                    if entry.restored
                        && (!error.allows_stale_snapshot() || entry.age() >= CACHE_TTL) =>
                {
                    Err(error)
                }
                Some(entry) => Ok(ginkgo_domain::ports::ReadSnapshot {
                    data: entry.value.clone(),
                    fetched_at: entry.timestamp.clone(),
                    from_cache: true,
                    stale: true,
                    failure: Some(error),
                }),
                None => Err(error),
            }
        }
    }
}

pub(crate) fn now_shanghai() -> String {
    let now: DateTime<Utc> = SystemTime::now().into();
    now.with_timezone(&chrono_tz::Asia::Shanghai).to_rfc3339()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_the_latest_issued_ticket_writes_its_key() {
        let mut cache = SnapshotCache::<String, i32>::default();
        let stale = cache.begin(&"scope".to_owned());
        let latest = cache.begin(&"scope".to_owned());
        cache.insert_if_current("scope".into(), latest, 2);
        assert_eq!(cache.any(&"scope".into()).expect("latest result").value, 2);
        // The older request finishing late must neither replace the value nor
        // refresh its age.
        let before = cache
            .any(&"scope".into())
            .map(|entry| entry.timestamp.clone());
        cache.insert_if_current("scope".into(), stale, 1);
        let entry = cache.any(&"scope".into()).expect("kept snapshot");
        assert_eq!(entry.value, 2);
        assert_eq!(Some(&entry.timestamp), before.as_ref());

        // An independent key is unaffected by the other key's tickets.
        let other = cache.begin(&"other".to_owned());
        cache.insert_if_current("other".into(), other, 7);
        assert_eq!(cache.any(&"other".into()).expect("other").value, 7);
    }

    #[test]
    fn clear_also_resets_writer_tickets() {
        let mut cache = SnapshotCache::<String, i32>::default();
        let ticket = cache.begin(&"scope".to_owned());
        cache.clear();
        // Tickets come from one monotonic counter, so a cleared generation's
        // in-flight ticket can never collide with a later request's.
        let fresh = cache.begin(&"scope".to_owned());
        assert_ne!(fresh, ticket);
        cache.insert_if_current("scope".into(), ticket, 1);
        assert!(cache.any(&"scope".into()).is_none());
        cache.insert_if_current("scope".into(), fresh, 1);
        assert_eq!(cache.any(&"scope".into()).expect("current").value, 1);
    }

    #[tokio::test]
    async fn settled_requests_release_tickets_without_letting_old_writers_through() {
        let cache = crate::foundation::mutex::Mutex::new(SnapshotCache::<String, i32>::default());
        for key in 0..CAPACITY * 2 {
            read_with_snapshot(&cache, key.to_string(), true, async move { Ok(key as i32) })
                .await
                .expect("successful read");
        }
        assert_eq!(cache.lock().entries.len(), CAPACITY);
        assert!(cache.lock().tickets.is_empty());

        let failure_key = "failure".to_owned();
        let error = read_with_snapshot(&cache, failure_key, true, async {
            Err(crate::AppError::unavailable())
        })
        .await
        .expect_err("no snapshot exists yet");
        assert_eq!(error, crate::AppError::unavailable());
        assert!(cache.lock().tickets.is_empty());

        let key = "scope".to_owned();
        let old = cache.lock().begin(&key);
        let latest = cache.lock().begin(&key);
        cache.lock().insert_if_current(key.clone(), latest, 2);
        assert!(cache.lock().tickets.is_empty());
        cache.lock().insert_if_current(key.clone(), old, 1);
        cache.lock().insert_if_current(key.clone(), latest, 3);
        assert_eq!(cache.lock().any(&key).unwrap().value, 2);
    }

    #[test]
    fn failed_refresh_retains_value_age_and_error_but_successful_empty_replaces_it() {
        let mut cache = SnapshotCache::<String, Vec<i32>>::default();
        let key = "scope".to_owned();
        cache.insert(key.clone(), vec![7]);
        let entry = cache.entries.get_mut(&key).expect("snapshot");
        entry.restored_age = CACHE_TTL;
        let fetched_at = entry.fetched_at;
        let timestamp = entry.timestamp.clone();
        let error = crate::AppError::session_expired();
        let ticket = cache.begin(&key);

        let retained = cache
            .resolve_current(key.clone(), ticket, Err(error.clone()))
            .expect("fallback");
        assert_eq!(retained.data, vec![7]);
        assert_eq!(retained.failure, Some(error.clone()));
        let entry = cache.any(&key).expect("retained snapshot");
        assert_eq!(entry.fetched_at, fetched_at);
        assert_eq!(entry.timestamp, timestamp);
        assert!(cache.fresh(&key).is_none());
        let other_ticket = cache.begin(&"other".to_owned());
        assert_eq!(
            cache
                .resolve_current("other".into(), other_ticket, Err(error.clone()))
                .expect_err("no fallback"),
            error
        );

        let empty_ticket = cache.begin(&key);
        let empty = cache
            .resolve_current(key.clone(), empty_ticket, Ok(vec![]))
            .expect("empty success");
        assert!(empty.data.is_empty());
        assert!(empty.failure.is_none());
        assert!(cache
            .fresh(&key)
            .expect("fresh empty snapshot")
            .value
            .is_empty());
    }

    #[tokio::test]
    async fn read_with_snapshot_preserves_success_and_fallback_metadata() {
        let cache = crate::foundation::mutex::Mutex::new(SnapshotCache::<String, i32>::default());
        let key = "scope".to_owned();
        let fresh = read_with_snapshot(&cache, key.clone(), false, async { Ok(7) })
            .await
            .expect("network success");
        assert_eq!(fresh.data, 7);
        assert!(!fresh.from_cache);
        assert!(!fresh.stale);
        assert!(fresh.failure.is_none());

        let cached = read_with_snapshot(&cache, key.clone(), false, async {
            Err(crate::AppError::unavailable())
        })
        .await
        .expect("fresh cache");
        assert_eq!(cached.data, 7);
        assert!(cached.from_cache);
        assert!(!cached.stale);
        assert_eq!(cached.fetched_at, fresh.fetched_at);

        let original_time = cached.fetched_at.clone();
        let fallback = read_with_snapshot(&cache, key, true, async {
            Err(crate::AppError::unavailable())
        })
        .await
        .expect("stale fallback");
        assert_eq!(fallback.data, 7);
        assert!(fallback.from_cache);
        assert!(fallback.stale);
        assert_eq!(fallback.fetched_at, original_time);
        assert_eq!(fallback.failure, Some(crate::AppError::unavailable()));
    }

    #[test]
    fn restored_snapshot_allows_network_unreachable_but_not_auth_failure() {
        let mut cache = SnapshotCache::<String, i32>::default();
        let key = "scope".to_owned();
        cache.restore(key.clone(), 7, now_shanghai(), Duration::from_secs(1));
        let original_time = cache.any(&key).unwrap().timestamp.clone();

        for error in [
            crate::AppError::unavailable(),
            crate::AppError::network_unreachable(),
        ] {
            let ticket = cache.begin(&key);
            let retained = cache
                .resolve_current(key.clone(), ticket, Err(error.clone()))
                .expect("transient failures use a valid restored snapshot");
            assert_eq!(retained.data, 7);
            assert_eq!(retained.failure, Some(error));
            assert_eq!(cache.any(&key).unwrap().timestamp, original_time);
        }

        let ticket = cache.begin(&key);
        assert_eq!(
            cache
                .resolve_current(key, ticket, Err(crate::AppError::session_expired()))
                .expect_err("authentication failures never use restored data")
                .code,
            crate::ErrorCode::SessionExpired
        );
    }

    #[tokio::test]
    async fn checked_read_rejects_before_cache_write_or_fallback() {
        let cache = crate::foundation::mutex::Mutex::new(SnapshotCache::<String, i32>::default());
        let key = "scope".to_owned();
        cache.lock().insert(key.clone(), 1);
        let error = read_with_snapshot_checked(&cache, key.clone(), true, async { Ok(2) }, || {
            Err(crate::AppError::session_expired())
        })
        .await
        .expect_err("changed account must not publish");
        assert_eq!(error, crate::AppError::session_expired());
        assert_eq!(cache.lock().any(&key).expect("old snapshot").value, 1);
    }

    #[test]
    fn expiry_retains_fallback_and_capacity_evicts_oldest_not_lexical_key() {
        let mut cache = SnapshotCache::<String, i32>::default();
        cache.insert("z-oldest".into(), 7);
        let old = cache.entries.get_mut("z-oldest").expect("entry");
        old.restored_age = CACHE_TTL;
        let timestamp = old.timestamp.clone();
        assert!(cache.fresh(&"z-oldest".into()).is_none());
        assert_eq!(
            cache.any(&"z-oldest".into()).expect("fallback").timestamp,
            timestamp
        );
        for i in 0..CAPACITY {
            cache.insert(format!("a-{i}"), i as i32);
        }
        assert_eq!(cache.entries.len(), CAPACITY);
        assert!(cache.any(&"z-oldest".into()).is_none());
        cache.insert("a-0".into(), 99);
        assert_eq!(cache.entries.len(), CAPACITY);
        assert_eq!(cache.fresh(&"a-0".into()).expect("replacement").value, 99);
        cache.clear();
        assert!(cache.any(&"a-0".into()).is_none());
    }

    #[test]
    fn restore_age_exceeding_uptime_never_panics_and_preserves_ttl_expiry() {
        let mut cache = SnapshotCache::<String, i32>::default();
        // Huge age exceeding both system uptime and CACHE_TTL is rejected safely.
        cache.restore(
            "too-old".into(),
            1,
            now_shanghai(),
            Duration::from_secs(10_000_000),
        );
        assert!(cache.any(&"too-old".into()).is_none());

        // Age below CACHE_TTL (which can still exceed system uptime right after boot)
        // is tracked via `restored_age` without `Instant::now() - age`.
        let key = "near-expiry".to_owned();
        cache.restore(
            key.clone(),
            42,
            now_shanghai(),
            CACHE_TTL - Duration::from_secs(1),
        );
        assert!(
            cache.fresh(&key).is_none(),
            "restored entries are fallback-only"
        );
        let ticket = cache.begin(&key);
        let fallback = cache
            .resolve_current(key.clone(), ticket, Err(crate::AppError::unavailable()))
            .expect("still within TTL before expiry");
        assert_eq!(fallback.data, 42);

        // Once total age reaches/exceeds CACHE_TTL (even with huge restored_age),
        // fallback expires cleanly without panicking.
        cache.entries.get_mut(&key).expect("entry").restored_age = Duration::from_secs(10_000_000);
        let ticket = cache.begin(&key);
        assert_eq!(
            cache
                .resolve_current(key, ticket, Err(crate::AppError::unavailable()))
                .expect_err("expired restored snapshot must not be served")
                .code,
            crate::ErrorCode::ServiceUnavailable
        );
    }
}
