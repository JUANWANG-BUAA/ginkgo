# Ginkgo Rust + Flutter mirror

Android、macOS 和 Windows 共用这份 Flutter 界面与进程内 Rust 业务核心。当前 macOS 桌面版使用 `macos/Runner.xcworkspace`，正常入口为 `lib/main.dart`，Rust 框架装配见 `../scripts/build-macos-flutter-dmg.sh`。仓库根目录的旧 SwiftUI 应用已冻结。

当前主开发平台为 **Android**，以新功能与体验/UI 优化为主、稳定性托底。产品与验收设定见 [Android 开发设定](../docs/ANDROID-DEVELOPMENT.md)，未完成项统一见 [镜像待办](../docs/MIRROR-TODO.md)。沿用简洁信息层级，Android 系统返回、权限和无障碍行为优先，不要求逐像素复制 iOS。

当前手机入口为今天 / 课表 / 作业 / 图书馆 / 更多，宽屏切换桌面侧栏；各目的地保留独立导航。认证、主要只读模块、Android Keystore、macOS 沙盒私有文件保险库、Windows Credential Manager、离线首屏缓存、离线演示和本地待办已接入；签到、图书馆及研讨室实验写路径包含确认、单次提交与回查，真实写入未验收。当前公开版本为 **Android Beta.13**（`0.1.0-beta.13+23`，单 ARM64 ABI 签名 APK）与 **Desktop Beta.13**（`desktop-v0.1.0-beta.13`，macOS Universal DMG + Windows x64 未签名安装器/需完整解压的便携 ZIP）；用户已确认 Beta.9 登录成功，其他认证场景、物理设备与真实学校写入验收仍未闭环，发布验收状态保持 blocked。范围见 [实施现状](../docs/MIRROR-IMPLEMENTATION.md)、[Android Beta.13](../docs/releases/android-beta13.md)、[Desktop Beta.13](../docs/releases/desktop-beta13.md)、[模块对照](../docs/MIRROR-PARITY.md) 和 [待办](../docs/MIRROR-TODO.md)。

## 发布线

Android Beta.13（`0.1.0-beta.13+23`）与 Desktop Beta.13（`desktop-v0.1.0-beta.13`）已按维护者指令手动公开，真实账号与真实写入测试继续按人工时机推进。发布信息见 [Android Beta.13 Release](../docs/releases/android-beta13.md)、[Desktop Beta.13 Release](../docs/releases/desktop-beta13.md) 与 [Beta.13 发布审计](../docs/_audit/2026-12-13-beta13-publication.md)。网络认证继续以 Beta.9 为[冻结基线](../docs/NETWORK-FREEZE.md)（含 2026-12-11 获准加固修订）。[功能与接口协议](../docs/FEATURES-AND-PROTOCOLS.md) 为长期维护入口。测试/Debug APK 不是公开更新资产。升级前备份重要待办，不建议降级或卸载。最低门禁仍为 5。

对外宣传口径（仓库描述、topics、社区发帖、社交文案）统一维护在 [宣传文案](../docs/PROMOTION.md)，按 Android 主推书写。

完整门禁还使用 Node.js 运行无第三方依赖的下载页脚本回归（`node --test scripts/check-landing-test.cjs`），验证 APK 配套校验文件选择与离线静态回退；Node 只用于脚本测试，不是应用运行时。

完整门禁先显式执行主包 `flutter pub get` 与 Cargokit 独立包解析，再用 `--no-pub` 执行分析和测试，避免测试开始前重复联网解析；首次依赖解析仍保留，不将此流程称为离线门禁。

macOS/Linux 的完整门禁还会构建当前宿主 Rust bridge，并通过 `GINKGO_HOST_BRIDGE` 执行真实 FRB 的演示作业列表/详情契约测试，仅使用合成数据，不启动应用、不读真实账号、不访问学校。单独运行 Flutter 单测且未指定该变量时，该项显式跳过；不能将宿主 bridge 通过解释为 Android JNI/Keystore 或设备验收。

## 当前工程验证入口

后台提醒的无账号原生闭环使用新建的 `GinkgoBackground*` 隔离模拟器，在仓库根运行 `bash scripts/check-android-background-reminders.sh emulator-5580`。可加 `GINKGO_BACKGROUND_CHECK_PROFILE=1` 验证正式入口 AOT。脚本开启该隔离设备的飞行模式，只配置合成摘要/计划与损坏会话夹具，验证分组、换账号、双引擎、进程死亡、重启、覆盖升级和故障恢复页面；成功结束时清除合成应用数据并用 `--pub` 重建正常 main Debug APK。中间 probe/integration APK 不是应用或发布产物，禁止装到真实账号设备。实际结果见[本轮审计](../docs/_audit/2026-11-03-background-reminders-and-recovery.md)。

学习目录/保存、多栏目、文件作业确认与回查、验证码、学分地图、课程/待办提醒、
本人借阅和功能密集页视觉闭环的逐项证据与限制见
[2026-10-26 集成记录](../docs/_audit/2026-10-26-module-integration.md)。
可选加密学习快照仍缺人工安全审查，公开 Release 中关闭；真实借阅认证和校车余票尚未接通。

独立 QA 模拟器可复跑：
`bash scripts/check-android-module-visual.sh emulator-5580`（仓库根）。
包含加密存储设备往返、深浅色及窄屏大字截图，另测 3.2× 状态徽标与滚动末尾；结束后重建正常 main Debug APK，
不访问真实账号或学校写接口。

## 工具链

先检查本地工具和缓存，再安装缺项。当前固定基线：

| 工具 | 版本 |
| --- | --- |
| Flutter / Dart | 3.47.0 / 3.13.0 |
| Rust | 1.99.0 |
| Flutter Rust Bridge（Rust、Dart、生成器一致） | 2.12.0 |
| cargo-expand（生成绑定需要） | 1.0.127 |
| Android SDK / Build Tools | 36 / 36.0.0 |
| Android NDK | 28.2.13676358（Alpha.6） |
| Gradle / AGP / Kotlin | 9.4.1 / 9.1.0 / 2.3.20 |

`../rust/rust-toolchain.toml` 和本目录 `.fvmrc` 固定版本；Cargo 和 Dart 锁文件入库。升级时同时更新 CI、工具链文件、Cargokit 的版本选择、依赖锁及本文，并重新执行两端验收。

Android Studio 打开本目录；Windows 需要 Visual Studio C++ 桌面工具链。Windows PowerShell 5.1 路径回归用 `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check-mirror-windows-paths.ps1`（仓库根目录）。Parallels 共享目录只用于复制源码，构建放在来宾本地 NTFS，具体环境与本轮结果见 [Windows 验证](../docs/archive/mirror/WINDOWS-2026-10-21.md)。Flutter 的 Android `local.properties` 由本机生成，不入库。

Apple Silicon 上若 `-accel-check` 通过，但启动仍报告 `hvf is not enabled`、`mprotect` 后卡死或退出，先检查 `~/.android/avd/<名称>.ini` 和其 `config.ini` 的 `target` 是否与实际系统镜像一致。旧工具可能生成 `target=android-0`，使模拟器跳过硬件加速。备份后只校正错误元数据，再确认启动日志包含 `-enable-hvf`、ADB 在线及 `sys.boot_completed=1`；不要先清空用户数据。此次本机复现和恢复见 [诊断记录](../docs/_audit/2026-11-03-non-auth-lifecycle-repair.md#模拟器重复退出的根因与恢复)。

## 运行

```sh
# 在仓库根目录检查和重新生成绑定
scripts/check-mirror.sh
scripts/generate-mirror-bridge.sh

cd flutter
flutter pub get
flutter devices
flutter run -d emulator-5554
# 平台保险库 JNI/Keystore 往返 + 登录页启动（不提交真实账号）
flutter test integration_test/auth_test.dart -d emulator-5554
flutter test integration_test/today_test.dart -d emulator-5554
flutter test integration_test/mirror_test.dart -d emulator-5554

# Windows 主机
flutter run -d windows
flutter test integration_test/windows_test.dart -d windows
```

Rust Android 目标随选定设备确定；当前 ARM64 模拟器使用 `aarch64-linux-android`。安装缺失目标前可用 `rustup target list --installed` 检查。

## 边界

- `lib/src/rust/` 与 Rust `frb_generated.rs` 是生成物；改 `rust/crates/ginkgo_flutter_bridge/src/api/` 后运行生成脚本。生成结果的 `stem` 必须是 `ginkgo_flutter_bridge`，脚本会拒绝 `UNKNOWN`。
- Dart 只保存页面选择、导航和呈现状态；图书馆共享快照、请求合并和写后回查集中在 `LibraryController`，状态色集中在 `AppleDesign.status*`。学校日期、教室节次解析、过滤/排序、缓存 TTL、课表周次与认证会话都在 Rust。真实服务只在第一次异步命令时创建网络运行时；不要在 `init_app` 预热，否则 Android 会卡启动。
- `application/mirror_service.dart` 定义按功能拆分的 gateway，`mirror_service.dart` 保留兼容导出与默认组装；`infrastructure/` 实现真实/演示适配。页面只导入 `application/contracts.dart` 的值类型，不调用生成函数。`mirror_service.dart` 是页面测试注入点：`NativeMirrorService` 走真实 bridge，`DemoMirrorService` 走 `load_demo_*`。`auth_test.dart` 只写入并删除 `__ginkgo_vault_test__` 前缀的合成密钥，不需要真实账号。
- 设备上的 `mirror_test.dart` 仍有一个校区/日期/缓存长流程未收敛；`today/schedule/grades/homework` 与 `auth_test.dart` 可分别独立验收，不要用一个长文件的失败/通过替代模块结论。
- `flutter test integration_test/...` 会把**测试入口**打包进 `build/app/outputs/flutter-apk/app-debug.apk`；直接安装并启动这个 APK 会停在 Flutter 启动页等待测试驱动。要看真实登录页/演示页，必须重新运行 `flutter build apk` 再安装。
- 演示仓库仅保留进程内合成查询元数据，不读取 Swift 缓存，不保存账号。学院路/沙河分别使用共享样例中的两组房间，杭州为空；日期参与缓存隔离，不代表当天真实学校安排。
- Windows 本轮结果来自 Parallels Windows 11 ARM 中运行的 x64 工具链，具体通过项与剩余验收见主机记录；宿主 macOS 的构建结果不替代 Windows。

## Vendored Cargokit

独立 build_tool Dart 包需先解析依赖，冷目录的全量分析前执行 `(cd rust_builder/cargokit/build_tool && dart pub get)`；`scripts/check-mirror.sh` 与 CI 已包含此步。产品构建会由 Cargokit 自行准备工具，不能用本机已有缓存推断冷环境分析通过。

来自 FRB 2.12.0 官方 `integrate` 模板，保留 MIT 许可。为本工程做了有限适配：

1. Gradle 9 使用注入的 `ExecOperations`。
2. 只构建 Flutter 选中的架构，不额外下载 x86 目标。
3. 固定 Rust 1.99.0，同时复用版本相同的已安装 stable；跳过无关的损坏工具链。
4. 识别含正确 `source.properties` 和 Clang 的官方 NDK ZIP 安装。
5. 构建工具优先从本地 Pub 缓存解析，缺项时才联网。

更新 FRB/Cargokit 时逐项核对上述差异，不直接覆盖本地适配。

目录职责与自动边界检查见 [Rust / Flutter 工程边界](../docs/MIRROR-ARCHITECTURE.md)。

学校协议与会话实现已独立到 `ginkgo_upstream`；core 只消费 domain 中的业务端口，`ginkgo_runtime` 负责真实客户端与保险库的组装。学校响应 fixture 的解析不再进入 FFI API。独立验证和更新位置见上述工程边界文档。

作业详情的官网入口由上游通过可空 `sourceUrl` 返回，页面只校验通用 HTTPS URI。本轮同时移除了未使用的 FFI 命令，Rust 动态库与 Dart 生成绑定需配套构建，不能混用旧版本。

工作台与研究生页作为渐进加载样板：分区完成即显示、刷新保留旧结果、局部失败单独重试，配合轻量银杏呼吸与首次淡入。动画遵循减少动态效果及标签页 `TickerMode`；桌面通过 `Ctrl+R` / `⌘R` 刷新。工作台课程与作业使用既有独立业务命令；Alpha.6 登录工作区另有前台两分钟提醒刷新，首屏作业结果直接供提醒复用，不重复发起启动查询；状态容器见 `application/refresh_section.dart`，通用呈现组件见 `loading_widgets.dart`。

座位与空教室采用公共 `CollectionWindow` / `CollectionToolbar`，固定查询区、每页 50 条、直接跳页及局部状态；结果列表按需构建，同一查询刷新保持当前页。课表固定节次轴并提供周次/星期直达入口；长页滚动入口见 `long_page_scroll.dart`。后续大数据功能的接入规则及热更新限制见 [交互与更新边界](../docs/MIRROR-INTERACTION.md)。

工作区导航由 `workspace_catalog.dart` 统一登记：新增功能在表里登记 id、标题、图标、分组与页面构建器，移动端标签、桌面侧栏与今日快捷入口自动派生；`main.dart` 只保留启动与登录状态机，`workspace_shell.dart` 负责两种布局。登记是编译期静态表，不支持运行时插件加载。


## 下一次 Android 发布前置条件

当前处于认证与使用回归修复期。执行 [Android 强制验收契约](../docs/ANDROID-RELEASE-CONTRACT.md)：`python3 scripts/check-contracts.py` 校验协议文档漂移，`--release` 校验当前候选的完整分层证据，缺项拒绝发包。Debug/集成测试和旧版报告不替代本次真实账号、验证码、设备冷恢复和操作闭环验收；待办只维护在 MIRROR-TODO。
