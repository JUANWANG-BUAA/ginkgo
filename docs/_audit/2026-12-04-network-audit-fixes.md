# 2026-12-04 盲审网络与会话库缺陷修复记录

## 授权与范围

2026-12-04，经无上下文注入的独立只读盲审子代理审查 `rust/crates/ginkgo_upstream/`、`rust/crates/ginkgo_runtime/`、`rust/crates/ginkgo_flutter_bridge/` 与 Android `CredentialVault.kt`，检出 2 项 Critical、6 项 High、7 项 Medium 与 6 项 Low 级缺陷。向用户完整汇报具体代码证据与冻结边界后，用户明确指令“允许解冻，派出子代理修复”，授权对本次审计涉及的 20 个冻结文件（保留原有 `android-v0.1.0-beta.9` / `c4afc0c3f5edad5cded1352da5b536001edb430a` 不可变基线和原始 `files` 哈希）及 17 个非冻结文件执行定向修复并补齐回归测试。

- **冻结基线保持不变**：`android-v0.1.0-beta.9` / `c4afc0c3f5edad5cded1352da5b536001edb430a`，`docs/network-freeze.json` 中 64 项原始 `files` 哈希未修改，仅在 `authorized_revisions` 与 `scripts/check-network-freeze.py` 中逐字固定本次 20 个获准修订文件的 SHA-256 摘要。
- **既有 CAS/WebVPN/协议基线未放宽**：`scripts/check-session-regressions.py` 全部 22 项编译期变异回归检测继续通过（仅同步 3 处因代码重构/异步化而位移的锚点文本，保持完全等价的变异语义）。

## 修复清单

### 非冻结范围修复（17 个文件）
- **C-1（后台提醒异步 Drop Tokio Runtime 必 Panic）**：`ginkgo_runtime/src/lib.rs` 引入进程级共享 `SharedReqwestTransport(Arc<ReqwestTransport>)` 供 `create_background_service` 与 `check_update` 复用；`live/background_reminders.rs` 补齐 Tokio worker 线程构造与释放回归测试。
- **C-2（5 个业务服务静默重登后 `AccountOwner.generation` 失配）**：`campus_card_service.rs`、`evaluation_service.rs`、`finance_service.rs`、`network_account_service.rs`、`library_mutation_service.rs` 在 `silent_login()` 成功后验证账号未切换并刷新代次，同时保留切号与 A→B→A 防护及回归测试。
- **H-1（`cache.rs` 未饱和时间减法 Panic）**：`services/cache.rs` 以 `restored_age: Duration` + `saturating_add` 替代 `Instant::now() - age`，消除系统开机短于快照年龄时的下溢 Panic。
- **H-4（CGYY 安全与隔离）**：`adapters/cgyy_http.rs` 将公开 `venues` 读取改走 `send_anonymous`，收紧 `login` `<form action>` 校验（限定 `https://sso.buaa.edu.cn`、无 userinfo、默认端口 443）；`services/cgyy_service.rs` 补齐 `check_account_owner` 与按失败 token 值比对的 CAS 失效。
- **H-5 / L-5 / M-3（写操作取消、合流上限与异步防阻塞）**：`live/utilities.rs` 移除 `execute_cgyy` 的 `spawn_blocking(runtime.block_on(...))` 改为直接 `await`，区分 `GateTimeout`（`unavailable`）与 `InFlightTimeout`（`uncertain`）；`live/homework.rs` 为 `HOMEWORK_READ_GATE` 增加 3s 合流上限；`services/homework_submission_service.rs` 将 `journal::clear_record` 移至 `spawn_blocking`。
- **L-3 / L-1（Android Keystore）**：`CredentialVault.kt` 为读写入口加 `@Synchronized`，将 `resetKey(KEY_ALIAS)` 严格限定于密钥失效异常（`KeyPermanentlyInvalidatedException` / `UnrecoverableKeyException` / `InvalidKeyException`），避免瞬时写入失败破坏已有密文，并移除异常消息原文日志。
- **测试对齐**：`adapters/checkin_http.rs` 历史夹具对齐 M-7（改用 `TransportError::Unreachable` 触发直连→WebVPN 回退）。

### 冻结范围获准修订（20 个文件）
- **H-1（验证码刷新 `Instant` 减法 Panic）**：`session_service.rs`、`session_service/session_source.rs`、`session_service/gateway.rs` 用 `PendingLogin.revoked` 与 `refresh_nonce` 替代 `Instant::now() - Duration::from_secs(301)`，消除设备开机 5 分钟内刷新验证码 Panic 及锁中毒。
- **H-2 / L-4 / L-1（CookieJar 持久化契约、1970 前过期、公共后缀与脱敏 Debug）**：`foundation/cookie.rs` 统一 `store()` 与 `is_sane()` 校验规则并允许合法空值、强制 512 条上限淘汰（保护 `CASTGC`）、将 `< 1970` 的 `Expires` 映射为立即删除、拒绝公共后缀域，并实现脱敏 `Debug`。
- **H-3 / M-3（Cookie 持久化/登出/`purge_credentials` 竞态与同步 Vault 阻塞）**：`auth/session.rs` 用 `tokio::spawn` + `OwnedMutexGuard` 托管 `persist_cookie_update` 并新增 `run_serialized_cookie_write`；`session_service.rs` 与 `session_source.rs` 串行化 `persist_active_session`、通过 `pending_purge`（含登出 `generation`）与 `credential_vault_gate` 防止滞后清理误删新登录账号，并将 Vault 阻塞 I/O 迁至 `spawn_blocking`；`live/session.rs` 收紧超时兜底撤销边界。
- **H-6（重定向逐跳主机白名单与 `response_limit` 继承）**：`auth/redirect.rs` 拒绝含 userinfo 的重定向；`auth/session.rs` 在 `send_following_redirects` 中逐跳保留 `response_limit`/`binary_response` 并强制执行可信主机白名单（`buaa.edu.cn` / `*.buaa.edu.cn` 及显式发起的同域外链如 `pass.cc-pay.cn`）。
- **M-1 / M-2 / M-6 / L-6（认证与会话状态机）**：`session_source.rs` 在热恢复 `SessionExpired` 时调用 `clear_identity()`；`auth/mod.rs` + `session_source.rs` 避免 `ExistingSession` 捷径用未验证密码覆盖 Vault；`auth/uc.rs` 将 401/登录页 3xx 映射为 `SessionExpired`；`auth/login.rs` 改用 `cas::extract_execution` 检测登录页；`auth/cas.rs` 用精确 `host_str()` 替代子串匹配；`session_service.rs` 将 `ModuleAuthRequired` 冷却由 60s 收窄为 5s 去重窗口。
- **M-4（传输层与异步安全 Drop）**：`adapters/reqwest_transport.rs` 为非 ASCII UTF-8 响应头增加解码兜底、将读体错误统一归类为 `Unavailable`、配置 `tcp_keepalive(20s)` 与 `pool_idle_timeout(30s)`，并实现 `Drop` 调用 `shutdown_background()` 杜绝异步上下文 Drop Panic。
- **M-7 / L-1 / L-2 / L-4（路线回退、Vault 并发、WebVPN 解包）**：`auth/session/automatic_route.rs` 在 `verified_business_fallback` 空 WebVPN Jar 时短路跳过无效探测；`auth/session.rs` 仅在不可达/483 时回退且仅在成功时切换路由；`auth/mod.rs` 为 `Credentials` 实现脱敏 `Debug` 并新增 `supports_session_persistence()`（`keyring_vault.rs` 覆写为 `false` 且为索引读写加统一锁）；`live.rs` 的 `load_saved_credential` 纳入 `SESSION_ACCESS.read()`；`foundation/webvpn.rs` 解包协议相对网关跳转并校验解密主机字符。

## 验证证据与边界

- Rust 全量格式化、严格 Clippy（`-D warnings`）、workspace 单元测试（含全部新增回归测试）及 `scripts/check-session-regressions.py`（22/22 编译期变异全部检出）均离线通过。
- 完整镜像门禁 `bash scripts/check-mirror.sh` 与正常入口 ARM64 Debug APK 构建（含 Kotlin 编译）通过。
- **未覆盖边界**：本记录仅覆盖离线自动化测试与本地构建，**不包含真实校园网账号登录、真机切网或上游写操作实测**；正式发布 readiness 仍保持既有门禁状态，不据此放宽。
