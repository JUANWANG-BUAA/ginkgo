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
        {
            let identity = self.identity.lock();
            if identity.generation != owner.generation {
                return Err(AppError::session_expired());
            }
            if !renew {
                if let Some(token) = identity.cgyy_token.clone() {
                    return Ok(token);
                }
            }
        }
        let credentials = self.vault.load(&owner.account)?;
        let token = cgyy_http::login(&self.session, credentials.as_ref()).await?;
        self.check_account_owner(&owner)?;
        let mut identity = self.identity.lock();
        // Recheck while holding the publication lock.
        if identity.generation != owner.generation {
            return Err(AppError::session_expired());
        }
        identity.cgyy_token = Some(token.clone());
        Ok(token)
    }

    fn invalidate_cgyy_token(
        &self,
        owner: &super::session_service::AccountOwner,
        rejected: Option<&str>,
    ) -> Result<(), AppError> {
        let mut identity = self.identity.lock();
        if identity.generation != owner.generation
            || !identity
                .authenticated
                .as_ref()
                .is_some_and(|user| user.account == owner.account)
        {
            return Err(AppError::session_expired());
        }
        if let Some(rejected) = rejected {
            if identity.cgyy_token.as_deref() == Some(rejected) {
                identity.cgyy_token = None;
            }
        }
        Ok(())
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
        if !force {
            if let Some(entry) = self.snapshots.cgyy.lock().fresh(&key) {
                return Ok(CgyyOutcome {
                    data: entry.value.clone(),
                    failure: None,
                });
            }
        }
        let ticket = self.snapshots.cgyy.lock().begin(&key);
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
        self.snapshots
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
        service.identity.lock().cgyy_token = Some("tok-a".into());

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
        service.identity.lock().cgyy_token = Some("fresh-tok".into());
        service
            .invalidate_cgyy_token(&owner, Some("old-tok"))
            .expect("same owner");
        assert_eq!(
            service.identity.lock().cgyy_token.as_deref(),
            Some("fresh-tok")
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
        assert!(service.identity.lock().cgyy_token.is_none());

        // Account switch rejects invalidation and leaves new account's token untouched.
        service.set_authenticated("sy2501002".into(), profile("sy2501002", "张三"));
        service.identity.lock().cgyy_token = Some("new-account-tok".into());
        assert_eq!(
            service
                .invalidate_cgyy_token(&owner, Some("new-account-tok"))
                .expect_err("stale owner rejected")
                .code,
            ErrorCode::SessionExpired
        );
        assert_eq!(
            service.identity.lock().cgyy_token.as_deref(),
            Some("new-account-tok")
        );
    }
}
