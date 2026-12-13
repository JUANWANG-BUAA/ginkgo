use super::SchoolClient;
use crate::{
    adapters::cgyy_http, auth::CredentialVault, codecs::cgyy, foundation::http::HttpTransport,
    AppError, ErrorCode,
};
pub use ginkgo_domain::ports::CgyyOutcome;
use ginkgo_domain::ports::*;
use ginkgo_domain::ports::{CgyyData, CgyyQuery};
impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    pub(super) async fn cgyy_token(&self, renew: bool) -> Result<String, AppError> {
        let owner = self.account_owner()?;
        if !renew
            && let Some(token) =
                self.with_owner_module_tokens(&owner, |tokens| tokens.cgyy_token.clone())?
        {
            return Ok(token);
        }
        // Single-flight gate prevents concurrent CGYY reads from stampeding
        // cgyy_http::login and credential vault loads.
        let _gate = self.modules.cgyy_token_gate.lock().await;
        if !renew
            && let Some(token) =
                self.with_owner_module_tokens(&owner, |tokens| tokens.cgyy_token.clone())?
        {
            return Ok(token);
        }
        self.check_account_owner(&owner)?;
        let credentials = {
            let _vault_gate = self.credential_vault_gate.lock().await;
            let vault = std::sync::Arc::clone(&self.vault);
            let account = owner.account.clone();
            tokio::task::spawn_blocking(move || vault.load(&account))
                .await
                .map_err(|_| AppError::credential_store())??
        };
        self.check_account_owner(&owner)?;
        let token = cgyy_http::login(&self.session, credentials.as_ref()).await?;
        self.with_owner_module_tokens(&owner, |tokens| {
            tokens.cgyy_token = Some(token.clone());
        })?;
        Ok(token)
    }

    fn invalidate_cgyy_token(
        &self,
        owner: &super::session_service::AccountOwner,
        rejected: Option<&str>,
    ) -> Result<(), AppError> {
        self.with_owner_module_tokens(owner, |tokens| {
            if let Some(rejected) = rejected
                && tokens.cgyy_token.as_deref() == Some(rejected)
            {
                tokens.cgyy_token = None;
            }
        })
    }
}
impl<T: HttpTransport + Send + Sync, V: CredentialVault> CgyySource for SchoolClient<T, V> {
    async fn load_cgyy(&self, query: CgyyQuery, force: bool) -> Result<CgyyOutcome, AppError> {
        let (kind, site, date) = match &query {
            CgyyQuery::Venues => ("venues", 0, ""),
            CgyyQuery::Day { site_id, date } => ("day", *site_id, date.as_str()),
            CgyyQuery::Orders => ("orders", 0, ""),
            CgyyQuery::Order { order_id } => ("order", *order_id, ""),
            CgyyQuery::LockCode => ("lockCode", 0, ""),
        };
        if kind == "day"
            && (site <= 0 || chrono::NaiveDate::parse_from_str(date, "%Y-%m-%d").is_err())
        {
            return Err(AppError::invalid());
        }
        if kind == "order" && site <= 0 {
            return Err(AppError::invalid());
        }
        let owner = if kind != "venues" {
            Some(self.account_owner()?)
        } else {
            None
        };
        if matches!(query, CgyyQuery::Order { .. } | CgyyQuery::LockCode) {
            let owner = owner.as_ref().ok_or_else(AppError::session_expired)?;
            let (value, _) = self.load_booking_read(owner, kind, site, date).await?;
            self.check_account_owner(owner)?;
            let data = if kind == "order" {
                CgyyData::Order(cgyy::order(&value)?)
            } else {
                CgyyData::LockCode(cgyy::lock_code(&value)?)
            };
            return Ok(CgyyOutcome {
                data,
                failure: None,
            });
        }
        let key = format!("{kind}:{site}:{date}");
        if !force && let Some(entry) = self.modules.snapshots.cgyy.lock().fresh(&key) {
            return Ok(CgyyOutcome {
                data: entry.value.clone(),
                failure: None,
            });
        }
        let ticket = self.modules.snapshots.cgyy.lock().begin(&key);
        let result = async {
            let token = if kind == "venues" {
                None
            } else {
                Some(self.cgyy_token(false).await?)
            };
            if let Some(owner) = owner.as_ref() {
                self.check_account_owner(owner)?;
            }
            let mut result =
                cgyy_http::load(&self.session, kind, site, date, token.as_deref()).await;
            if let Some(owner) = owner.as_ref() {
                self.check_account_owner(owner)?;
            }
            if kind != "venues"
                && result
                    .as_ref()
                    .is_err_and(|e| e.code == ErrorCode::SessionExpired)
            {
                let owner = owner.as_ref().ok_or_else(AppError::session_expired)?;
                self.invalidate_cgyy_token(owner, token.as_deref())?;
                result = match self.cgyy_token(false).await {
                    Ok(token) => {
                        self.check_account_owner(owner)?;
                        cgyy_http::load(&self.session, kind, site, date, Some(&token)).await
                    }
                    Err(e) => Err(e),
                };
                self.check_account_owner(owner)?;
            }
            let value = result?;
            match kind {
                "venues" => Ok(CgyyData::Venues(cgyy::sites(&value)?)),
                "day" => Ok(CgyyData::Day(cgyy::day(&value, site, date)?)),
                _ => Ok(CgyyData::Orders(cgyy::orders(&value)?)),
            }
        }
        .await;
        if let Some(owner) = owner.as_ref() {
            self.check_account_owner(owner)?;
        }
        self.modules
            .snapshots
            .cgyy
            .lock()
            .resolve_current(key, ticket, result)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{
        auth::{session::Session, vault::MemoryVault, UserProfile},
        foundation::http::{HttpRequest, HttpResponse, TransportError},
        test_support::MockTransport,
    };
    use std::sync::Arc;

    fn profile(id: &str, name: &str) -> UserProfile {
        UserProfile {
            school_id: id.into(),
            name: name.into(),
        }
    }

    struct PausingTransport {
        inner: MockTransport,
        entered: Arc<tokio::sync::Notify>,
        resume: Arc<tokio::sync::Notify>,
    }
    impl HttpTransport for PausingTransport {
        async fn send(&self, request: HttpRequest) -> Result<HttpResponse, TransportError> {
            if request.url.contains("/api/orders/mine") {
                self.entered.notify_one();
                self.resume.notified().await;
            }
            self.inner.send(request).await
        }
    }

    #[tokio::test]
    async fn authenticated_load_cgyy_rejects_account_switch_before_returning_or_caching() {
        let entered = Arc::new(tokio::sync::Notify::new());
        let resume = Arc::new(tokio::sync::Notify::new());
        let service = SchoolClient::new(
            Session::new(PausingTransport {
                inner: MockTransport::with_responses(vec![HttpResponse::new(
                    200,
                    "https://cgyy.buaa.edu.cn/venue-zhjs-server/api/orders/mine",
                    r#"{"code":200,"data":{"content":[],"totalElements":0}}"#,
                )]),
                entered: entered.clone(),
                resume: resume.clone(),
            }),
            MemoryVault::default(),
        );
        service.set_authenticated("sy2501001".into(), profile("sy2501001", "李文"));
        service.with_module_tokens(|tokens| tokens.cgyy_token = Some("tok-a".into()));

        let (result, ()) = tokio::join!(service.load_cgyy(CgyyQuery::Orders, true), async {
            entered.notified().await;
            service.set_authenticated("sy2501002".into(), profile("sy2501002", "张三"));
            resume.notify_one();
        });
        let err = match result {
            Err(err) => err,
            Ok(_) => panic!("account switch must reject read"),
        };
        assert_eq!(err.code, ErrorCode::SessionExpired);
        assert!(
            service
                .modules
                .snapshots
                .cgyy
                .lock()
                .any(&"orders:0:".to_owned())
                .is_none(),
            "rejected read must not populate cache"
        );
    }

    #[tokio::test]
    async fn invalidate_cgyy_token_uses_cas_compare_and_preserves_concurrent_fresh_token() {
        let transport = MockTransport::default();
        let service = SchoolClient::new(Session::new(transport.clone()), MemoryVault::default());
        service.set_authenticated("sy2501001".into(), profile("sy2501001", "李文"));
        let owner = service.account_owner().expect("owner");

        // Concurrent peer already refreshed to `fresh-tok`; stale `old-tok` must not wipe it.
        service.with_module_tokens(|tokens| tokens.cgyy_token = Some("fresh-tok".into()));
        service
            .invalidate_cgyy_token(&owner, Some("old-tok"))
            .expect("same owner");
        assert_eq!(
            service.with_module_tokens(|tokens| tokens.cgyy_token.clone()),
            Some("fresh-tok".into())
        );
        assert_eq!(
            service.cgyy_token(false).await.expect("reuse fresh token"),
            "fresh-tok"
        );
        assert_eq!(transport.request_count(), 0);

        // Matching failed token is cleared.
        service
            .invalidate_cgyy_token(&owner, Some("fresh-tok"))
            .expect("clear matching token");
        assert!(service.with_module_tokens(|tokens| tokens.cgyy_token.is_none()));

        // Account switch rejects invalidation and leaves new account's token untouched.
        service.set_authenticated("sy2501002".into(), profile("sy2501002", "张三"));
        service.with_module_tokens(|tokens| tokens.cgyy_token = Some("new-account-tok".into()));
        assert_eq!(
            service
                .invalidate_cgyy_token(&owner, Some("new-account-tok"))
                .expect_err("stale owner rejected")
                .code,
            ErrorCode::SessionExpired
        );
        assert_eq!(
            service.with_module_tokens(|tokens| tokens.cgyy_token.clone()),
            Some("new-account-tok".into())
        );
    }

    #[tokio::test]
    async fn concurrent_cgyy_token_acquisitions_are_serialized_and_offload_vault_load() {
        use crate::auth::{CredentialSource, Credentials};
        use std::sync::atomic::{AtomicUsize, Ordering};

        struct CountingVault {
            loads: Arc<AtomicUsize>,
            caller_thread: std::thread::ThreadId,
            offloaded_to_blocking_thread: Arc<std::sync::atomic::AtomicBool>,
        }
        impl CredentialSource for CountingVault {
            fn load(&self, _account: &str) -> Result<Option<Credentials>, AppError> {
                self.loads.fetch_add(1, Ordering::SeqCst);
                self.offloaded_to_blocking_thread.store(
                    std::thread::current().id() != self.caller_thread,
                    Ordering::SeqCst,
                );
                Ok(None)
            }
        }
        impl CredentialVault for CountingVault {
            fn save(&self, _account: &str, _credentials: &Credentials) -> Result<(), AppError> {
                Ok(())
            }
            fn delete(&self, _account: &str) -> Result<(), AppError> {
                Ok(())
            }
            fn accounts(&self) -> Result<Vec<String>, AppError> {
                Ok(vec![])
            }
        }

        struct GateTransport {
            inner: MockTransport,
            entered: Arc<tokio::sync::Notify>,
            resume: Arc<tokio::sync::Notify>,
        }
        impl HttpTransport for GateTransport {
            async fn send(&self, request: HttpRequest) -> Result<HttpResponse, TransportError> {
                if request.url.contains("/sso/manageLogin") {
                    self.entered.notify_one();
                    self.resume.notified().await;
                }
                self.inner.send(request).await
            }
        }

        let loads = Arc::new(AtomicUsize::new(0));
        let offloaded_to_blocking_thread = Arc::new(std::sync::atomic::AtomicBool::new(false));
        let entered = Arc::new(tokio::sync::Notify::new());
        let resume = Arc::new(tokio::sync::Notify::new());
        let inner = MockTransport::with_responses(vec![
            HttpResponse::new(
                200,
                "https://cgyy.buaa.edu.cn/venue-zhjs-server/sso/manageLogin",
                "ok",
            )
            .with_set_cookie("sso_buaa_zhjs_token=sso-1; Path=/"),
            HttpResponse::new(
                200,
                "https://cgyy.buaa.edu.cn/venue-zhjs-server/api/login",
                r#"{"code":200,"data":{"token":{"access_token":"single-flight-tok"}}}"#,
            ),
        ]);
        let service = SchoolClient::new(
            Session::new(GateTransport {
                inner: inner.clone(),
                entered: entered.clone(),
                resume: resume.clone(),
            }),
            CountingVault {
                loads: loads.clone(),
                caller_thread: std::thread::current().id(),
                offloaded_to_blocking_thread: offloaded_to_blocking_thread.clone(),
            },
        );
        service.set_authenticated("sy2501001".into(), profile("sy2501001", "李文"));

        let (first, second, ()) = tokio::join!(
            service.cgyy_token(false),
            async {
                entered.notified().await;
                let fut = service.cgyy_token(false);
                resume.notify_one();
                fut.await
            },
            async {}
        );
        assert_eq!(first.expect("first token"), "single-flight-tok");
        assert_eq!(second.expect("reused token"), "single-flight-tok");
        assert_eq!(loads.load(Ordering::SeqCst), 1, "single-flight vault load");
        assert_eq!(inner.request_count(), 2, "single-flight CGYY login");
        assert!(
            offloaded_to_blocking_thread.load(Ordering::SeqCst),
            "vault.load must run on spawn_blocking worker, not the async worker thread"
        );
    }
}
