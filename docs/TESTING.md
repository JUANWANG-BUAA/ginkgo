# Ginkgo 测试策略与质量工作流

更新：2026-12-17。本文是当前主开发工程（Android / Desktop 共用的 **Rust + Flutter** 架构）的权威测试策略与工作流规范，依据 **ISO/IEC/IEEE 29119**（测试过程、文档追溯与测试设计技术）、**ISTQB / Testing Trophy** 分层原则以及 **WCAG 2.1 / Flutter Accessibility Guidelines** 维护。

> **平台范围说明**：早期原生 SwiftUI macOS / iOS 应用已冻结归档（仅被动修安全/构建/共享 fixture 问题）。历史 Swift 单元测试基线保留于本文末节；下文全部活动测试流程均面向 `rust/` + `flutter/` + `fixtures/` + `scripts/`。

---

## 共享客户端稳定性回归

Android、macOS 和 Windows 共用 `flutter/lib` 及 `rust/`。当前 macOS 桌面入口使用 `flutter/macos/Runner.xcworkspace`，根目录旧 SwiftUI 工程的测试不能代替该入口的验收。

在 macOS 仓库根目录可运行以下合成回归。无需学校账号。宿主动态库用于验证真实 FRB 演示查询，删除和上传使用合成服务。

```sh
cargo rustc --manifest-path rust/Cargo.toml -p ginkgo_flutter_bridge --lib --crate-type cdylib --locked
export GINKGO_HOST_BRIDGE="$PWD/rust/target/debug/libginkgo_flutter_bridge.dylib"
cd flutter
flutter test --no-pub test/delete_journal_test.dart test/bhpan_write_safety_test.dart
flutter test --no-pub -r expanded --dart-define=GINKGO_STRESS=true --dart-define=GINKGO_PAGE_CYCLES=1500 test/transfer_pressure_test.dart
```

常规套件使用小文件和短循环。压力模式构造十份 32 MiB 文件、100 MiB 文件及超限样本，检查重复提交、字节完整性和并发数。在 macOS 与 Android 两种界面配置下分别切换指定次数，每 20 次触发一次后台、内存压力与恢复。测试保留宿主事件循环处理异步回调。RSS 为测试进程的常驻内存，受调试运行时、垃圾回收及宿主调度影响，不对应手机内存上限。真实安装升级、系统回收和网络切换需要另行验收。

## 1. 分层测试架构（Testing Trophy + ISO 29119-2）

Ginkgo 的缺陷高发区集中在跨层契约（学校协议解析、FFI 边界、异步代次竞争、深浅色与无障碍呈现），因此采用 **静态门禁托底 + 单元/契约/组件并重 + 隔离设备冒烟 + 人工真实验收分层** 的七层体系：

| 层级 | 范围与目标 | 核心入口 / 工具 | 运行时机 |
| --- | --- | --- | --- |
| **L0 静态与工程门禁** | 网络冻结、分层依赖方向、设计令牌、iOS 交互语言、测试防空壳质量、接口索引、架构快照、API 文档同步、协议新鲜度锁、Windows CMake、`cargo fmt` / `clippy -D warnings`、`flutter analyze` | `scripts/check-network-freeze.py`、`check-mirror-architecture.py`、`check-design-tokens.py`、`check-ui-language.py`、`check-test-quality.py`、`check-api-doc.py`、`check-contracts.py`（均配有 `*-test.py` 自测） | 每次本地检查与 PR CI（`contracts` job） |
| **L1 Rust 领域 / 核心 / 上游单元与不变量** | 纯领域边界值与等价类、属性不变量、应用层写安全与零重放、上游协议解析/状态机/并发/会话回归 | `cargo test -p ginkgo_domain`、`cargo test -p ginkgo_core --no-default-features`、`cargo test -p ginkgo_upstream --features network`、`scripts/check-session-regressions.py` | 每次本地检查与 PR CI |
| **L2 跨语言共享契约 Fixture** | `fixtures/**/*.json` 统一信封（`contract` / `version` / `source` / `input` / `expected`），覆盖正常、确认空、结构漂移、业务拒绝、认证失效 | `rust/crates/ginkgo_upstream/tests/contracts.rs`（递归消费全部 fixture，未知契约即失败） | 每次本地检查与 PR CI |
| **L3 Flutter 单元 / Widget / 无障碍与深浅色矩阵** | 页面状态机、异步合流与旧快照保留、账号/服务替换丢弃迟到响应、深色动态色解析与对比度检查、`labeledTapTargetGuideline` 无障碍校验、320dp × 1.6x 大字防溢出 | `flutter/test/`、`flutter/dart_test.yaml`、`flutter/test/test_harness.dart`、`theme_and_accessibility_matrix_test.dart` | 每次本地检查与 PR CI（`bindings` job） |
| **L4 真实宿主 FFI 桥接契约** | 编译宿主 `libginkgo_flutter_bridge.{dylib,so}` 并通过 `GINKGO_HOST_BRIDGE` 执行真实 FRB 调用（演示作业契约、北京时间壁钟规则），拒绝静默跳过 | `demo_bridge_contract_test.dart`、`school_wall_clock_bridge_test.dart` | 本地 macOS/Linux 与 PR CI（`bindings` job 已构建宿主动态库） |
| **L5 隔离模拟器冒烟与全页视觉巡检** | Android JNI / Keystore 往返、真实 FFI 渲染、深浅色与大字号视觉截图、后台提醒无账号闭环；结束后自动重建正常 `lib/main.dart` Debug APK | `scripts/check-android-smoke.sh`、`scripts/check-android-all-pages-visual.sh`、`scripts/check-android-module-visual.sh`、`scripts/check-android-background-reminders.sh` | 功能落地后 / 发版前人工或隔离模拟器执行 |
| **L6 跨平台 CI 与真实发布验收** | 远端 Windows 原生构建 + `windows_test.dart`、物理 Android 性能/TalkBack/签名覆盖升级、授权真实账号只读与本人显式确认写入 | `.github/workflows/mirror.yml`（`windows` job）、`scripts/check-contracts.py --release`、`docs/ANDROID-RELEASE-CONTRACT.md` | PR CI（Windows）与发版前人工验收 |

---

## 2. 测试设计标准与防空壳红线（ISO 29119-4 & ISTQB）

所有新增与翻新测试必须遵循以下可判定工程规则，由 `scripts/check-test-quality.py` 自动门禁强制执行：

1. **禁止“剧场测试”（Anti-Theater）**：
   - 严禁恒真/空壳断言（如 `expect(true, isTrue)`、`assert!(true)`）或只断言本地常量而不导入任何生产代码的测试文件。
   - 每个 `*_test.dart` 必须包含真实 `expect` / `expectLater` 断言（或显式委托给已验证的回归套件）。
   - 禁止无条件 `skip: true`；环境依赖测试（宿主动态库、实网、特定平台）必须使用条件表达式与明确原因说明。
2. **禁止废弃 API 与脆弱硬编码**：
   - Flutter 测试统一使用 `MediaQuery` `TextScaler` / `AppPreferences(textSize: ...)` 与 `tester.view`，禁止已废弃的 `textScaleFactorTestValue` 和 `binding.window`。
   - 禁止硬编码 `expect(workspaceDestinations, hasLength(N))` 等易随功能扩展腐烂的数量断言，改为唯一性、可达性与关键锚点 ID 断言。
3. **黑盒与状态机设计技术（ISO 29119-4）**：
   - **边界值分析（BVA）与等价类划分（EP）**：覆盖 0 / 1 / 上限 / 超上限、空串 / 超长 / 路径穿越、非法日期、非数值成绩等边界（样板见 `rust/crates/ginkgo_domain/tests/domain_invariants.rs`）。
   - **并发与异步状态转换**：使用 `Completer` 显式构造乱序返回、刷新失败保留旧快照、账号/服务切换丢弃迟到响应、写操作 `Uncertain` 禁止自动重放（样板见 `flutter/test/bug_fixes_test.dart`、`notices_page_test.dart`、`cloud_print_page_test.dart`）。
   - **视觉与无障碍自动化**：复用 `flutter/test/test_harness.dart` 中的 `expectDarkModeTextResolved`（捕获未 `.resolveFrom(context)` 导致的深色黑字）与 `expectMeetsFlutterAccessibilityGuidelines`。
4. **独立预言机原则**：
   - 期望输出必须来自独立协议事实（`docs/API.md`）、数学定义或人工核对样例，不得复制被测实现逻辑来“自证正确”。修复缺陷时须确认新回归在旧实现上以正确原因失败。
5. **网络冻结边界**：
   - `docs/network-freeze.json` 中的 64 个认证/传输基线文件（含冻结会话测试与脚本）未经用户明确授权禁止修改；新增业务模块测试必须在其外独立构建。

---

## 3. 测试分类标签（`flutter/dart_test.yaml`）

`flutter/dart_test.yaml` 定义了统一超时（`60s`）与标准标签，支持按测试类型快速筛选：

| 标签 | 含义 | 示例命令 |
| --- | --- | --- |
| `unit` | 纯逻辑、偏好、规则与边界单测 | `cd flutter && flutter test --no-pub -t unit` |
| `widget` | 页面交互、状态切换与布局组件测试 | `cd flutter && flutter test --no-pub -t widget` |
| `a11y` | WCAG 语义标注与深色动态色解析矩阵 | `cd flutter && flutter test --no-pub -t a11y` |
| `contract` | 跨层目录、网关、错误码与契约测试 | `cd flutter && flutter test --no-pub -t contract` |
| `integration` / `visual` / `live` | 设备集成、视觉截屏与显式启用的实网验收 | 见下节设备命令（宿主 FFI 桥接测试通过 `GINKGO_HOST_BRIDGE` 直接触发，为兼容历史回放不加 `@Tags`） |

---

## 4. 本地与 CI 标准执行工作流（ISO 29119-3 可追溯报告）

### 4.1 完整离线/宿主镜像门禁（提交前必跑）

```sh
# 标准完整门禁（全部静态检查、门禁自测、Rust fmt/clippy/test、宿主 FFI、Flutter analyze/test、FRB 零漂移）
bash scripts/check-mirror.sh

# 启用 Flutter 行覆盖率（自动排除 FRB 生成物）+ JUnit XML + Markdown 汇总报告
GINKGO_COVERAGE=1 GINKGO_TEST_REPORT_DIR=artifacts/local/test-reports bash scripts/check-mirror.sh
```

`scripts/summarize-test-report.py` 负责解析 `flutter test --file-reporter json:...` 与 `flutter/coverage/lcov.info`，自动排除 `lib/src/rust/` 生成代码，输出：
- 标准 **JUnit XML**（`junit.xml`）
- 按架构分层统计的 **Dart 行覆盖率**（`application`、`features`、`shared`、`workspace`、`widgets`、`infrastructure` 等）
- 通过/失败/跳过统计与最慢 10 项测试耗时表（`summary.md`，CI 中自动写入 GitHub Actions Job Summary 并作为 14 天构建产物上传）

### 4.2 Rust 分层独立测试

```sh
cargo test --manifest-path rust/Cargo.toml -p ginkgo_domain --locked
cargo test --manifest-path rust/Cargo.toml -p ginkgo_core --no-default-features --locked
cargo test --manifest-path rust/Cargo.toml -p ginkgo_upstream --features network --locked
```

### 4.3 隔离 Android 模拟器测试（仅接受 `emulator-*`）

```sh
# 1. 核心模块端到端冒烟（含 auth / today / schedule / grades / homework / library / cloud_print / tasks / settings）
#    结束时自动重建正常入口 lib/main.dart ARM64 Debug APK
bash scripts/check-android-smoke.sh emulator-5580
bash scripts/check-android-smoke.sh emulator-5580 --only auth,cloud_print,today

# 2. 全目录页面深浅色 + 窄屏大字视觉巡检
bash scripts/check-android-all-pages-visual.sh emulator-5580
GINKGO_VISUAL_ONLY=cloud-print,notices bash scripts/check-android-all-pages-visual.sh emulator-5580

# 3. 模块视觉与加密存储闭环
bash scripts/check-android-module-visual.sh emulator-5580

# 4. 无账号后台提醒隔离闭环
bash scripts/check-android-background-reminders.sh emulator-5580
```

> **重要提醒**：`flutter test integration_test/...` 会用测试入口覆盖 `flutter/build/app/outputs/flutter-apk/app-debug.apk`。上述脚本均在 `EXIT` 阶段自动恢复正常入口构建；手工单跑 `integration_test` 后必须手动重新执行：
> `cd flutter && flutter build apk --debug --target-platform android-arm64 --target lib/main.dart`

### 4.4 Windows 主机验证

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check-mirror-windows-paths.ps1
cd flutter
flutter test --no-pub test
flutter test --no-pub integration_test/windows_test.dart -d windows
flutter build windows --debug --no-pub --target lib/main.dart
```

### 4.5 GitHub Actions CI（`.github/workflows/mirror.yml`）

- **`contracts` job**：运行全部 L0/L1/L2 门禁、全部 Python 门禁自测（含 `check-test-quality-test.py`、`check-design-tokens-test.py`、`check-ui-language-test.py`、`check-mirror-windows-cmake-test.py`、`summarize-test-report-test.py`）、冻结会话回归、Rust 全 workspace 测试与更新门禁清单校验。
- **`bindings` job**：校验 FRB 绑定零漂移、Windows CMake 接线，**构建宿主 `libginkgo_flutter_bridge.so` 并注入 `GINKGO_HOST_BRIDGE`**，执行全量 Flutter 测试 + `--coverage` + `--file-reporter json`，输出 Job Summary 并上传 `junit.xml` / `lcov.info`。
- **`android` job**：构建正常入口单 `arm64-v8a` Debug APK 并验证 ABI 与锁文件零漂移。
- **`windows` job**：在 `windows-latest` 运行路径检查、Flutter 单测、`windows_test.dart`（含 Windows Credential Manager 往返）与产物包完整性检查。

---

## 5. 证据分层与发布门禁纪律

以下七类证据彼此独立、不可互代，必须分开记录环境、日期、结果与未覆盖范围：

1. **离线单测 / 契约 / 宿主 FFI / CI 通过** ≠ 模拟器通过
2. **隔离模拟器合成数据通过** ≠ 物理 Android 真机与 TalkBack / 性能达标
3. **正常入口 Debug APK 编译通过** ≠ 签名 Release 覆盖升级通过
4. **合成 / Demo 模式通过** ≠ 真实校园账号直连 / WebVPN 只读通过
5. **真实账号只读通过** ≠ 学校写操作（图书馆 / 签到 / CGYY / 作业文件 / 云打印上传与删除）本人实测通过
6. **macOS 宿主验证** ≠ Windows 主机原生验证

正式 Android 发布验收契约由 [ANDROID-RELEASE-CONTRACT.md](ANDROID-RELEASE-CONTRACT.md) 与 `python3 scripts/check-contracts.py --release` 强制绑定候选源码摘要，缺项即阻断，不提供跳过参数。具体回归追溯矩阵见 [COMPLETE-TESTING-MATRIX.md](COMPLETE-TESTING-MATRIX.md)。

---

## 6. 已冻结 Apple 原生测试基线（历史参考）

macOS / iOS 原生 SwiftUI 工程自 2026-10-24 起已冻结，仅在被动维护构建、共享 `fixtures/` 或安全问题时执行：

```sh
xcodebuild test -project BUAA-Assistant.xcodeproj -scheme BUAA-Assistant -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO -quiet
xcodebuild test -project BUAA-Assistant-iOS/Ginkgo-iOS.xcodeproj -scheme Ginkgo-iOS -destination 'platform=iOS Simulator,id=<可用设备UDID>' -quiet
```

历史 XCTest 验收记录（2026-10-18 / 2026-10-21）归档于 [ACCEPTANCE.md](ACCEPTANCE.md) 与 [2026-10-21 评审落实](_audit/2026-10-21-opus-review-followup.md)，不代表当前 Rust + Flutter 工作树的设备或实网验收状态。
