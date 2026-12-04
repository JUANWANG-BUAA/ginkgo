//! On-demand student income service: no snapshot persistence, no logs, strict owner checks.
use super::{session_service::SchoolClient, AppError};
use crate::{adapters::finance_http, auth::CredentialVault, foundation::http::HttpTransport};
use ginkgo_domain::{features::finance::FinanceIncomeReport, ports::FinanceIncomeSource};

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    async fn read_finance_incomes_once(
        &self,
        owner: &super::session_service::AccountOwner,
    ) -> Result<FinanceIncomeReport, AppError> {
        let credential = finance_http::authenticate(&self.session, &owner.account).await?;
        self.check_account_owner(owner)?;
        let (entries, total) = finance_http::fetch_all_pages(&self.session, &credential, || {
            self.check_account_owner(owner)
        })
        .await?;
        self.check_account_owner(owner)?;
        Ok(FinanceIncomeReport {
            entries,
            total,
            fetched_at: super::cache::now_shanghai(),
        })
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> FinanceIncomeSource
    for SchoolClient<T, V>
{
    async fn finance_incomes(&self) -> Result<FinanceIncomeReport, AppError> {
        let mut owner = self.account_owner()?;
        let first = self.read_finance_incomes_once(&owner).await;
        match first {
            Err(error) if error.detail.as_deref() == Some("webvpn_login_required") => {
                self.check_account_owner(&owner)?;
                self.ensure_webvpn_session().await?;
                self.check_account_owner(&owner)?;
                self.read_finance_incomes_once(&owner).await
            }
            Err(error)
                if error.detail.is_none() && error.code == crate::ErrorCode::SessionExpired =>
            {
                self.check_account_owner(&owner)?;
                self.silent_login().await?;
                // Silent recovery increments identity generation once for the
                // same account; a sign-out or account switch still fails closed.
                owner.generation = owner.generation.wrapping_add(1);
                self.check_account_owner(&owner)?;
                self.read_finance_incomes_once(&owner).await
            }
            other => {
                self.check_account_owner(&owner)?;
                other
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{
        auth::{
            session::Session, vault::MemoryVault, Credentials, UserProfile, LOGIN_URL,
            UC_ACTIVATION_URL, UC_STATUS_URL,
        },
        foundation::http::{HttpRequest, HttpResponse, TransportError},
        test_support::MockTransport,
        ErrorCode,
    };
    use ginkgo_domain::ports::SessionSource;
    use std::sync::Arc;

    const FORM_PAGE: &str = r#"<html><form action="/login" method="post"><input type="hidden" name="execution" value="e1s1" /></form></html>"#;

    fn silent_login_responses(account: &str, name: &str) -> Vec<HttpResponse> {
        vec![
            HttpResponse::new(200, UC_STATUS_URL, r#"{"code":10600,"data":null}"#),
            HttpResponse::new(200, LOGIN_URL, FORM_PAGE),
            HttpResponse::new(302, LOGIN_URL, "")
                .with_header("Location", "https://sso.buaa.edu.cn/login?ticket=ST-1")
                .with_set_cookie("CASTGC=TGT-fin; Path=/; Secure; HttpOnly"),
            HttpResponse::new(200, "https://sso.buaa.edu.cn/login?ticket=ST-1", "ok"),
            HttpResponse::new(200, UC_ACTIVATION_URL, ""),
            HttpResponse::new(
                200,
                UC_STATUS_URL,
                serde_json::json!({"code":0,"data":{"schoolid":account,"name":name}}).to_string(),
            ),
        ]
    }

    #[tokio::test]
    async fn silent_login_recovery_refreshes_owner_generation_and_succeeds() {
        let mut responses = vec![HttpResponse::new(401, finance_http::PORTAL_START, "")];
        responses.extend(silent_login_responses("sy2501001", "李文"));
        responses.extend([
            HttpResponse::new(200, "https://icw.buaa.edu.cn/Newindex.aspx", "ok"),
            HttpResponse::new(302, finance_http::JUMP_URL, "").with_header(
                "Location",
                "https://chaxun.icw.buaa.edu.cn/gxzhcxzhb/login?Userid=sy2501001&Cypt=c&Stamp=1",
            ),
            HttpResponse::new(
                200,
                finance_http::API_LOGIN_URL,
                r#"{"code":200,"data":{"token":"fin-tok"}}"#,
            ),
            HttpResponse::new(
                200,
                finance_http::API_SRCX_URL,
                r#"{"code":200,"data":{"mx":[{"lsh":"1","ffxmmc":"奖学金","je":"100.00","se":"0.00","sfje":"100.00"}],"total":1}}"#,
            ),
        ]);
        let vault = MemoryVault::with(
            "sy2501001",
            Credentials {
                username: "sy2501001".into(),
                password: "secret".into(),
                captcha_text: None,
            },
        );
        let service = SchoolClient::new(
            Session::new(MockTransport::with_responses(responses)),
            vault,
        );
        service.set_route(crate::services::RoutePreference::Direct);
        service.set_authenticated(
            "sy2501001".into(),
            UserProfile {
                school_id: "sy2501001".into(),
                name: "李文".into(),
            },
        );
        let before_gen = service.account_owner().unwrap().generation;

        let report = service
            .finance_incomes()
            .await
            .expect("retry after silent_login must succeed");
        assert_eq!(report.total, 1);
        assert_eq!(report.entries.len(), 1);
        assert_eq!(report.entries[0].net_minor, Some(10000));
        assert_eq!(
            service.account_owner().unwrap().generation,
            before_gen.wrapping_add(1)
        );
    }

    struct PausingFinanceTransport {
        inner: MockTransport,
        entered: Arc<tokio::sync::Notify>,
        resume: Arc<tokio::sync::Notify>,
    }
    impl HttpTransport for PausingFinanceTransport {
        async fn send(&self, request: HttpRequest) -> Result<HttpResponse, TransportError> {
            if request.url == finance_http::PORTAL_START {
                self.entered.notify_one();
                self.resume.notified().await;
            }
            self.inner.send(request).await
        }
    }

    #[tokio::test]
    async fn account_switch_during_finance_read_is_rejected() {
        let entered = Arc::new(tokio::sync::Notify::new());
        let resume = Arc::new(tokio::sync::Notify::new());
        let service = SchoolClient::new(
            Session::new(PausingFinanceTransport {
                inner: MockTransport::with_responses(vec![HttpResponse::new(
                    401,
                    finance_http::PORTAL_START,
                    "",
                )]),
                entered: entered.clone(),
                resume: resume.clone(),
            }),
            MemoryVault::with(
                "sy2501001",
                Credentials {
                    username: "sy2501001".into(),
                    password: "secret".into(),
                    captcha_text: None,
                },
            ),
        );
        service.set_route(crate::services::RoutePreference::Direct);
        service.set_authenticated(
            "sy2501001".into(),
            UserProfile {
                school_id: "sy2501001".into(),
                name: "李文".into(),
            },
        );

        let (result, ()) = tokio::join!(service.finance_incomes(), async {
            entered.notified().await;
            service.set_authenticated(
                "sy2501002".into(),
                UserProfile {
                    school_id: "sy2501002".into(),
                    name: "张三".into(),
                },
            );
            resume.notify_one();
        });
        assert_eq!(
            result.expect_err("account switch must fail closed").code,
            ErrorCode::SessionExpired
        );
    }
}
