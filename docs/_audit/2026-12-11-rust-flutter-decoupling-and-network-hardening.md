# 2026-12-11 全量解冻：网络与会话缺陷修复、Rust/Flutter 解耦与 Edition 2024 升级记录

## 1. 授权与冻结治理

2026-12-11，经全仓分阶段审查与方案汇报后，用户明确回复“同意全部解冻，开始操作”，授权对共享网络与认证冻结范围内的相关文件及跨层 Rust / Flutter 工程同步实施缺陷修复、模块解耦、Rust Edition 2024 升级与回归加固。

- **不可变冻结基线保持不变**：产品基线仍为 Android Beta.9（`android-v0.1.0-beta.9` / `c4afc0c3f5edad5cded1352da5b536001edb430a`）；`docs/network-freeze.json` 中的 `schema`、`baseline_commit`、`baseline_tag`、`patterns` 及全部 64 项原始 `files` 哈希均保持原样不动。
- **逐字固定获准修订摘要**：仅更新 `docs/network-freeze.json` 的 `authorization_record` / `authorized_revisions` 与 `scripts/check-network-freeze.py` 的 `APPROVAL_RECORD` / `APPROVED_REVISIONS`，锁定全部 **32 个**与 Beta.9 基线字节不同的受保护文件（其中 31 个较 2026-12-04 更新或首次偏离基线，`rust/crates/ginkgo_upstream/src/auth/uc.rs` 保持 2026-12-04 获准修订不变）；受保护模式内 **0 个新增文件、0 个删除文件**。
- **既有锁文件与未提交功能完整保留**：`rust/Cargo.lock` 保持原字节不变；工作树中既有的图书馆扫码（QR 选座/ISBN 查书）代码、文档与测试完整保留未回退。
- **后续仍默认冻结**：本次授权仅覆盖下表已落地的 32 项修订摘要；后续任何针对冻结范围的新改动均须重新向用户汇报并获得新的明确授权。

## 2. 获准修订的冻结文件清单（共 32 项）

| 冻结路径 | 当前 SHA-256 摘要 | 修订说明 |
| --- | --- | --- |
| `rust/Cargo.toml` | `4330bf7af8a9ac38c4bde8e4690eb336acb706cb2eed88330d110e8f754ad501` | 升级至 Edition 2024 / `resolver = "3"`，集中 `[workspace.dependencies]`、新增 `[workspace.lints]` 与 release `strip = "symbols"`（`rust/Cargo.lock` 未改动） |
| `rust/crates/ginkgo_core/Cargo.toml` | `c44cb09faf11af7aaf85f8ec7d335fb2574edc4b877a1cab6528bb997c37c58c` | 迁移至 workspace 依赖与 `[lints] workspace = true` |
| `rust/crates/ginkgo_domain/Cargo.toml` | `fddea384f7d3692624119f59477403dae1ce1600f82836e95a7fd52ad024d8e4` | 迁移至 workspace 依赖与 `[lints] workspace = true` |
| `rust/crates/ginkgo_flutter_bridge/Cargo.toml` | `129f3b1a6225075558ed7c7ca49752693340f278d7d3dae0c4d4dabd00efbc04` | 迁移至 workspace 依赖与 `[lints] workspace = true`，移除未使用 `staticlib`（保留 `cdylib`/`rlib`） |
| `rust/crates/ginkgo_flutter_bridge/src/api/live/session.rs` | `3fff348a3b2251d39a7f8efd70e337ea3a0732c91ba7d05ef12e45e0442381b1` | 冷 `sign_out` 纳入 `SESSION_ACCESS.write()` 消除与恢复/读取凭据竞态；单测隔离宿主 Keychain；补齐门控等待回归测试 |
| `rust/crates/ginkgo_runtime/Cargo.toml` | `e38bcba4dc2b963c921ad9cf540f8eb02bb12492f931c74fa5144dec9653dc13` | 迁移至 workspace 依赖与 `[lints] workspace = true` |
| `rust/crates/ginkgo_upstream/Cargo.toml` | `06c511d046c6dd96ced9568e14828cff0749db2b026599081c64cf7d1f575852` | 迁移至 workspace 依赖与 `[lints] workspace = true` |
| `rust/crates/ginkgo_upstream/src/adapters/reqwest_transport.rs` | `54245491d5493157827bc1f1103188f3cc03b3281e1105efcc2e4bd74985674a` | 传播 `scoped_client` 初始化错误、POST 等待响应头超时归类为 `Unavailable`、请求头去重与非 UTF-8 Latin-1 响应头保留 |
| `rust/crates/ginkgo_upstream/src/adapters/reqwest_transport/lifecycle_tests.rs` | `18f07ec6b9168bdb7552335bfe115ed5ad0c80a1e8ed1032a9d183393b0d1636` | 补齐 POST 响应头超时归类、Latin-1 响应头保留与大小写混合请求头去重回归测试 |
| `rust/crates/ginkgo_upstream/src/auth/cas.rs` | `9273dc0ebddad60c43d0064ce660978b69cb9ddae173d3cedc96966fba44dbee` | 单遍 O(N) `decode_entities`、属性顺序无关的 `extract_execution` 与对应回归测试 |
| `rust/crates/ginkgo_upstream/src/auth/login.rs` | `1c0f6d5b7115182b69486fdf8e0483ac480b01311fff556fc0e194a40cc0d035` | 接入 `auth/redirect.rs` 可信主机白名单，清理死代码 `establish_webvpn_session`/`login_with_store` 与 Edition 2024 语法适配 |
| `rust/crates/ginkgo_upstream/src/auth/mod.rs` | `203130f9f49e071fd443ada97a1353a23afd2fa435635aef855779c3b295e2f3` | 移除死导出，保留脱敏 `Debug` 与凭据保险库契约 |
| `rust/crates/ginkgo_upstream/src/auth/platform/android_vault.rs` | `7e0706b3a90d9f09753778a2473e84f371fd48aac1efa74b2c556d7c6f169edc` | Edition 2024 `unsafe_op_in_unsafe_fn` 适配（`JavaVM::from_raw` 显式内层 `unsafe` 块与 `SAFETY` 说明） |
| `rust/crates/ginkgo_upstream/src/auth/platform/keyring_vault.rs` | `e4f3dc77f602e71cee0c318442f1f4ea4ba3f68de4f27e320db1498aaacff63b` | 进程级 `INDEX_LOCK`、拒绝空账号与保留索引名 `__ginkgo_accounts__`、索引写入失败回滚凭据与单元测试 |
| `rust/crates/ginkgo_upstream/src/auth/platform/mod.rs` | `62af900eb989fc5779cd935b135a99ad475b1eb7df688d333b9f31befe2e3692` | 收紧 `UnsupportedVault`（显式返回 `CredentialStore` 错误、`supports_session_persistence() == false`） |
| `rust/crates/ginkgo_upstream/src/auth/redirect.rs` | `23b89d3d59b89036478d4626730b80163bc81d28c274b75c44000c13ec9178e9` | 共享 `buaa.edu.cn` / `*.buaa.edu.cn` 可信重定向白名单（含大小写无关 `initial_host` 与 userinfo 拦截） |
| `rust/crates/ginkgo_upstream/src/auth/session.rs` | `0e0150c00d1861a6b16f42c49eeefe414237c051f207a67f5d406e22424dcefa` | 统一 `persist_cookie_update_checked` 释放锁后再读快照、`PersistedSession` 5 分钟时钟回拨容错、`Handle::try_current()` 安全回退、`direct_cookie_value` 泛化与重定向白名单 |
| `rust/crates/ginkgo_upstream/src/auth/session/automatic_route.rs` | `999c7225c3916499e25e5e51d51e42c53cdb0695a78b7906d76b45327943b0e6` | 瞬时探针失败 TTL 收窄（60s→5s）、网关 5xx/483 不钉死 WebVPN 路由、经 `persist_cookie_update_checked` 消除持锁读快照 |
| `rust/crates/ginkgo_upstream/src/auth/tests.rs` | `9eb0e9c1ad30e5c635f2d2087ced05a180c7f5cbc21d1c3226f84b8553806ec5` | 新增不可信重定向拒绝、WebVPN 相对 `/login` 识别与网关异常不钉死回退回归测试 |
| `rust/crates/ginkgo_upstream/src/auth/uc.rs` | `79a2dfe201480c0163c8a41711d8910f0147e36b0d7949f54b3c42ef90ed5504` | 保持 2026-11-26 / 2026-12-04 获准修订不变（WebVPN XHR `/login` 响应与 401/3xx 归类为 `SessionExpired`） |
| `rust/crates/ginkgo_upstream/src/foundation/cookie.rs` | `2a5a3e171776ef2b092a195d83c1bd8d00da389aaa84df41a1ebe4e7ea786862` | 抽离非冻结 `cookie_date.rs`/`cookie_domain.rs`、RFC 6265 日期/域校验（拒 IPv4 后缀/点域/双前导点/公共后缀）、过期感知查询与 `wengine_vpn_ticket*` 淘汰保护 |
| `rust/crates/ginkgo_upstream/src/foundation/http.rs` | `3a2387db17d8cbe32e6a69e23c9b342d9afdcd327a3918b1a88eab808cc27d91` | 请求头大小写无关去重、`HttpResponse` 脱敏 `Debug` 与对应单元测试 |
| `rust/crates/ginkgo_upstream/src/foundation/webvpn.rs` | `444fc2ce28c2bc45d7406bb72dfcf1b0f35ab830b28c78c0b2fc86a778b896ce` | `normalize_gateway_response` 规范化网关 `/login` 跳转、直连 `/http/...` 路径不再误劫持、非 HTTP scheme 防护与字节安全 hex 解码 |
| `rust/crates/ginkgo_upstream/src/services/session_service.rs` | `36d3d10d43bc81d43c09379f7f99dea2d95bbf447eb329de0b836ec735d9113a` | 将 11 项业务模块状态抽离至非冻结 `services/module_state.rs`（`ModuleRuntimeState` + `GenerationScoped<ModuleTokens>`）、强制三级锁序、清理 `recovery_credentials` 并收敛自动回退辅助 |
| `rust/crates/ginkgo_upstream/src/services/session_service/gateway.rs` | `2a08a89f2acb54ffaea6c85a2cd6de13419ba3068cb977349bb7f58ab2c905d6` | 统一 `PendingLogin` 挑战槽位、`CaptchaRequired` 豁免 60s 冷却、失配/撤销后 Cookie 回滚及防锁定回归测试 |
| `rust/crates/ginkgo_upstream/src/services/session_service/session_source.rs` | `3d423fade21a9688e5e3d5307181f8c0d62ab6c1bc8f39cba4c1e78b25b7e55d` | 凭据库串行化与取消安全 `pending_purge`、`sign_in`/`silent_login`/`restore` 全路径代次校验与回滚、失败冷恢复清理旧 Cookie、透传 Vault 错误与三级锁序 |
| `rust/crates/ginkgo_upstream/src/services/tests/automatic_route.rs` | `5c5de9b5f152d0a750cda890d71fdca3897d42cc1ddf8022186975d89cf90b9e` | 适配 `ModuleRuntimeState` token 访问与 `ReadSnapshot<T>` `.data` 字段 |
| `rust/crates/ginkgo_upstream/src/services/tests/session.rs` | `b968e4ae27858a0fc0b8f18a6301caf03f045b08ff8dee11e0e34f01d34212ab` | 补齐 `pending_purge` 取消安全、并发 `sign_out` 对 `sign_in`/`silent_login`/`restore` 隔离、冷恢复清理、Vault 错误透传及锁序回归测试 |
| `rust/crates/ginkgo_upstream/src/services/tests/session_lifecycle.rs` | `308f64431ef92c572149621ec5eaa496f87adabc3c9b84f1d5c740ddad06fbb5` | 适配 `ReadSnapshot<T>` `.data` 访问（生命周期断言不变） |
| `rust/crates/ginkgo_upstream/src/services/tests/session_protocol.rs` | `727606ce46edd2b38c361c4fb686bcbcbadb5df290adb75e37c8a8a48b67e2f8` | 适配 `ReadSnapshot<T>` `.data` 访问（协议转录断言不变） |
| `rust/crates/ginkgo_upstream/tests/transport_loopback.rs` | `2233cd78cabadc5c09bf59c3bcdd3064fd626c6b6b644ea97c56950f58a81ee5` | 集成测试头部添加 `#![allow(clippy::unwrap_used)]` 适配 workspace lint |
| `scripts/check-session-regressions.py` | `4fc20399295f273d58dba0045b385227332acd27b8e9f39e82b4729139b1a842` | 变异回归门禁由 22 项扩展至 34 项（覆盖重定向白名单、登出/恢复代次校验、Cookie 清理、Vault 错误透传、WebVPN 跳转、验证码不锁定、IPv4 Cookie 防护与 POST 超时归类） |

## 3. Rust 阶段 1–4 实施与独立复核摘要

### Stage 1：Workspace、Edition 2024、`ginkgo_domain` 与 `ginkgo_core`
- **Workspace 升级与静态门禁**：`rust/Cargo.toml` 升级至 `edition = "2024"`、`resolver = "3"`，集中 5 个 crate 的 `[workspace.dependencies]` 与 `[workspace.lints]`（`cfg(frb_expand)`、`await_holding_invalid_type`、`unwrap_used`）；新增 `rust/clippy.toml`（约束 `ginkgo_upstream::foundation::mutex::Guard` 不跨 `.await`、`allow-unwrap-in-tests`、`allow-expect-in-tests`、`future-size-threshold = 16384`）与 `rust/rustfmt.toml`（`style_edition = "2021"` 避免无关代码与生成物抖动）；`.cargo/config.toml` 与 `rust/Cargo.toml` 增加 release `strip = "symbols"`；`ginkgo_flutter_bridge` 移除未使用 `staticlib`（仅保留 `cdylib`/`rlib`）；`scripts/check-mirror-architecture.py` 将同步锁跨 `.await` 检查扩展至全部 5 个 crate。
- **`ginkgo_domain` 标准化**：将 `TodayOutcome`、`GradeOutcome`、`LibraryVenuesOutcome`、`LibraryBookingsOutcome`、`CheckInOutcome`、`ClassroomOutcome`、`LibraryStatsOutcome`（新增 `stale: bool`）统一为 `ReadSnapshot<T>` 别名，FRB 契约零漂移；将领域值类型从 `ports/{learning,homework_submission}.rs` 迁至 `features/{learning,homework}.rs` 并保留兼容重导出；将 ISO/IEC 18004 QR 编码器迁至 `foundation/qr.rs` 返回 `Result<(u16, Vec<bool>), AppError>`；将 CGYY 4 小时取消规则抽至 `features/cgyy.rs`。
- **`ginkgo_core` 异步安全与存储加固**：在 `cgyy_pending_store.rs` 引入无 `tokio` 依赖的异步端口 `CgyyPendingStore`（RPITIT `+ Send`）与 `SyncFileCgyyPendingStore`，并在 `ginkgo_flutter_bridge` 通过 `TokioCgyyPendingStore`（`spawn_blocking`）挂载；`application/cgyy.rs` 以强类型 `CgyyEnvelope` 替换二次 `serde_json::Value` 解析；`application/tasks_service.rs` 引入 `TaskCommand<'a>` 收敛参数列表；`tasks_store.rs` 强制绝对路径与非空账号、2 MiB 读写上限、目标与 `.tmp` 文件符号链接/常规文件校验，并在 Windows `rename` 前显式 `drop(output)` 释放文件句柄；`GraduateCreditMapOutcome` 收敛为 `DataOutcome<GraduateCreditMap>`。

### Stage 2：冻结网络、认证、传输与会话加固（3 P0 + 8 P1 + 状态解耦）
- **P0 修复**：
  - **P0-1 锁层级固化**：在 `session_source.rs`、`session_service.rs`、`auth/session.rs` 与 `automatic_route.rs` 强制 Level 1（`Session`）→ Level 2（`SchoolClient.identity` → `SchoolClient.route`）→ Level 3（`ModuleRuntimeState`）锁序，经 `persist_cookie_update_checked` 释放 `cookie_persistor` 锁后再读 Cookie 快照，消除 ABBA 死锁风险。
  - **P0-2 退出/清理与恢复竞态收敛**：通过 `credential_vault_gate` + `drain_cookie_writes()` 串行化 `restore`/`saved_credential`/`sign_in`/`apply_route_change`/`purge_credentials`；取消安全保留 `pending_purge`（完成清理后才清除，获取门锁后二次复核）；修复冷 `sign_out`（未初始化 `SERVICE` 时）在 `SESSION_ACCESS.write()` 内执行 `ginkgo_runtime::purge_platform_vault`；隔离宿主 Keychain 单测副作用。
  - **P0-3 可信重定向白名单**：`auth/redirect.rs` 统一强制 `buaa.edu.cn`/`*.buaa.edu.cn` 主机白名单（含大小写无关 `initial_host` 与 userinfo 拒绝），覆盖 `auth/login.rs`、`auth/uc.rs` 与 `Session::send_following_redirects`。
- **P1 修复（8 项）**：全路径登录/静默重登/网关登录/恢复代次校验与 Cookie/Vault 回滚（含并发 `sign_out` 拦截）；失败冷恢复后新登录清理残留 Cookie 并重置路线；WebVPN 相对 `/login` 跳转规范化与直连 `/http/...` 路径隔离；`CaptchaRequired` 豁免 60s 冷却且消耗挑战时清冷却；瞬时探针失败 TTL 收窄为 5s 且 `PersistedSession` 容忍 5 分钟时钟回拨；`CookieJar` RFC 6265 校验强化、拆出非冻结 `cookie_date.rs`/`cookie_domain.rs` 及保护 `wengine_vpn_ticket*`；Vault 错误透传、`KeyringVault` 进程级 `INDEX_LOCK`/保留键拦截/失败回滚、`UnsupportedVault` 显式报错、`CredentialVault.kt` 脱敏异常传播；HTTP/Transport/CAS/WebVPN 边界加固与进程级静态 `SharedReqwestTransport`。
- **`SchoolClient` 解耦**：将 11 项业务模块状态抽离至非冻结 `services/module_state.rs`（`ModuleRuntimeState` 与 `GenerationScoped<ModuleTokens>`），冻结核心仅持有认证、路线与会话治理状态；`SchoolClient` 与 `Session` 移除业务耦合方法与死代码。

### Stage 3：非冻结 Upstream、Runtime 与 Bridge 解耦
- **正确性与隔离修复**：将 `homework_submission_service` 的 `journal::record_path` 移出互斥锁进入 `spawn_blocking`；`cgyy_service` 为 `cgyy_token` 增加 `cgyy_token_gate` 单飞保护并将 `vault.load` 移入 `spawn_blocking`；通过 `services/recovery.rs` 的 `TrackedOwner` 与 `RecoveryPolicy` 在全部业务服务中校验账号与代次（拒绝退出/切号/`A→B→A` 跨代写回）；通过 `adapters/{gateway,redirect_chain,headers,spoc_auth}.rs` 修复多处 WebVPN 跳转与错误分类边界；`ReadSnapshots::poison_events()` 纳入 `learning` 缓存；`learning_service` 在静默重登后释放原请求票据并保留观测遥测；`api/live/runtime.rs` 集中 `bound_service`/`with_session_read_service`/`with_module_read_service`/`with_public_read`/`SubmitOutcome`，修复此前被吞掉的 `service()` 初始化错误并区分 `GateTimeout`（`notSubmitted`）与 `InFlightTimeout`（`uncertain`）；`checkin_load_progress` 改用 `SERVICE.get()` 避免只读观测触发运行时初始化；修复 `learning_tests.rs` 并行测试锁争用。
- **结构拆分与公共抽取**：新增 `codecs/{html,json}.rs`（单遍实体解码与嵌套表解析）、`services/public_client.rs`（`PublicClient<T>` 与 `ginkgo_runtime::PublicService` 共享 `SharedReqwestTransport`，匿名公开读不再触发账号主服务初始化）、`api/dto_mappers.rs`；将大文件拆分为 `codecs/network_account/`、`services/cgyy_booking_service/`、`services/schedule_service/`、`api/live/{tasks,cgyy,campus_info,public_catalog,snapshots,updates,library_loans,lifecycle_tests}.rs`；将 `services/contracts.rs` 迁出生产库至 `tests/contracts/router.rs`，删除冗余空桩。

### Stage 4：独立只读 Rust 验证（零阻塞项通过）
- 独立只读复核捕获并验证 4 项修复闭环：`android_vault.rs` Edition 2024 `E0133` 内层 `unsafe`、`ginkgo_flutter_bridge/src/lib.rs` `JNI_OnLoad` `unsafe` 签名、`session_source.rs` 并发 `sign_out` 对 `restore()` 全路径代次校验（新增变异 #34 `restore-generation-check-before-commit`）、`tasks_store.rs` Windows `rename` 前 `drop(output)`。
- 交叉验证覆盖 macOS 宿主 Clippy/测试、`x86_64-unknown-linux-gnu`（`UnsupportedVault` 分支）Clippy，以及 Android NDK `28.2.13676358` 下 `aarch64-linux-android` 的 `cargo clippy --workspace --all-features --locked -- -D warnings` 与 `ginkgo_upstream --no-default-features` 检查（均 0 告警）；`scripts/check-session-regressions.py` 检出 **34/34** 编译期变异。

## 4. Flutter 阶段 5 盲审、修复与独立复核摘要

- **静态规则与架构基线**：对照 Flutter 3.47 / Dart 3.13 实践在 `flutter/analysis_options.yaml` 启用 `cancel_subscriptions`、`close_sinks`、`literal_only_boolean_expressions`（0 告警）；全部非生成 `flutter/lib/**/*.dart` 保持 `<= 600` 行上限；既有 11 个图书馆扫码文件及测试完好无损。
- **关键 P0/P1 缺陷修复**：
  - `main.dart` 与 `service_capabilities.dart`：引入 `_sessionGeneration` 阻止迟到 `restoreSession()` 覆写退出或切号；经 `_resolveWorkspaceService()` 缓存账号绑定服务避免无关重建（如 `UpdateGate`）重置页面，并在 `signOut`/`reauthenticate`/`signedIn` 时调用 `_resetBoundLiveService()` 与 `SessionMemoryCache.shared.clearAll()`；为 `ServiceCapabilities.resolve` 增加 `Expando` 缓存与值相等实现。
  - `schedule_page.dart` 与 `grades_page.dart`：将 `_accountEpoch` 与请求序号分离，修复页面初始化时并发读取静默丢弃已保存自定义课程/预置方案的缺陷。
  - `cgyy_booking_page.dart` 与 `session_memory_cache.dart`：移除进程级静态草稿表 `_drafts`（消除跨账号隐私泄露与退出残留），改由网关 `Expando` 作用域的 `SessionMemoryCache`（`CgyyDraftSnapshot`）承载并随 `clearAll()` 清空；替换 `build()` 中的 `int.parse` 为安全解析，补齐 `_restoringDraft` 与 `_generation` 守卫。
  - `native_learning.dart` 与 `native_homework_files.dart`：消除 25 处 `_owner!`/`r.data!` 强解包，改为类型化 `FailureCode.sessionExpired`/空值检查；为 `reconcileHomeworkFile` 补齐 `boundedNativeRead`。
  - 本地存储与 Windows IO（`local_feature_file_store.dart`、`offline_cache_store.dart`、`workspace_shortcut_preferences.dart` 等）：替换泄漏队列为 `KeyedSerialTaskQueue`；`OfflineCacheStore` 串行化读取与 `clearAccount` 并在根路径瞬时失败后允许恢复；统一识别 POSIX `ENOENT`（2）与 Windows `ERROR_FILE_NOT_FOUND`（2）/ `ERROR_PATH_NOT_FOUND`（3）；将 Windows `.bak` 移出 `staging` 目录避免清理阶段误删唯一备份。
  - 生命周期与监听修复：`ServiceHealthTracker._notifySafely()` 在 `SchedulerPhase.persistentCallbacks` 期间延后合并通知，修复懒加载 Sliver 子项在 build 期触发兄弟监听报错；事件回调与异步处理统一由 `.of(context)` 迁至 `.read(context)`（新增 `CourseVisibilityScope.read`）；`CheckInPage` 定时器改用非订阅 `TickerMode.getValuesNotifier`；补齐 `CheckInLoading` `_generation`、`BykcPage` `forcedRun` 强制刷新合流、`LearningCoursePage` `_courseEpoch`/`_navEpoch` 隔离、`SettingsPage` `_serviceEpoch`、`LearningAnnouncementPage` 空安全与 `HomeworkPage` 服务切换重置。
- **共享抽取与页面瘦身**：新增 `application/safe_change_notifier.dart`、`application/serial_queue.dart`、`infrastructure/atomic_file.dart`、`infrastructure/native_platform_actions.dart`、`shared/currency_format.dart`、`widgets/sensitive_balance_chrome.dart`（`SensitiveBalanceToolbar` + `AdaptiveGroupedPageScaffold`）、`features/auth/login_form_section.dart` 与 `features/settings/settings_route_section.dart`。
- **独立复核（Stage 5B）**：首轮独立审计指出的 8 项问题及 1 项构帧通知缺陷全部闭环修复并新增 27 项单元测试与 widget 回归测试；全量 `flutter analyze` 0 问题、`flutter test` 1,001 项通过（含 2 项宿主桥接测试，0 跳过）、9/9 历史 Beta Flutter 回归验证通过。

## 5. 端到端门禁与未覆盖边界

- **端到端验证**：最终改动完成后在 macOS 宿主执行 `GINKGO_FORCE_SESSION_REGRESSIONS=1 bash scripts/check-mirror.sh` 与 `git diff --check`，覆盖网络冻结门禁及其反例自测、架构边界、设计 token、UI 文案、接口索引与架构快照新鲜度、API/契约锁、34/34 会话变异回归、Rust 全量 `fmt`/`clippy`/测试、Flutter 分析与全量测试（含 `GINKGO_HOST_BRIDGE`）及 FRB 绑定零漂移校验。
- **明确未覆盖边界**：
  - 本次验证仅覆盖 **macOS 宿主自动化门禁与 Android NDK（`aarch64-linux-android`）Rust 交叉编译/Clippy 检查**。
  - **未执行**真实北航账号登录/验证码、真实物理 Android 设备或模拟器端到端运行、真实学校上游写操作（签到/作业提交/图书馆选座/CGYY 预约），也**未在原生 Windows 主机执行 MSVC 工具链编译与集成测试**（Windows 侧以源码/非 Unix 目标检查及后续远端 Windows CI 为准）。
  - Android 正式发布 readiness 仍保持 `blocked`，本次记录不解除真机/真实账号/人工安全审查要求。
