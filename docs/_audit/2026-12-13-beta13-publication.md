# Beta.13（Android + Desktop）发布与三端验收审计记录

日期：2026-12-13  
发布版本：`0.1.0-beta.13+23`（`android-v0.1.0-beta.13` / `desktop-v0.1.0-beta.13`）  
发布方式：按维护者明确指令手动签名打包并发布 GitHub Prerelease；正式验收机器记录 [android-release-readiness.json](../android-release-readiness.json) 保持 `blocked`，不以离线/合成/模拟器测试替代物理真机与真实校园账号验收。

## 1. 本次发布涵盖的核心变更

- **功能与体验**：图书馆扫码查书与座位扫码入口、课表离线缓存单记录去重与旧缓存兼容、本机自建课程按学期绑定与损坏保护/草稿保留、单节重叠课程 `+N` 标记避让课名与读屏保留教室、「今天」与「作业」跨页共享 `HomeworkFeed` 缓存源、跨午夜按模块无感刷新、离线启动直达非首页主标签连接状态条。
- **架构与底层加固**：Rust Edition 2024 与依赖/lint 统一、2026-12-11 获准解冻的网络与会话栈加固（保留 Beta.9 冻结基线与 `docs/network-freeze.json` 门禁）、并发无感续期合流、Bridge 按域拆分与 `main.dart` 会话壳瘦身。
- **构建与 CI/CD 优化**：
  - `flutter/android/app/build.gradle.kts` 在单目标 `android-arm64` 构建时收窄 `ndk.abiFilters` 为纯 `arm64-v8a`，实测消除扫码插件传递的多 ABI `.so`。
  - `.github/workflows/mirror.yml` 新增 `concurrency` 取消旧 PR 运行、Rust/Gradle/FRB 工具二进制缓存、补齐 `check-ui-language.py` 与 Debug APK 单 ABI 校验、精简 Windows 重复构建。
  - 新增 `.github/workflows/desktop-release.yml` 统一双端（macOS + Windows）发布流水线，以及本地与 CI 共用的 `scripts/build-android-release-apk.sh`、`scripts/build-windows-release.ps1`；`ci.yml` / `ios.yml` 改为按 Apple 路径精确触发；`scripts/check-mirror.sh` 为本地 FRB 漂移检查新增输入哈希缓存。
  - 修复历史漂移集成测试（`today_test.dart`、`schedule_test.dart`、`windows_test.dart` 及 `support.dart` 零位移拖拽误触缺陷）。

## 2. 自动化与三端实测验证证据

| 平台 / 层级 | 验证内容 | 结果 |
| --- | --- | --- |
| 共享基线（macOS 宿主） | `bash scripts/check-mirror.sh`、`python3 scripts/check-mirror-windows-cmake.py`、`git diff --check` | **PASS**（网络冻结 64 项零漂移、架构/Token/UI/文档/契约/官网脚本 7/7、Rust 全工作区测试、`flutter analyze` 0 issues、Flutter 宿主测试 1,031/1,031、FRB 零漂移） |
| Android 模拟器（`Medium_Phone_API_37.0` / `emulator-5580`） | `auth_test.dart`（2/2）、`startup_test.dart`（1/1）、`workspace_polish_test.dart`（1/1）、修复后 `today_test.dart`（2/2）与 `schedule_test.dart`（1/1） | **ALL PASS** |
| Android 正式签名 Release APK | `scripts/build-android-release-apk.sh`：`--pub` 生产插件注册表（零 `integration_test`）、`aapt` 确认 `versionName='0.1.0-beta.13'` / `versionCode='23'` / 非调试 / `native-code: 'arm64-v8a'`、`zipalign -c -P 16 -v 4`、`apksigner verify`（`CN=Ginkgo Android Alpha`） | **PASS** |
| macOS Universal DMG（macOS 27.2.1 `darwin-arm64`） | `scripts/build-macos-flutter-dmg.sh`：Universal（`x86_64` + `arm64`）Release App + Rust framework、`otool -L` 仅系统库、`Ginkgo Local Signing` 深度 `codesign --verify --deep --strict`、`/tmp/ginkgo-macos-smoke` 隔离目录冷启动 4s 无错误、`hdiutil verify` CRC32 VALID 与挂载复验 | **PASS** |
| Windows x64（Parallels Windows 11 VM 本地 NTFS） | `check-mirror-windows-paths.ps1`、7 个聚焦单测/Widget 测试文件（71/71）、修复后 `integration_test/windows_test.dart -d windows`（2/2，含 Rust DLL 与 Windows Credential Manager）、`scripts/build-windows-release.ps1 -VerifyInstaller`（Release bundle 校验、Inno Setup 6.7.4 安装器编译与静默安装/卸载往返、便携 ZIP 校验） | **PASS** |

## 3. 交付产物与 SHA-256

| 产物 | 大小 | SHA-256 |
| --- | --- | --- |
| `Ginkgo-0.1.0-beta.13-android-arm64.apk` | 49 MiB | `d261020595491a3956244f13482d4065b69305054218d9a8c72b5aea886a7040` |
| `Ginkgo-0.1.0-beta.13-macos-universal.dmg` | 45 MiB | `870ab44c67cd8509c942d4f9655a4cd4148bf41cefbe032742ddd01ef4226041` |
| `Ginkgo-0.1.0-beta.13-windows-x64-setup.exe` | 23 MiB | `10bdac677e4f9fb6824eed403a375abdc74894a83dcf7cc0a87e7ffa5272ec0c` |
| `Ginkgo-0.1.0-beta.13-windows-x64.zip` | 29 MiB | `3e5f61ec5c86ba29fd9f7fb275fa6365c96210ec6178f6c09cddf74d0d125601` |

## 4. 未覆盖边界

- 未执行物理 Android 真机覆盖升级、实体扫码相机测试、物理 x64 Windows 安装运行、Apple 公证、商业 Windows 代码签名。
- 未执行真实校园网账号登录、真实学校只读核对或任何学校写操作（签到/图书馆/CGYY/作业提交）；`docs/update-gate.json` 的 `minBuild` 保持为 `5` 不变。
