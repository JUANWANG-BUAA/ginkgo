//! Read-only teaching evaluation status service with 5-minute snapshot cache.
//! Never submits evaluation forms; preserves stale snapshot on transient failure.
use super::{session_service::SchoolClient, AppError};
use crate::{adapters::evaluation_http, auth::CredentialVault, foundation::http::HttpTransport};
use ginkgo_domain::{
    features::evaluation::TeachingEvaluationReport,
    ports::{TeachingEvaluationOutcome, TeachingEvaluationSource},
};

use std::sync::atomic::{AtomicU64, Ordering};

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    async fn fetch_teaching_evaluation_with_recovery(
        &self,
        account: &str,
        expected_generation: &AtomicU64,
    ) -> Result<TeachingEvaluationReport, AppError> {
        let current_owner = || super::session_service::AccountOwner {
            account: account.to_owned(),
            generation: expected_generation.load(Ordering::Acquire),
        };
        let canonical_id = self
            .identity
            .lock()
            .authenticated
            .as_ref()
            .filter(|u| u.account == account)
            .map(|u| u.profile.school_id.trim().to_owned())
            .filter(|s| !s.is_empty())
            .unwrap_or_else(|| account.to_owned());
        let first = evaluation_http::load(&self.session, &canonical_id, || {
            self.check_account_owner(&current_owner())
        })
        .await;
        match first {
            Err(err) if err.detail.as_deref() == Some("webvpn_login_required") => {
                self.check_account_owner(&current_owner())?;
                self.ensure_webvpn_session().await?;
                self.check_account_owner(&current_owner())?;
                evaluation_http::load(&self.session, &canonical_id, || {
                    self.check_account_owner(&current_owner())
                })
                .await
            }
            Err(err) if err.detail.is_none() && err.code == crate::ErrorCode::SessionExpired => {
                let owner = current_owner();
                self.check_account_owner(&owner)?;
                self.silent_login().await?;
                // Silent recovery increments identity generation once for the
                // same account; a sign-out or account switch still fails closed.
                let next_gen = owner.generation.wrapping_add(1);
                let next_owner = super::session_service::AccountOwner {
                    account: account.to_owned(),
                    generation: next_gen,
                };
                self.check_account_owner(&next_owner)?;
                expected_generation.store(next_gen, Ordering::Release);
                evaluation_http::load(&self.session, &canonical_id, || {
                    self.check_account_owner(&current_owner())
                })
                .await
            }
            other => other,
        }
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> TeachingEvaluationSource
    for SchoolClient<T, V>
{
    async fn load_teaching_evaluation(
        &self,
        force_refresh: bool,
    ) -> Result<TeachingEvaluationOutcome, AppError> {
        let initial_owner = self.account_owner()?;
        let key = initial_owner.account.to_ascii_lowercase();
        let account = initial_owner.account;
        let expected_generation = AtomicU64::new(initial_owner.generation);
        super::cache::read_with_snapshot_checked(
            &self.snapshots.evaluation,
            key,
            force_refresh,
            self.fetch_teaching_evaluation_with_recovery(&account, &expected_generation),
            || {
                self.check_account_owner(&super::session_service::AccountOwner {
                    account: account.clone(),
                    generation: expected_generation.load(Ordering::Acquire),
                })
            },
        )
        .await
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{
        auth::{
            session::{RouteMode, Session},
            vault::MemoryVault,
            Credentials, UserProfile, LOGIN_URL, UC_ACTIVATION_URL, UC_STATUS_URL,
        },
        foundation::http::{HttpRequest, HttpResponse, TransportError},
        test_support::MockTransport,
        ErrorCode,
    };
    use std::sync::Arc;

    const FORM_PAGE: &str = r#"<html><form action="/login" method="post"><input type="hidden" name="execution" value="e1s1" /></form></html>"#;

    fn silent_login_responses(account: &str, name: &str) -> Vec<HttpResponse> {
        vec![
            HttpResponse::new(200, UC_STATUS_URL, r#"{"code":10600,"data":null}"#),
            HttpResponse::new(200, LOGIN_URL, FORM_PAGE),
            HttpResponse::new(302, LOGIN_URL, "")
                .with_header("Location", "https://sso.buaa.edu.cn/login?ticket=ST-1")
                .with_set_cookie("CASTGC=TGT-eval; Path=/; Secure; HttpOnly"),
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
        let mut responses = vec![HttpResponse::new(401, evaluation_http::CAS_START, "")];
        responses.extend(silent_login_responses("sy2501001", "李文"));
        responses.push(
            HttpResponse::new(302, evaluation_http::CAS_START, "").with_header(
                "Location",
                "https://spoc.buaa.edu.cn/pjxt/authentication/require",
            ),
        );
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
        service.session.set_route(RouteMode::Direct);
        service.set_authenticated(
            "sy2501001".into(),
            UserProfile {
                school_id: "sy2501001".into(),
                name: "李文".into(),
            },
        );
        let before_gen = service.account_owner().unwrap().generation;

        let outcome = service
            .load_teaching_evaluation(true)
            .await
            .expect("retry after silent_login must succeed");
        assert!(outcome.data.courses.is_empty());
        assert!(outcome.failure.is_none());
        assert_eq!(
            service.account_owner().unwrap().generation,
            before_gen.wrapping_add(1)
        );
    }

    struct PausingEvalTransport {
        inner: MockTransport,
        entered: Arc<tokio::sync::Notify>,
        resume: Arc<tokio::sync::Notify>,
    }
    impl HttpTransport for PausingEvalTransport {
        async fn send(&self, request: HttpRequest) -> Result<HttpResponse, TransportError> {
            if request.url == evaluation_http::CAS_START {
                self.entered.notify_one();
                self.resume.notified().await;
            }
            self.inner.send(request).await
        }
    }

    #[tokio::test]
    async fn account_switch_during_evaluation_read_is_rejected() {
        let entered = Arc::new(tokio::sync::Notify::new());
        let resume = Arc::new(tokio::sync::Notify::new());
        let service = SchoolClient::new(
            Session::new(PausingEvalTransport {
                inner: MockTransport::with_responses(vec![HttpResponse::new(
                    401,
                    evaluation_http::CAS_START,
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
        service.session.set_route(RouteMode::Direct);
        service.set_authenticated(
            "sy2501001".into(),
            UserProfile {
                school_id: "sy2501001".into(),
                name: "李文".into(),
            },
        );

        let (result, ()) = tokio::join!(service.load_teaching_evaluation(true), async {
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
