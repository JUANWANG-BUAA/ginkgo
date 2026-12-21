# 2026-12-18 审计记录：macOS 取消系统钥匙串并改用沙盒私有加密文件保险库

## 1. 背景与用户明确授权

2026-12-18，用户在准备使用 Flutter + Rust macOS 桌面版进行本地实测时明确反馈，本地构建每次都会反复弹出 macOS 系统钥匙串密码询问（等同于无法正常“记住密码”），并要求取消 macOS 版的系统钥匙串接入。

经向用户报告根因（本机无稳定代码签名身份导致 ad-hoc 构建每次改变 CDHash，旧版 macOS 登录钥匙串 ACL 重复弹窗）及涉及的冻结文件边界后，用户通过选项明确回复授权：

> “取消 macOS 钥匙串，改为沙盒私有加密文件（支持重启后继续记住密码，永不弹钥匙串窗；授权窄范围解冻 macOS vault）”

本次修订承接 [2026-12-11 全量解冻审计](2026-12-11-rust-flutter-decoupling-and-network-hardening.md) 的既往 32 项获准修订，仅在原有 32 项中更新以下 **3 个 macOS 保险库相关文件**，不新增冻结清单内文件、不改动 `rust/Cargo.lock`、不改动 Beta.9 原始 64 项 `files` 基线，亦不触碰 Android/Windows、CAS、Cookie、重定向、路线状态机或 HTTP 传输代码：

1. `rust/crates/ginkgo_upstream/src/auth/platform/keyring_vault.rs`
2. `rust/crates/ginkgo_upstream/src/auth/platform/mod.rs`
3. `rust/crates/ginkgo_upstream/Cargo.toml`（仅将 `keyring` 目标条件收窄为 `cfg(target_os = "windows")`，彻底移除 macOS 编译期与运行期钥匙串依赖，`rust/Cargo.lock` 保持零改动）

## 2. 技术实现与安全边界

- **Windows 与 Android 零改动**：`#[cfg(target_os = "windows")]` 保留原 `KeyringVault`（Windows Credential Manager）；Android 保留原 `AndroidVault`（Android Keystore）。
- **macOS 沙盒加密文件保险库（`MacosFileVault`）**：
  - 存储目录：`$HOME/Library/Application Support/cn.edu.buaa.ginkgo.mirror/vault/`（在开启 `com.apple.security.app-sandbox` 的 macOS 应用中，系统自动重定向至应用私有沙盒容器 `~/Library/Containers/cn.edu.buaa.ginkgo.mirror/Data/Library/Application Support/cn.edu.buaa.ginkgo.mirror/vault/`），目录权限 `0700`，文件权限 `0600`。
  - 加密信封（Encrypt-then-MAC）：`vault.key`（`OsRng` 生成的 64 字节随机密钥，32 字节 AES-256 加密密钥 + 32 字节 HMAC-SHA256 认证密钥，`O_CREAT | O_EXCL` + `0600` 创建）与 `credentials.v1.enc`（`GKV1` 魔数 + 16 字节随机 IV + AES-256-CFB 密文 + 32 字节 HMAC-SHA256 标签；纯 Rust FIPS 180-4 SHA-256 与 RFC 2104 HMAC-SHA256，零新增第三方依赖）。
  - 原子替换与故障关闭：写入临时文件后 `sync_all` 再原子 `rename`；拒绝符号链接、非普通文件、超过 256 KiB 的文件、先校验常时间 MAC 再解密，任何损坏或篡改均返回 `ErrorCode::CredentialStore`（不静默视为空）；退出登录删除最后一个账号后同步移除 `credentials.v1.enc`。
  - 保持 `supports_session_persistence() == false`：macOS 端会话 Cookie 仍仅驻留进程内存，不落盘。
- **已知安全权衡（须向用户透明说明）**：
  - 取消系统钥匙串后，密钥文件与密文同位于当前用户沙盒目录（权限 `0600`），可隔离其他沙盒应用并避免磁盘明文密码与钥匙串反复弹窗，但其防护强度低于硬件保护的系统钥匙串 / Secure Enclave（拥有当前 macOS 登录用户完整文件系统访问权的非沙盒进程或 root 仍可读取两个文件）。

## 3. 核验证据

- `MacosFileVault` 单元测试（隔离临时目录，不读写真实用户目录）：覆盖 NIST SHA-256 与 RFC 4231 HMAC-SHA256 标准向量、保留账号名拦截、加密往返 / `0700`/`0600` 权限 / 无明文落盘 / `verify_vault_round_trip` / 删空自动清理、密文篡改及符号链接拒读。
- 完整基线检查：`python3 scripts/check-network-freeze.py`、`scripts/check-network-freeze-test.py`、`bash scripts/check-mirror.sh` 与 macOS Flutter 桌面构建验证通过。
