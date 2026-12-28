# 2026-12-28 三端更新验证

工作树基于 Beta.17，未修改公开版本、标签、历史附件、最低版本或正式验收状态。首次启用需要手工安装带有新公钥的版本。

## 发布密钥

维护者授权新建独立 RSA-3072 密钥。仓库 Actions Secret `GINKGO_UPDATE_SIGNING_KEY` 已创建并核对名称，客户端只保留[发行公钥](../../rust/crates/ginkgo_upstream/src/codecs/update-public.pem)。SubjectPublicKeyInfo DER 的 SHA-256 为 `276b795dfa2a05b56ac593901dbb34cd5d918073043b792857b5324ff7b02a9f`。已对照 macOS 辅助工具的内置 DER 和 Android ARM64 桥接库中的公钥。未读回私钥，未用生产私钥签发任何更新包。发布流程会在上传前用内置公钥反验每个签名。

## 实测

- 本机 macOS，Flutter 3.47.0、Rust 1.99.0。运行 `bash scripts/check-mirror.sh`，Rust 检查、34 项会话回归变体、Flutter 分析、1,286 项 Flutter 测试和 FRB 再生成对照通过。正式公钥配置后重编宿主桥接库，复测 6 项 Rust 更新测试和 27 项 Flutter 更新测试通过。
- 独立临时密钥签发四类合成文件，验证签名、篡改及缺钥拒绝。另在隔离副本用临时公钥构建 Rust 动态库，运行签名脚本 → Flutter 规范化 → FRB → Rust 验签，三个桌面目标均通过，改动大小后全部拒绝。
- `rustc --edition=2024 --test packaging/updater/main.rs` 在本机运行 6 个测试。覆盖备份中断、部分写入、旧版恢复、新进程提前退出、错误回执、成功提交和无关文件保护。子进程为合成程序。
- Android 使用正常 main 入口构建 ARM64 Debug APK。未用 Android 发布证书签名，未在设备上执行系统覆盖安装。
- macOS 更新工具生成 arm64 与 x86_64 通用二进制并通过 ad-hoc 签名检查。Runner 结合现有插件模块通过 Swift 类型检查，Flutter ARM64 Release 的 App.framework 可单独编译。
- Xcode 的 SwiftPM 在当前沙盒中返回 `sandbox_apply: Operation not permitted`，本机创建测试 DMG 返回“设备未配置”。Parallels 无法在此会话初始化。未实测完整 macOS 应用从沙盒发起更新，未在 Windows 上运行安装版与便携版升级。桌面发布工作流增加了使用临时目录和合成程序的替换及回滚测试，尚无远端执行结论。

详见[升级边界](../UPDATES.md)与[验收待办](../MIRROR-TODO.md)。
