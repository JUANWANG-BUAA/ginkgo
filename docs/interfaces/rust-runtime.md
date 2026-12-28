# 组装（ginkgo_runtime）

> 本文件由 `scripts/generate-interface-index.py` 从源码生成，请勿手工编辑。
> 修改接口后运行 `python3 scripts/generate-interface-index.py` 重新生成；
> 手工总览与分层说明见 [INTERFACE-INDEX.md](../INTERFACE-INDEX.md)。
连接 core 与真实学校/平台实现；平台保险库选择。

## lib

- `pub fn get_or_retry<'a, T>( cell: &'a OnceLock<T>, gate: &Mutex<()>, create: impl FnOnce() -> Result<T, AppError>, ) -> Result<&'a T, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_runtime/src/lib.rs:14</sub>
- `pub type AppService = Workspace<SchoolClient<SharedReqwestTransport, PlatformVault>>;`
  <sub>type · rust/crates/ginkgo_runtime/src/lib.rs:33</sub>
- `pub struct PublicService` — Anonymous public campus service sharing the static `ReqwestTransport`
  <sub>struct · rust/crates/ginkgo_runtime/src/lib.rs:37</sub>
- `pub fn set_route(&self, preference: ginkgo_core::application::RoutePreference) {…}`
  <sub>fn · rust/crates/ginkgo_runtime/src/lib.rs:43</sub>
- `pub fn clear_snapshots(&self) {…}`
  <sub>fn · rust/crates/ginkgo_runtime/src/lib.rs:47</sub>
- `pub fn library_loans_portal_url() -> String {…}`
  <sub>fn · rust/crates/ginkgo_runtime/src/lib.rs:64</sub>
- `pub fn student_service_url(id: &str) -> Option<String> {…}`
  <sub>fn · rust/crates/ginkgo_runtime/src/lib.rs:68</sub>
- `pub fn create_service() -> Result<AppService, AppError> {…}` — Called lazily on the first command, never while Flutter initializes.
  <sub>fn · rust/crates/ginkgo_runtime/src/lib.rs:76</sub>
- `pub fn create_public_service() -> Result<PublicService, AppError> {…}` — Builds a lightweight anonymous public workspace sharing the process-wide
  <sub>fn · rust/crates/ginkgo_runtime/src/lib.rs:86</sub>
- `pub struct SharedReqwestTransport(Arc<ReqwestTransport>);` — Shared transport handle backed by a process-wide `ReqwestTransport`.
  <sub>struct · rust/crates/ginkgo_runtime/src/lib.rs:97</sub>
- `pub type BackgroundService = Workspace<SchoolClient<SharedReqwestTransport, ginkgo_upstream::auth::vault::MemoryVault>>;`
  <sub>type · rust/crates/ginkgo_runtime/src/lib.rs:122</sub>
- `pub fn create_background_service(owner: &str) -> Result<BackgroundService, AppError> {…}` — Background jobs cannot access passwords or persist session mutations.
  <sub>fn · rust/crates/ginkgo_runtime/src/lib.rs:126</sub>
- `pub fn create_empty_background_service() -> Result<BackgroundService, AppError> {…}` — Builds a signed-out background workspace sharing the process-wide background
  <sub>fn · rust/crates/ginkgo_runtime/src/lib.rs:138</sub>
- `pub fn has_saved_accounts() -> Result<bool, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_runtime/src/lib.rs:146</sub>
- `pub fn load_saved_credential() -> Result<Option<(String, String)>, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_runtime/src/lib.rs:154</sub>
- `pub fn purge_platform_vault() {…}` — Purge persisted session and every saved account directly from the platform
  <sub>fn · rust/crates/ginkgo_runtime/src/lib.rs:189</sub>
- `pub fn verify_credential_storage(account: &str, secret: &str) -> bool {…}`
  <sub>fn · rust/crates/ginkgo_runtime/src/lib.rs:199</sub>
- `pub async fn check_update( current: &str, ) -> Result<ginkgo_core::features::updates::UpdateSummary, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_runtime/src/lib.rs:205</sub>
- `pub async fn check_platform_update( current: &str, target: ginkgo_core::features::updates::UpdateTarget, ) -> Result<ginkgo_core::features::updates::UpdateSummary, AppError> {…}`
  <sub>fn · rust/crates/ginkgo_runtime/src/lib.rs:214</sub>
