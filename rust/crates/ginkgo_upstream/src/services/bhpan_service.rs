//! BUAA Cloud Drive service (`bhpan.buaa.edu.cn`, AnyShare 7.0.6.3).
//!
//! Enforces strict Direct-only policy on personal cloud drive operations without
//! silently switching routes or resubmitting passwords, keeps OAuth2 Bearer and
//! received-share link tokens generation-scoped inside non-frozen `ModuleTokens`,
//! and guards all non-idempotent mutations with single-attempt semantics.
use super::{
    module_state::BhpanShareAuth,
    recovery::{RecoveryPolicy, TrackedOwner},
    session_service::SchoolClient,
    AppError,
};
use crate::{
    adapters::bhpan_http,
    auth::{session::RouteMode, CredentialVault},
    foundation::http::HttpTransport,
    ErrorCode,
};
use ginkgo_domain::{
    features::{
        bhpan::{
            BhpanDirListing, BhpanDirSize, BhpanDownloadBytes, BhpanItem, BhpanItemKind,
            BhpanQuota, BhpanReceivedShare, BhpanRootKind, BhpanScope, BhpanSearchResult,
        },
        mutation::MutationOutcome,
    },
    ports::{BhpanMutationSource, BhpanSource},
};

impl<T: HttpTransport + Send + Sync, V: CredentialVault> SchoolClient<T, V> {
    fn bhpan_require_direct(&self, owner: &TrackedOwner) -> Result<(), AppError> {
        // Respect strict lock ordering: Level 1 (Session) before Level 2 (SchoolClient.identity).
        let fallback_route = self.session.route();
        let identity = self.identity.lock();
        owner.reconcile_locked(&identity, &self.modules)?;
        let route = identity.active_route.unwrap_or(fallback_route);
        if route == RouteMode::WebVpn {
            return Err(AppError::with_detail(
                ErrorCode::AccessPolicyDenied,
                "bhpan_direct_only",
            ));
        }
        Ok(())
    }

    async fn ensure_bhpan_token(
        &self,
        owner: &TrackedOwner,
        force_reauth: bool,
    ) -> Result<String, AppError> {
        let _auth_gate = self.modules.bhpan_auth_gate.lock().await;
        self.bhpan_require_direct(owner)?;
        if !force_reauth
            && let Some(token) = owner.with_module_tokens(self, |t| t.bhpan_token.clone())?
        {
            return Ok(token);
        }

        let established = self
            .run_with_recovery(owner, RecoveryPolicy::SESSION_ONLY, || async move {
                self.bhpan_require_direct(owner)?;
                bhpan_http::establish_token(&self.session, &|| owner.check(self)).await
            })
            .await;

        match established {
            Ok(token) => {
                owner.with_module_tokens(self, |t| {
                    t.bhpan_token = Some(token.clone());
                })?;
                Ok(token)
            }
            Err(err) => {
                self.clear_bhpan_token(owner);
                Err(err)
            }
        }
    }

    fn clear_bhpan_token(&self, owner: &TrackedOwner) {
        let _ = owner.with_module_tokens(self, |t| {
            t.bhpan_token = None;
        });
    }

    fn finish_personal_write(
        &self,
        owner: &TrackedOwner,
        res: bhpan_http::BhpanWriteResult,
    ) -> MutationOutcome {
        if res.auth_expired {
            self.clear_bhpan_token(owner);
        }
        res.outcome
    }

    fn bhpan_share_token_for(
        &self,
        owner: &TrackedOwner,
        doc_id: &str,
    ) -> Result<String, AppError> {
        let auth = owner.with_module_tokens(self, |t| t.bhpan_share_auth.clone())?;
        let Some(auth) = auth else {
            return Err(AppError::module_auth_required());
        };
        if doc_id == auth.root_id || doc_id.starts_with(&format!("{}/", auth.root_id)) {
            Ok(auth.token)
        } else {
            Err(AppError::new(ErrorCode::AccessPolicyDenied))
        }
    }

    async fn run_bhpan_personal_read<'a, R, F, Fut>(
        &'a self,
        owner: &'a TrackedOwner,
        read: F,
    ) -> Result<R, AppError>
    where
        F: Fn(String) -> Fut,
        Fut: std::future::Future<Output = Result<R, AppError>>,
    {
        for attempt in 0..2 {
            let token = self.ensure_bhpan_token(owner, attempt > 0).await?;
            match read(token).await {
                Ok(value) => {
                    owner.check(self)?;
                    return Ok(value);
                }
                Err(err) if attempt == 0 && err.code == ErrorCode::ModuleAuthRequired => {
                    self.clear_bhpan_token(owner);
                }
                Err(err) => return Err(err),
            }
        }
        Err(AppError::module_auth_required())
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> BhpanSource for SchoolClient<T, V> {
    async fn load_bhpan_quota(&self) -> Result<BhpanQuota, AppError> {
        let owner = TrackedOwner::capture(self)?;
        let owner_ref = &owner;
        self.run_bhpan_personal_read(owner_ref, |token| async move {
            bhpan_http::load_quota(&self.session, &token, &|| owner_ref.check(self)).await
        })
        .await
    }

    async fn load_bhpan_roots(&self, kind: BhpanRootKind) -> Result<Vec<BhpanItem>, AppError> {
        let owner = TrackedOwner::capture(self)?;
        let owner_ref = &owner;
        self.run_bhpan_personal_read(owner_ref, |token| async move {
            bhpan_http::load_roots(&self.session, &token, kind, &|| owner_ref.check(self)).await
        })
        .await
    }

    async fn list_bhpan_dir(
        &self,
        folder_id: &str,
        scope: BhpanScope,
    ) -> Result<BhpanDirListing, AppError> {
        let owner = TrackedOwner::capture(self)?;
        if scope == BhpanScope::ReceivedShare {
            let token = self.bhpan_share_token_for(&owner, folder_id)?;
            let listing = bhpan_http::list_dir(&self.session, &token, folder_id, scope, &|| {
                owner.check(self)
            })
            .await?;
            owner.check(self)?;
            return Ok(listing);
        }
        let owner_ref = &owner;
        let folder_id = folder_id.to_owned();
        self.run_bhpan_personal_read(owner_ref, |token| {
            let folder_id = folder_id.clone();
            async move {
                bhpan_http::list_dir(&self.session, &token, &folder_id, scope, &|| {
                    owner_ref.check(self)
                })
                .await
            }
        })
        .await
    }

    async fn stat_bhpan_dir(
        &self,
        folder_id: &str,
        scope: BhpanScope,
    ) -> Result<BhpanDirSize, AppError> {
        let owner = TrackedOwner::capture(self)?;
        if scope == BhpanScope::ReceivedShare {
            let token = self.bhpan_share_token_for(&owner, folder_id)?;
            let size =
                bhpan_http::stat_dir(&self.session, &token, folder_id, &|| owner.check(self))
                    .await?;
            owner.check(self)?;
            return Ok(size);
        }
        let owner_ref = &owner;
        let folder_id = folder_id.to_owned();
        self.run_bhpan_personal_read(owner_ref, |token| {
            let folder_id = folder_id.clone();
            async move {
                bhpan_http::stat_dir(&self.session, &token, &folder_id, &|| owner_ref.check(self))
                    .await
            }
        })
        .await
    }

    async fn search_bhpan_files(
        &self,
        query: &str,
        scope_folder_id: Option<&str>,
    ) -> Result<BhpanSearchResult, AppError> {
        let owner = TrackedOwner::capture(self)?;
        let owner_ref = &owner;
        let query = query.to_owned();
        let scope_folder_id = scope_folder_id.map(str::to_owned);
        self.run_bhpan_personal_read(owner_ref, |token| {
            let query = query.clone();
            let scope_folder_id = scope_folder_id.clone();
            async move {
                bhpan_http::search_files(
                    &self.session,
                    &token,
                    &query,
                    scope_folder_id.as_deref(),
                    &|| owner_ref.check(self),
                )
                .await
            }
        })
        .await
    }

    async fn suggest_bhpan_name(&self, parent_id: &str, name: &str) -> Result<String, AppError> {
        let owner = TrackedOwner::capture(self)?;
        let owner_ref = &owner;
        let parent_id = parent_id.to_owned();
        let name = name.to_owned();
        self.run_bhpan_personal_read(owner_ref, |token| {
            let parent_id = parent_id.clone();
            let name = name.clone();
            async move {
                bhpan_http::suggest_name(&self.session, &token, &parent_id, &name, &|| {
                    owner_ref.check(self)
                })
                .await
            }
        })
        .await
    }

    async fn open_bhpan_share(
        &self,
        share_id: &str,
        password: Option<&str>,
    ) -> Result<BhpanReceivedShare, AppError> {
        // Received share opening stays available in both Direct and WebVPN modes
        // without touching personal CAS cookies or switching the active route.
        let owner = TrackedOwner::capture(self)?;
        let (share, share_token) =
            bhpan_http::open_share(&self.session, share_id, password, &|| owner.check(self))
                .await?;
        owner.with_module_tokens(self, |t| {
            t.bhpan_share_auth = Some(BhpanShareAuth {
                share_id: share.share_id.clone(),
                root_id: share.root.id.clone(),
                token: share_token,
            });
        })?;
        Ok(share)
    }

    async fn download_bhpan_file(
        &self,
        item_id: &str,
        scope: BhpanScope,
    ) -> Result<BhpanDownloadBytes, AppError> {
        let owner = TrackedOwner::capture(self)?;
        if scope == BhpanScope::ReceivedShare {
            let token = self.bhpan_share_token_for(&owner, item_id)?;
            let bytes =
                bhpan_http::download_file(&self.session, &token, item_id, &|| owner.check(self))
                    .await?;
            owner.check(self)?;
            return Ok(bytes);
        }
        let owner_ref = &owner;
        let item_id = item_id.to_owned();
        self.run_bhpan_personal_read(owner_ref, |token| {
            let item_id = item_id.clone();
            async move {
                bhpan_http::download_file(&self.session, &token, &item_id, &|| {
                    owner_ref.check(self)
                })
                .await
            }
        })
        .await
    }
}

impl<T: HttpTransport + Send + Sync, V: CredentialVault> BhpanMutationSource
    for SchoolClient<T, V>
{
    async fn create_bhpan_dir(&self, parent_id: &str, name: &str) -> MutationOutcome {
        let _write_gate = self.modules.bhpan_write_gate.lock().await;
        let Ok(owner) = TrackedOwner::capture(self) else {
            return MutationOutcome::not_submitted("当前未登录，未新建文件夹");
        };
        let token = match self.ensure_bhpan_token(&owner, false).await {
            Ok(t) => t,
            Err(err) => return bhpan_auth_not_submitted(&err),
        };
        let res = bhpan_http::create_dir(&self.session, &token, parent_id, name, &|| {
            owner.check(self)
        })
        .await;
        self.finish_personal_write(&owner, res)
    }

    async fn rename_bhpan_item(
        &self,
        item_id: &str,
        kind: BhpanItemKind,
        new_name: &str,
    ) -> MutationOutcome {
        let _write_gate = self.modules.bhpan_write_gate.lock().await;
        let Ok(owner) = TrackedOwner::capture(self) else {
            return MutationOutcome::not_submitted("当前未登录，未重命名");
        };
        let token = match self.ensure_bhpan_token(&owner, false).await {
            Ok(t) => t,
            Err(err) => return bhpan_auth_not_submitted(&err),
        };
        let res = bhpan_http::rename_item(&self.session, &token, item_id, kind, new_name, &|| {
            owner.check(self)
        })
        .await;
        self.finish_personal_write(&owner, res)
    }

    async fn move_bhpan_item(
        &self,
        item_id: &str,
        kind: BhpanItemKind,
        dest_parent_id: &str,
    ) -> MutationOutcome {
        let _write_gate = self.modules.bhpan_write_gate.lock().await;
        let Ok(owner) = TrackedOwner::capture(self) else {
            return MutationOutcome::not_submitted("当前未登录，未移动条目");
        };
        let token = match self.ensure_bhpan_token(&owner, false).await {
            Ok(t) => t,
            Err(err) => return bhpan_auth_not_submitted(&err),
        };
        let res = bhpan_http::move_item(
            &self.session,
            &token,
            item_id,
            kind,
            dest_parent_id,
            &|| owner.check(self),
        )
        .await;
        self.finish_personal_write(&owner, res)
    }

    async fn copy_bhpan_item(
        &self,
        item_id: &str,
        kind: BhpanItemKind,
        dest_parent_id: &str,
        from_share: bool,
    ) -> MutationOutcome {
        let _write_gate = self.modules.bhpan_write_gate.lock().await;
        let Ok(owner) = TrackedOwner::capture(self) else {
            return MutationOutcome::not_submitted("当前未登录，未复制或另存");
        };
        let personal_token = match self.ensure_bhpan_token(&owner, false).await {
            Ok(t) => t,
            Err(err) => return bhpan_auth_not_submitted(&err),
        };
        let share_token = if from_share {
            match self.bhpan_share_token_for(&owner, item_id) {
                Ok(t) => Some(t),
                Err(err) => return bhpan_auth_not_submitted(&err),
            }
        } else {
            None
        };
        let res = bhpan_http::copy_item(
            &self.session,
            &personal_token,
            share_token.as_deref(),
            item_id,
            kind,
            dest_parent_id,
            &|| owner.check(self),
        )
        .await;
        self.finish_personal_write(&owner, res)
    }

    async fn delete_bhpan_item(&self, item_id: &str, kind: BhpanItemKind) -> MutationOutcome {
        let _write_gate = self.modules.bhpan_write_gate.lock().await;
        let Ok(owner) = TrackedOwner::capture(self) else {
            return MutationOutcome::not_submitted("当前未登录，未移入回收站");
        };
        let token = match self.ensure_bhpan_token(&owner, false).await {
            Ok(t) => t,
            Err(err) => return bhpan_auth_not_submitted(&err),
        };
        let res =
            bhpan_http::delete_item(&self.session, &token, item_id, kind, &|| owner.check(self))
                .await;
        self.finish_personal_write(&owner, res)
    }

    async fn upload_bhpan_file(
        &self,
        parent_id: &str,
        scope: BhpanScope,
        name: &str,
        bytes: Vec<u8>,
    ) -> MutationOutcome {
        let _write_gate = self.modules.bhpan_write_gate.lock().await;
        let Ok(owner) = TrackedOwner::capture(self) else {
            return MutationOutcome::not_submitted("当前未登录，未上传文件");
        };
        let token = if scope == BhpanScope::ReceivedShare {
            match self.bhpan_share_token_for(&owner, parent_id) {
                Ok(t) => t,
                Err(err) => return bhpan_auth_not_submitted(&err),
            }
        } else {
            match self.ensure_bhpan_token(&owner, false).await {
                Ok(t) => t,
                Err(err) => return bhpan_auth_not_submitted(&err),
            }
        };
        let res = bhpan_http::upload_file(
            &self.session,
            &token,
            parent_id,
            scope,
            name,
            bytes,
            &|| owner.check(self),
        )
        .await;
        if scope == BhpanScope::ReceivedShare {
            res.outcome
        } else {
            self.finish_personal_write(&owner, res)
        }
    }
}

fn bhpan_auth_not_submitted(error: &AppError) -> MutationOutcome {
    if error.detail.as_deref() == Some("bhpan_direct_only") {
        return MutationOutcome::not_submitted(
            "当前处于 WebVPN 模式，北航云盘写入仅支持直连模式，请切换直连后重试",
        );
    }
    match error.code {
        ErrorCode::SessionExpired | ErrorCode::CaptchaRequired => {
            MutationOutcome::not_submitted("学校登录已失效，未提交操作，请重新登录后重试")
        }
        ErrorCode::ModuleAuthRequired | ErrorCode::AccessPolicyDenied => {
            MutationOutcome::not_submitted("北航云盘身份校验未通过，未提交操作，请刷新后重试")
        }
        ErrorCode::NetworkUnreachable => {
            MutationOutcome::not_submitted("当前网络不可达北航云盘，未提交操作，请检查网络后重试")
        }
        _ => MutationOutcome::not_submitted("北航云盘服务暂不可用，未提交操作，请稍后重试"),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{
        auth::{
            session::{RouteMode, Session, SessionCookies},
            vault::MemoryVault,
            UserProfile,
        },
        foundation::{
            cookie::CookieJar,
            http::{HttpRequest, HttpResponse, TransportError},
            mutex::Mutex,
        },
    };
    use ginkgo_domain::features::mutation::MutationState;
    use std::collections::VecDeque;

    struct QueueTransport {
        responses: Mutex<VecDeque<Result<HttpResponse, TransportError>>>,
        count: Mutex<usize>,
    }

    impl QueueTransport {
        fn new(responses: Vec<Result<HttpResponse, TransportError>>) -> Self {
            Self {
                responses: Mutex::new(responses.into()),
                count: Mutex::new(0),
            }
        }

        fn calls(&self) -> usize {
            *self.count.lock()
        }
    }

    impl HttpTransport for QueueTransport {
        async fn send(&self, _request: HttpRequest) -> Result<HttpResponse, TransportError> {
            *self.count.lock() += 1;
            self.responses
                .lock()
                .pop_front()
                .unwrap_or(Err(TransportError::Unavailable))
        }
    }

    fn signed_in_client(
        route: RouteMode,
        responses: Vec<Result<HttpResponse, TransportError>>,
    ) -> SchoolClient<QueueTransport, MemoryVault> {
        let client = SchoolClient::new(
            Session::new(QueueTransport::new(responses)),
            MemoryVault::default(),
        );
        let mut cookies = SessionCookies {
            direct: CookieJar::new(),
            webvpn: CookieJar::new(),
        };
        cookies.direct.store(
            "https://sso.buaa.edu.cn/login",
            "CASTGC=TGT-TEST; Path=/; Secure",
            CookieJar::now_ms(),
        );
        client.session.set_route(route);
        client.session.restore_cookies(cookies);
        client.set_authenticated(
            "sy2501001".into(),
            UserProfile {
                name: "李文".into(),
                school_id: "sy2501001".into(),
            },
        );
        client.identity.lock().active_route = Some(route);
        client
    }

    #[tokio::test]
    async fn webvpn_blocks_personal_bhpan_without_network_calls_but_allows_public_share() {
        let client = signed_in_client(
            RouteMode::WebVpn,
            vec![
                Ok(HttpResponse::new(
                    200,
                    "",
                    r#"{"title":"公开资料","password_required":false,"type":"anonymous"}"#,
                )),
                Ok(HttpResponse::new(200, "", "")
                    .with_set_cookie("link_token:PUB1=SH-TOK; Path=/; Secure")),
                Ok(HttpResponse::new(
                    200,
                    "",
                    r#"[{"id":"gns://SH/ROOT","name":"资料包"}]"#,
                )),
                Ok(HttpResponse::new(200, "", r#"{"result":0}"#)),
                Ok(HttpResponse::new(200, "", r#"{"result":1}"#)),
                Ok(HttpResponse::new(200, "", r#"{"result":1}"#)),
                Ok(HttpResponse::new(
                    200,
                    "",
                    r#"{"dirs":[],"files":[{"docid":"gns://SH/ROOT/F1","name":"lec.pdf","size":100,"modified":1760500000000000}]}"#,
                )),
            ],
        );

        let quota_err = client.load_bhpan_quota().await.expect_err("webvpn blocked");
        assert_eq!(quota_err.code, ErrorCode::AccessPolicyDenied);
        assert_eq!(quota_err.detail.as_deref(), Some("bhpan_direct_only"));
        assert_eq!(client.session.transport().calls(), 0);

        let upload_out = client
            .upload_bhpan_file("gns://P/DIR", BhpanScope::Personal, "a.txt", b"hi".to_vec())
            .await;
        assert_eq!(upload_out.state, MutationState::NotSubmitted);
        assert!(upload_out.message.contains("WebVPN"));
        assert_eq!(client.session.transport().calls(), 0);

        // Public share still works cleanly in WebVPN mode.
        let share = client
            .open_bhpan_share("PUB1", None)
            .await
            .expect("share opens under webvpn");
        assert_eq!(share.root.id, "gns://SH/ROOT");

        let listing = client
            .list_bhpan_dir("gns://SH/ROOT", BhpanScope::ReceivedShare)
            .await
            .expect("share dir list");
        assert_eq!(listing.items.len(), 1);

        // Out-of-root doc ID is rejected without touching network.
        let before = client.session.transport().calls();
        let err = client
            .list_bhpan_dir("gns://OTHER/SECRET", BhpanScope::ReceivedShare)
            .await
            .expect_err("outside share root");
        assert_eq!(err.code, ErrorCode::AccessPolicyDenied);
        assert_eq!(client.session.transport().calls(), before);
    }

    #[tokio::test]
    async fn generation_bump_on_account_switch_clears_cached_bhpan_and_share_tokens() {
        let client = signed_in_client(RouteMode::Direct, vec![]);
        client.with_module_tokens(|t| {
            t.bhpan_token = Some("TOK-A".into());
            t.bhpan_share_auth = Some(BhpanShareAuth {
                share_id: "S1".into(),
                root_id: "gns://S/1".into(),
                token: "SH-A".into(),
            });
        });

        // Simulate account switch.
        client.set_authenticated(
            "sy2501002".into(),
            UserProfile {
                name: "张三".into(),
                school_id: "sy2501002".into(),
            },
        );
        let (tok, share) =
            client.with_module_tokens(|t| (t.bhpan_token.clone(), t.bhpan_share_auth.clone()));
        assert!(tok.is_none());
        assert!(share.is_none());
    }

    #[tokio::test]
    async fn write_401_and_clear_caches_evict_bhpan_tokens_without_replaying_writes() {
        let client = signed_in_client(
            RouteMode::Direct,
            vec![Ok(HttpResponse::new(
                401,
                "",
                r#"{"code":401001001,"message":"expired"}"#,
            ))],
        );
        client.with_module_tokens(|t| {
            t.bhpan_token = Some("EXPIRED-TOK".into());
            t.bhpan_share_auth = Some(BhpanShareAuth {
                share_id: "S1".into(),
                root_id: "gns://S/1".into(),
                token: "SH-A".into(),
            });
        });

        // Write 401 evicts stale personal token without auto-replaying.
        let outcome = client
            .delete_bhpan_item("gns://P/F1", BhpanItemKind::File)
            .await;
        assert_eq!(outcome.state, MutationState::Rejected);
        assert_eq!(client.session.transport().calls(), 1);
        assert!(client
            .with_module_tokens(|t| t.bhpan_token.clone())
            .is_none());

        // clear_caches wipes both personal and share tokens.
        client.with_module_tokens(|t| t.bhpan_token = Some("NEW-TOK".into()));
        client.modules.clear_caches();
        let (tok, share) =
            client.with_module_tokens(|t| (t.bhpan_token.clone(), t.bhpan_share_auth.clone()));
        assert!(tok.is_none());
        assert!(share.is_none());
    }
}
