//! Library cloud print service (`print.lib.buaa.edu.cn`).
//!
//! Keeps print-station cookies isolated per `(account, generation, route)` in
//! non-frozen `ModuleTokens`, never retries writes once sent, and recovers only
//! read/auth paths under `RecoveryPolicy::WEBVPN_AND_BARE_SESSION`.
use super::{
    recovery::{RecoveryPolicy, TrackedOwner},
    session_service::SchoolClient,
    AppError,
};
use crate::{
    adapters::cloud_print_http,
    auth::{
        session::{RouteMode, SessionCookies},
        CredentialVault,
    },
    foundation::http::HttpTransport,
    ErrorCode,
};
use ginkgo_domain::{
    features::{
        cloud_print::{CloudPrintJob, CloudPrintOptions, CloudPrintPreview, CloudPrintStation},
        mutation::MutationOutcome,
    },
    ports::{CloudPrintMutationSource, CloudPrintSource},
};

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    fn cloud_print_route_and_account(
        &self,
        owner: &TrackedOwner,
    ) -> Result<(RouteMode, String), AppError> {
        // Respect strict lock ordering: Level 1 (Session) before Level 2 (SchoolClient.identity).
        let fallback_route = self.session.route();
        let identity = self.identity.lock();
        owner.reconcile_locked(&identity, &self.modules)?;
        let user = identity
            .authenticated
            .as_ref()
            .ok_or_else(AppError::session_expired)?;
        let canonical = {
            let trimmed = user.profile.school_id.trim();
            if trimmed.is_empty() {
                user.account.clone()
            } else {
                trimmed.to_owned()
            }
        };
        let route = identity.active_route.unwrap_or(fallback_route);
        let pinned = match route {
            RouteMode::WebVpn => RouteMode::WebVpn,
            RouteMode::Direct | RouteMode::Automatic => RouteMode::Direct,
        };
        Ok((pinned, canonical))
    }

    async fn ensure_cloud_print_cookies(
        &self,
        owner: &TrackedOwner,
        force_reauth: bool,
        verify_cached: bool,
    ) -> Result<(RouteMode, SessionCookies), AppError> {
        let _auth_gate = self.modules.cloud_print_auth_gate.lock().await;
        let (mode, _) = self.cloud_print_route_and_account(owner)?;
        let cached = if force_reauth {
            None
        } else {
            owner.with_module_tokens(self, |tokens| tokens.cloud_print_cookies.clone())?
        };
        if let Some(cookies) = cached.as_ref()
            && !verify_cached
        {
            return Ok((mode, cookies.clone()));
        }

        let seed = cached.filter(|_| verify_cached);
        let established = self
            .run_with_recovery(owner, RecoveryPolicy::WEBVPN_AND_BARE_SESSION, || {
                let seed = seed.clone();
                async move {
                    let (attempt_mode, attempt_account) =
                        self.cloud_print_route_and_account(owner)?;
                    let cookies = cloud_print_http::ensure_session(
                        &self.session,
                        attempt_mode,
                        &attempt_account,
                        seed.as_ref(),
                        &|| owner.check(self),
                    )
                    .await?;
                    Ok((attempt_mode, cookies))
                }
            })
            .await;

        match established {
            Ok(pair) => {
                owner.with_module_tokens(self, |tokens| {
                    tokens.cloud_print_cookies = Some(pair.1.clone());
                })?;
                Ok(pair)
            }
            Err(err) => {
                if verify_cached {
                    self.clear_cloud_print_cookies(owner);
                }
                Err(err)
            }
        }
    }

    fn clear_cloud_print_cookies(&self, owner: &TrackedOwner) {
        let _ = owner.with_module_tokens(self, |tokens| {
            tokens.cloud_print_cookies = None;
        });
    }

    async fn run_cloud_print_read<'a, R, F, Fut>(
        &'a self,
        owner: &'a TrackedOwner,
        read: F,
    ) -> Result<R, AppError>
    where
        F: Fn(RouteMode, SessionCookies) -> Fut,
        Fut: std::future::Future<Output = Result<R, AppError>>,
    {
        for attempt in 0..2 {
            let (mode, cookies) = self
                .ensure_cloud_print_cookies(owner, attempt > 0, false)
                .await?;
            match read(mode, cookies).await {
                Ok(value) => {
                    owner.check(self)?;
                    return Ok(value);
                }
                Err(error)
                    if attempt == 0
                        && matches!(
                            error.code,
                            ErrorCode::ModuleAuthRequired | ErrorCode::AccessPolicyDenied
                        ) =>
                {
                    self.clear_cloud_print_cookies(owner);
                    if error.code == ErrorCode::AccessPolicyDenied
                        && error.detail.as_deref() != Some("webvpn_login_required")
                    {
                        return Err(error);
                    }
                }
                Err(error) => return Err(error),
            }
        }
        Err(AppError::module_auth_required())
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> CloudPrintSource for SchoolClient<T, V> {
    async fn load_cloud_print_jobs(&self) -> Result<Vec<CloudPrintJob>, AppError> {
        let owner = TrackedOwner::capture(self)?;
        let owner_ref = &owner;
        self.run_cloud_print_read(owner_ref, |mode, cookies| async move {
            cloud_print_http::load_jobs(&self.session, mode, &cookies, &|| owner_ref.check(self))
                .await
        })
        .await
    }

    async fn load_cloud_print_preview(
        &self,
        job_id: &str,
        raw_create_time: &str,
        page: u32,
    ) -> Result<CloudPrintPreview, AppError> {
        let owner = TrackedOwner::capture(self)?;
        let owner_ref = &owner;
        let job_id = job_id.to_owned();
        let raw_create_time = raw_create_time.to_owned();
        self.run_cloud_print_read(owner_ref, |mode, cookies| {
            let job_id = job_id.clone();
            let raw_create_time = raw_create_time.clone();
            async move {
                cloud_print_http::load_preview(
                    &self.session,
                    mode,
                    &cookies,
                    &job_id,
                    &raw_create_time,
                    page,
                    &|| owner_ref.check(self),
                )
                .await
            }
        })
        .await
    }

    async fn load_cloud_print_stations(&self) -> Result<Vec<CloudPrintStation>, AppError> {
        let owner = TrackedOwner::capture(self)?;
        let owner_ref = &owner;
        self.run_cloud_print_read(owner_ref, |mode, cookies| async move {
            cloud_print_http::load_stations(&self.session, mode, &cookies, &|| {
                owner_ref.check(self)
            })
            .await
        })
        .await
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> CloudPrintMutationSource
    for SchoolClient<T, V>
{
    async fn upload_cloud_print_file(
        &self,
        name: &str,
        bytes: Vec<u8>,
        options: CloudPrintOptions,
    ) -> MutationOutcome {
        let _write_gate = self.modules.cloud_print_write_gate.lock().await;
        let Ok(owner) = TrackedOwner::capture(self) else {
            return MutationOutcome::not_submitted("当前未登录，未上传文档");
        };
        // Verify or refresh the print session under auth gate + recovery before
        // transmitting a single non-idempotent multipart upload.
        let (mode, cookies) = match self.ensure_cloud_print_cookies(&owner, false, true).await {
            Ok(pair) => pair,
            Err(err) => return auth_not_submitted(&err),
        };

        cloud_print_http::upload_file(&self.session, mode, &cookies, name, bytes, options, &|| {
            owner.check(self)
        })
        .await
    }

    async fn delete_cloud_print_job(&self, job_id: &str) -> MutationOutcome {
        let _write_gate = self.modules.cloud_print_write_gate.lock().await;
        let Ok(owner) = TrackedOwner::capture(self) else {
            return MutationOutcome::not_submitted("当前未登录，未删除文档");
        };
        let (mode, cookies) = match self.ensure_cloud_print_cookies(&owner, false, true).await {
            Ok(pair) => pair,
            Err(err) => return auth_not_submitted(&err),
        };

        cloud_print_http::delete_job(&self.session, mode, &cookies, job_id, &|| owner.check(self))
            .await
    }
}

fn auth_not_submitted(error: &AppError) -> MutationOutcome {
    match error.code {
        ErrorCode::SessionExpired | ErrorCode::CaptchaRequired => {
            MutationOutcome::not_submitted("学校登录已失效，未提交操作，请重新登录后重试")
        }
        ErrorCode::ModuleAuthRequired | ErrorCode::AccessPolicyDenied => {
            MutationOutcome::not_submitted("云打印身份校验未通过，未提交操作，请稍后重试")
        }
        ErrorCode::NetworkUnreachable => {
            MutationOutcome::not_submitted("当前网络不可达，未提交操作，请检查网络后重试")
        }
        _ => MutationOutcome::not_submitted("云打印服务暂不可用，未提交操作，请稍后重试"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{
        auth::{
            session::{RouteMode, Session},
            vault::MemoryVault,
            UserProfile,
        },
        foundation::http::HttpResponse,
        test_support::MockTransport,
    };
    use ginkgo_domain::features::mutation::MutationState;

    #[tokio::test]
    async fn cached_session_expired_on_read_reauthenticates_once_and_account_switch_fails_closed() {
        let transport = MockTransport::with_responses(vec![
            // First load_jobs hits PrintJob/Get with stale cached cookies -> code=4
            HttpResponse::new(
                200,
                "https://print.lib.buaa.edu.cn/api/client/PrintJob/Get",
                r#"{"code":4,"result":null}"#,
            ),
            // Reauth: GET cprint.html -> POST Auth/Check (already valid in mock) -> PrintJob/Get
            HttpResponse::new(200, cloud_print_http::PAGE, "<html>ok</html>"),
            HttpResponse::new(
                200,
                "https://print.lib.buaa.edu.cn/api/client/Auth/Check",
                r#"{"code":0,"result":{"szLogonName":"sy2501001"}}"#,
            ),
            HttpResponse::new(
                200,
                "https://print.lib.buaa.edu.cn/api/client/PrintJob/Get",
                r#"{"code":0,"result":[{"dwJobId":55,"szJobName":"论文.pdf","dwCreateDate":20261217,"dwCreateTime":141500,"dwCopies":1,"szPaperDetail":"[{\"dwBWPages\":8,\"dwColorPages\":0}]"}]}"#,
            ),
        ]);
        let client = SchoolClient::new(Session::new(transport), MemoryVault::default());
        client.session.set_route(RouteMode::Direct);
        client.set_authenticated(
            "sy2501001".into(),
            UserProfile {
                school_id: "sy2501001".into(),
                name: "李文".into(),
            },
        );
        // Seed stale print cookies so first attempt exercises reauth on code=4.
        client.with_module_tokens(|tokens| {
            tokens.cloud_print_cookies = Some(SessionCookies {
                direct: crate::foundation::cookie::CookieJar::new(),
                webvpn: crate::foundation::cookie::CookieJar::new(),
            });
        });

        let jobs = client
            .load_cloud_print_jobs()
            .await
            .expect("reauth on code=4 succeeds");
        assert_eq!(jobs.len(), 1);
        assert_eq!(jobs[0].id, "55");
        assert_eq!(jobs[0].pages, Some(8));

        // Account switch discards cached cookies and requires fresh authentication.
        client.set_authenticated(
            "sy2501002".into(),
            UserProfile {
                school_id: "sy2501002".into(),
                name: "张三".into(),
            },
        );
        let has_cached = client.with_module_tokens(|tokens| tokens.cloud_print_cookies.is_some());
        assert!(!has_cached);

        // Signed out upload fails cleanly as NotSubmitted without touching transport.
        let signed_out = SchoolClient::new(
            Session::new(MockTransport::default()),
            MemoryVault::default(),
        );
        let outcome = signed_out
            .upload_cloud_print_file("a.pdf", b"%PDF-1.4".to_vec(), CloudPrintOptions::default())
            .await;
        assert_eq!(outcome.state, MutationState::NotSubmitted);
    }
}
