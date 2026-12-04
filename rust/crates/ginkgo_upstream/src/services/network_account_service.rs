//! On-demand portal metrics & campus network traffic service: memory-only, no disk persistence.
use super::{session_service::SchoolClient, AppError};
use crate::{
    adapters::network_account_http, auth::CredentialVault, foundation::http::HttpTransport,
};
use ginkgo_domain::{features::network_account::NetworkAccountReport, ports::NetworkAccountSource};

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    async fn read_portal_with_recovery(
        &self,
        owner: &mut super::session_service::AccountOwner,
    ) -> Result<network_account_http::PortalMetricsSnapshot, AppError> {
        let first = network_account_http::fetch_portal_metrics(&self.session, || {
            self.check_account_owner(owner)
        })
        .await;
        match first {
            Err(err) if err.detail.as_deref() == Some("webvpn_login_required") => {
                self.check_account_owner(owner)?;
                self.ensure_webvpn_session().await?;
                self.check_account_owner(owner)?;
                network_account_http::fetch_portal_metrics(&self.session, || {
                    self.check_account_owner(owner)
                })
                .await
            }
            Err(err) if err.detail.is_none() && err.code == crate::ErrorCode::SessionExpired => {
                self.check_account_owner(owner)?;
                self.silent_login().await?;
                // Silent recovery increments identity generation once for the
                // same account; a sign-out or account switch still fails closed.
                owner.generation = owner.generation.wrapping_add(1);
                self.check_account_owner(owner)?;
                network_account_http::fetch_portal_metrics(&self.session, || {
                    self.check_account_owner(owner)
                })
                .await
            }
            other => other,
        }
    }

    async fn read_traffic_with_recovery(
        &self,
        owner: &mut super::session_service::AccountOwner,
    ) -> Result<Vec<ginkgo_domain::features::network_account::NetworkTrafficProduct>, AppError>
    {
        let first =
            network_account_http::fetch_traffic(&self.session, || self.check_account_owner(owner))
                .await;
        match first {
            Err(err) if err.detail.as_deref() == Some("webvpn_login_required") => {
                self.check_account_owner(owner)?;
                self.ensure_webvpn_session().await?;
                self.check_account_owner(owner)?;
                network_account_http::fetch_traffic(&self.session, || {
                    self.check_account_owner(owner)
                })
                .await
            }
            Err(err) if err.detail.is_none() && err.code == crate::ErrorCode::SessionExpired => {
                self.check_account_owner(owner)?;
                self.silent_login().await?;
                owner.generation = owner.generation.wrapping_add(1);
                self.check_account_owner(owner)?;
                network_account_http::fetch_traffic(&self.session, || {
                    self.check_account_owner(owner)
                })
                .await
            }
            other => other,
        }
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> NetworkAccountSource
    for SchoolClient<T, V>
{
    async fn network_account(&self) -> Result<NetworkAccountReport, AppError> {
        let mut owner = self.account_owner()?;
        let portal_res = self.read_portal_with_recovery(&mut owner).await;
        self.check_account_owner(&owner)?;
        let traffic_res = self.read_traffic_with_recovery(&mut owner).await;
        self.check_account_owner(&owner)?;

        match (portal_res, traffic_res) {
            (Err(portal_err), Err(traffic_err)) => {
                if portal_err.code == crate::ErrorCode::ServiceUnavailable
                    && traffic_err.code != crate::ErrorCode::ServiceUnavailable
                {
                    Err(traffic_err)
                } else {
                    Err(portal_err)
                }
            }
            (Ok(portal), Ok(traffic_products)) => Ok(NetworkAccountReport {
                net_fee_minor: portal.net_fee_minor,
                net_fee_failure: portal.net_fee_failure,
                unreturned_books: portal.unreturned_books,
                unread_mail: portal.unread_mail,
                cloud_drive_free: portal.cloud_drive_free,
                portal_failure: None,
                traffic_products,
                traffic_failure: None,
                fetched_at: super::cache::now_shanghai(),
            }),
            (Ok(portal), Err(traffic_err)) => Ok(NetworkAccountReport {
                net_fee_minor: portal.net_fee_minor,
                net_fee_failure: portal.net_fee_failure,
                unreturned_books: portal.unreturned_books,
                unread_mail: portal.unread_mail,
                cloud_drive_free: portal.cloud_drive_free,
                portal_failure: None,
                traffic_products: Vec::new(),
                traffic_failure: Some(traffic_err.code),
                fetched_at: super::cache::now_shanghai(),
            }),
            (Err(portal_err), Ok(traffic_products)) => {
                let code = portal_err.code;
                Ok(NetworkAccountReport {
                    net_fee_minor: None,
                    net_fee_failure: Some(code.clone()),
                    unreturned_books: None,
                    unread_mail: None,
                    cloud_drive_free: None,
                    portal_failure: Some(code),
                    traffic_products,
                    traffic_failure: None,
                    fetched_at: super::cache::now_shanghai(),
                })
            }
        }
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
                .with_set_cookie("CASTGC=TGT-net; Path=/; Secure; HttpOnly"),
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
    async fn silent_login_recovery_refreshes_owner_generation_across_portal_and_traffic() {
        let mut responses = vec![
            // Portal info asks for login; bootstrap hits 401 -> SessionExpired -> silent_login
            HttpResponse::new(401, network_account_http::PORTAL_INFO, ""),
            HttpResponse::new(401, network_account_http::PORTAL_LOGIN_START, ""),
        ];
        responses.extend(silent_login_responses("sy2501001", "李文"));
        // Retry portal succeeds with net_fee
        responses.extend([
            HttpResponse::new(
                200,
                network_account_http::PORTAL_INFO,
                r#"{"e":0,"d":{"info":{}}}"#,
            ),
            HttpResponse::new(
                200,
                network_account_http::PORTAL_ITEMS,
                r#"{"e":0,"d":{"data":[{"key":"net.netFee","id":"1"}]}}"#,
            ),
            HttpResponse::new(
                200,
                format!("{}?id=1", network_account_http::PORTAL_DETAIL_BASE),
                r#"{"e":0,"d":{"data":{"value":"12.34","unit":"元"}}}"#,
            ),
            // Traffic fails transiently (503) so partial report returns portal success
            HttpResponse::new(503, network_account_http::ZFW_HOME, ""),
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
        service.session.set_route(RouteMode::Direct);
        service.set_authenticated(
            "sy2501001".into(),
            UserProfile {
                school_id: "sy2501001".into(),
                name: "李文".into(),
            },
        );
        let before_gen = service.account_owner().unwrap().generation;

        let report = service
            .network_account()
            .await
            .expect("retry after silent_login must succeed");
        assert_eq!(report.net_fee_minor, Some(1234));
        assert!(report.portal_failure.is_none());
        assert_eq!(report.traffic_failure, Some(ErrorCode::ServiceUnavailable));
        assert_eq!(
            service.account_owner().unwrap().generation,
            before_gen.wrapping_add(1)
        );
    }

    struct PausingNetTransport {
        inner: MockTransport,
        entered: Arc<tokio::sync::Notify>,
        resume: Arc<tokio::sync::Notify>,
    }
    impl HttpTransport for PausingNetTransport {
        async fn send(&self, request: HttpRequest) -> Result<HttpResponse, TransportError> {
            if request.url == network_account_http::PORTAL_LOGIN_START {
                self.entered.notify_one();
                self.resume.notified().await;
            }
            self.inner.send(request).await
        }
    }

    #[tokio::test]
    async fn account_switch_during_network_account_read_is_rejected() {
        let entered = Arc::new(tokio::sync::Notify::new());
        let resume = Arc::new(tokio::sync::Notify::new());
        let service = SchoolClient::new(
            Session::new(PausingNetTransport {
                inner: MockTransport::with_responses(vec![
                    HttpResponse::new(401, network_account_http::PORTAL_INFO, ""),
                    HttpResponse::new(401, network_account_http::PORTAL_LOGIN_START, ""),
                ]),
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

        let (result, ()) = tokio::join!(service.network_account(), async {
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
