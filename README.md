# Ginkgo · 北航校园工作台

> 课表、作业、签到码、图书馆选座、研讨室与校园账户查询，收进 **Android、macOS 与 Windows** 三端统一工作台。
> Flutter + Rust 本地直连学校系统或北航官方 WebVPN，不经过自建中转服务器；余额与发放记录在进页时优先使用有效缓存，未命中则自动读取，默认显示金额，可一键遮挡，记录不落盘。

[![下载 Android 版](https://img.shields.io/badge/Android-Beta%200.1.0--beta.13-2f7d4a?style=flat-square)](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/android-v0.1.0-beta.13)
[![下载桌面版](https://img.shields.io/badge/macOS%20%2F%20Windows-Beta%200.1.0--beta.13-3d603d?style=flat-square)](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/desktop-v0.1.0-beta.13)
[![项目主页](https://img.shields.io/badge/项目主页-juanwang--buaa.github.io%2Fginkgo-2f7d4a?style=flat-square)](https://juanwang-buaa.github.io/ginkgo/)
[![架构设计](https://img.shields.io/badge/架构-Flutter%20%2B%20Rust%20窄接口-3d603d?style=flat-square)](docs/ARCHITECTURE-TOPOLOGY.md)
[![许可](https://img.shields.io/badge/许可-MIT-2f7d4a?style=flat-square)](LICENSE)

---

## 当前版本与平台范围

- **三端统一工作台（Android + macOS + Windows）**：共用同一套 Flutter UI + Rust（Edition 2024）协议核心。移动端保留单手流畅体验，桌面端提供左侧栏导航、`⌘K / Ctrl+K` 全局命令面板、今日 7:5 Bento 看板、课表右侧详情与空教室抽屉、作业/通知 Master-Detail 分栏以及成绩可排序多列表格；Beta.13 新增**图书馆扫码查书与座位扫码**，全面加固 Rust 并发无感续期与会话栈，并完成课表离线缓存去重、自建课程按学期绑定与损坏保护、跨日按模块刷新、跨页共享作业缓存源以及离线主标签重连横幅等体验优化。
- **桌面端公开版本**：**Desktop 0.1.0-beta.13**（`desktop-v0.1.0-beta.13`）· [macOS Universal DMG](https://github.com/JUANWANG-BUAA/ginkgo/releases/download/desktop-v0.1.0-beta.13/Ginkgo-0.1.0-beta.13-macos-universal.dmg) · [Windows x64 安装器](https://github.com/JUANWANG-BUAA/ginkgo/releases/download/desktop-v0.1.0-beta.13/Ginkgo-0.1.0-beta.13-windows-x64-setup.exe) · [便携 ZIP](https://github.com/JUANWANG-BUAA/ginkgo/releases/download/desktop-v0.1.0-beta.13/Ginkgo-0.1.0-beta.13-windows-x64.zip) · [桌面发布说明](docs/releases/desktop-beta13.md)
- **Android 公开版本**：**Android 0.1.0-beta.13**（`0.1.0-beta.13+23`）· [下载 ARM64 APK](https://github.com/JUANWANG-BUAA/ginkgo/releases/download/android-v0.1.0-beta.13/Ginkgo-0.1.0-beta.13-android-arm64.apk) · [Android 发布说明](docs/releases/android-beta13.md)
- **验收与冻结说明**：真机账号与写入验收进度见 [MIRROR-TODO](docs/MIRROR-TODO.md)；共享网络与认证链保持 [Beta.9 冻结基线](docs/NETWORK-FREEZE.md)。
- **历史原生工程**：早期独立开发的 SwiftUI macOS / iOS 源码已冻结归档（分别位于 `BUAA-Assistant/` 与 `BUAA-Assistant-iOS/`），不再排期新功能。
- **问题反馈**：[提交试用反馈](https://github.com/JUANWANG-BUAA/ginkgo/issues/new?template=android-beta.md)（请勿附密码、Cookie、真实学号或未打码截图）。

---

## 界面预览

### 桌面端工作台（macOS / Windows · 1920 × 1200 离线演示数据）

| 今日工作台（浅色 · 7:5 Bento） | 今日工作台（深色 · 自动适配） |
| :---: | :---: |
| ![桌面今日浅色](docs/images/desktop-today.png) | ![桌面今日深色](docs/images/desktop-today-dark.png) |

| 周课表双栏与右侧详情 / 空教室 | 作业与通知 Master-Detail 分栏 |
| :---: | :---: |
| ![桌面课表](docs/images/desktop-schedule.png) | ![桌面作业](docs/images/desktop-homework.png) |

| 学业成绩与培养方案（可排序检索多列表格） |
| :---: |
| ![桌面成绩表格](docs/images/desktop-grades.png) |

### Android 移动端概览（1080 × 2400 离线演示数据）

浅色与深色主题概览（隔离 Android 模拟器离线演示合成数据）：

![浅色界面概览](docs/images/beta10-ui-light.jpg)
![深色界面概览](docs/images/beta10-ui-dark.jpg)

> 以下截图（1080 × 2400）与录屏均由 `flutter/integration_test/promo_capture_test.dart` 在隔离模拟器离线演示模式下生成，全部使用合成样例，不含任何真实账号或个人课程。

| 工作台 | 课表 | 学校作业 |
| :---: | :---: | :---: |
| ![工作台](docs/images/android-today.png) | ![课表](docs/images/android-schedule.png) | ![作业](docs/images/android-homework.png) |

| 课程签到 | 空间预约 | 研讨室 |
| :---: | :---: | :---: |
| ![课程签到](docs/images/android-checkin.png) | ![预约](docs/images/android-reservations.png) | ![研讨室](docs/images/android-cgyy.png) |

| 冷启动品牌动画 | 20 秒离线交互演示 |
| :---: | :---: |
| <video src="docs/media/ginkgo-cold-start.mp4" poster="docs/images/android-today.png" width="260" controls muted loop playsinline></video> | <video src="docs/media/ginkgo-android-demo.mp4" poster="docs/images/android-today.png" width="260" controls muted loop playsinline></video> |

---

## 功能与读写边界

完整契约、缓存策略与未验收范围见 [功能与接口协议总览](docs/FEATURES-AND-PROTOCOLS.md)。

### 1. 工作台与日常
| 功能模块 | 入口 | 能力与边界 |
| --- | --- | --- |
| **登录与会话** | 启动页 / 设置 | 统一身份认证与验证码；支持自动 / 直连 / 官方 WebVPN 路线；并发无感续期合流；勾选记住密码后写入系统安全存储（Android Keystore / macOS Keychain / Windows Credential Manager）；离线直达主标签时提供连接状态条与重连/重登入口 |
| **今天（工作台）** | 底部「今天」 | 汇总当日课程、近期截止作业、近期考试、校园通知与个人待办；跨午夜按模块独立刷新且不自动轮询签到 |
| **课程签到** | 工作台 / 更多 → 课程签到 | 查询当天与历史签到状态；课前窗口生成实时签到二维码，支持保存至相册并只读回查 |
| **个人待办** | 工作台 / 更多 → 待办 | 本机按账号隔离存储，不等同于学校作业提交；清除查询缓存不会删除个人待办 |

### 2. 学业与教务
| 功能模块 | 入口 | 能力与边界 |
| --- | --- | --- |
| **课表与考试** | 底部「课表」 | 周视图与每日清单切换、学期/周次选择、全周搜索、本科考试安排展示、按学期绑定的本机自建课程（损坏保护与草稿保留）及局部 `.ics` / WakeUp 导出；默认周与指定周共享去重离线缓存 |
| **学校作业** | 底部「作业」 | SPOC 作业列表、详情与附件下载；与工作台共享作业刷新队列减少重复请求；个人文件提交须本人确认、单次提交，结果不明时只允许回查 |
| **SPOC 学习** | 更多 → SPOC 学习 | 课程、公告详情、资料下载与测验列表只读；不触发网页已读状态或测验作答 |
| **成绩与绩点** | 更多 → 成绩 | 按学期查看原始成绩与本地汇总参考（不替代教务正式认定） |
| **研究生教务** | 更多 → 研究生教务 | 学籍信息、培养方案执行报告与分层学分地图（未知不补零、重叠课组不重复累加） |
| **课程评教状态** | 更多 → 课程评教 | 只读检查本学期评教任务、总课程数与已评/未评明细，提供官网入口完成评教，不接提交接口 |
| **博雅课程** | 更多 → 博雅 | 课程目录、已选记录与类别完成统计只读查询 |

### 3. 空间预约与图书
| 功能模块 | 入口 | 能力与边界 |
| --- | --- | --- |
| **图书馆座位与扫码** | 底部「图书馆」 | 实时在馆人数（匿名会话）、楼馆 → 分区 → 时段 → 座位查询、扫码直达座位与 ISBN 扫码查书；预约、签到、暂离、退座均须二次确认 |
| **公开书目与馆藏** | 图书馆 → 查书目与馆藏 | 匿名检索 OPAC 目录与馆藏状态（支持扫码识别图书条码），不携带个人登录 Cookie |
| **本人借阅** | 更多 → 本人借阅 | 进页时未命中有效缓存则自动读取个人当前借阅，使用 5 分钟会话内存缓存，退出/换号/清缓存即清空，不落盘、不接续借 |
| **教学楼研讨室** | 更多 → 研讨室 | 场地空档、我的订单、门锁密码查询，以及手动滑块预约/取消与本地待核实保护锁 |
| **空教室查询** | 更多 → 空教室 | 按校区、日期、节次与楼栋筛选空闲教室 |

### 4. 校园账户与公开信息
| 功能模块 | 入口 | 能力与边界 |
| --- | --- | --- |
| **校园卡余额** | 更多 → 校园卡 | 进页时未命中有效缓存则自动读取，默认显示金额，可遮挡并记住偏好。会话内存缓存 5 分钟，不接入资金写操作 |
| **网费与流量** | 更多 → 网费与流量 | 进页时未命中有效缓存则自动读取网费余额、校园网流量明细（含套餐剩余流量汇总）与待还书/未读邮件/云盘指标，不接充值 |
| **财务收入查询** | 更多 → 财务收入 | 进页时未命中有效缓存则自动读取助研津贴、助学金与劳务费发放记录；默认显示金额，可切换遮挡。Rust 层剔除证件号与银行卡号，记录不落盘 |
| **就业 / 学术 / 校车 / 通知** | 更多 → 校园分组 | 就业宣讲月历、学术文化讲座列表、校车时刻表与北航新闻网通知（匿名只读） |

---

## 架构与分层边界

```text
Flutter Feature Page（消费单模块 Gateway 与纯值模型）
  ↓  ServiceCapabilities 按需注入
Flutter Infrastructure Mixins（Native* / Demo* 实现）
  ↓  Flutter Rust Bridge（类型化 DTO，学校原始 JSON 与 Token 不跨 FFI）
Rust ginkgo_core（Workspace<U> 账号绑定编排、本机待办与写保护状态机）
  ↓  ginkgo_domain 按域端口 Trait（不含 HTTP 与学校协议字段）
Rust ginkgo_upstream（CAS/WebVPN 路由、Cookie 隔离、协议解析与快照 TTL）
```

- **按功能拆分的窄接口**：每个模块有独立的 Domain Port、Upstream Adapter/Codec/Service、Bridge DTO 与 Dart `*Gateway`，单模块上游异常不会牵连全局登录态或其它页面。
- **最小数据留存**：无自建服务器；公开信息走无 Cookie 匿名会话；校园卡、网费、财务收入与本人借阅使用 5 分钟会话内存缓存。课表与作业等离线数据保存在应用目录，详见[隐私说明](docs/PRIVACY.md)。
- **写操作单次提交保护**：预约、取消与作业提交遵循「本人确认 → 单次发送 → 只读回查」，请求结果不明时不自动重发。
- **静态检查门禁**：仓库脚本检查网络冻结范围、跨层依赖、设计 Token 预算、UI 规范、调用图快照与接口文档同步。

---

## 快速开始（开发者）

```sh
# 1. 运行全量质量与架构门禁（含静态门禁、Rust Clippy/测试、Flutter 分析/测试与 FRB 零漂移检查）
bash scripts/check-mirror.sh

# 2. 本地运行调试（需 Flutter 3.47.0、Rust 1.99.0、Android SDK 36 / NDK 28.2、JDK 17）
cd flutter
flutter pub get
flutter devices
flutter run -d emulator-5554

# 3. 运行桌面端（macOS / Windows）或一键打包三端发布产物
flutter run -d macos --target lib/main.dart
bash scripts/generate-desktop-icons.sh          # 生成 macOS .icns 与 Windows .ico 品牌图标
bash scripts/build-macos-flutter-dmg.sh         # 构建通用架构（arm64 + x86_64）macOS DMG 并做隔离冷启动冒烟
bash scripts/build-android-release-apk.sh       # 外部签名构建 Android ARM64 Release APK 并做 ABI/对齐/签名核验
# Windows 上执行：powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build-windows-release.ps1 -VerifyInstaller

# 4. 构建正常入口 Android ARM64 安装包
flutter build apk --debug --target-platform android-arm64 --target lib/main.dart
```

工具链配置、签名流程、FRB 代码生成与视觉回归脚本详见 [flutter/README.md](flutter/README.md) 与 [Android 开发指南](docs/ANDROID-DEVELOPMENT.md)。

---

## 平台状态矩阵

| 平台 | 当前状态 | 说明 |
| --- | --- | --- |
| **Android** | **Beta 公开试用 · 持续开发** | 当前公开版本 `0.1.0-beta.13`（build 23，单 ARM64 ABI 签名 APK）；新模块与真实设备验收持续推进中 |
| **macOS（Flutter + Rust）** | **Beta 公开试用 · 三端同步发版** | 当前公开版本 `desktop-v0.1.0-beta.13`（Apple Silicon + Intel Universal DMG）；含桌面多栏工作台、命令面板与本轮稳定性优化 |
| **Windows（Flutter + Rust）** | **Beta 公开试用 · 三端同步发版** | 当前公开版本 `desktop-v0.1.0-beta.13`（x64 Inno Setup EXE + 便携 ZIP）；与 macOS / Android 共享统一代码库 |
| SwiftUI macOS / iOS | 已冻结归档 | 早期原生 SwiftUI 源码保留于 `BUAA-Assistant/` 与 `BUAA-Assistant-iOS/`（停在 `v0.1.0-alpha.7`），详见 [docs/IOS.md](docs/IOS.md) 与 [平台对照](docs/MIRROR-PARITY.md) |

平台演进策略见 [多平台路线](docs/MULTI-PLATFORM-STRATEGY.md)；待办事项唯一入口为 [docs/MIRROR-TODO.md](docs/MIRROR-TODO.md)。

---

## 文档导航

| 核心文档 | 说明 |
| --- | --- |
| [docs/ARCHITECTURE-TOPOLOGY.md](docs/ARCHITECTURE-TOPOLOGY.md) | **架构拓扑与数据流图**：分层拓扑、读写时序、写状态机与会话缓存边界 |
| [docs/INTERFACE-INDEX.md](docs/INTERFACE-INDEX.md) | **全链路接口索引**：接口模式、能力总表、模块 IO 契约与 [生成签名索引](docs/interfaces/README.md) |
| [docs/FEATURES-AND-PROTOCOLS.md](docs/FEATURES-AND-PROTOCOLS.md) | **功能与本地契约**：Android 功能覆盖、读写边界与本机持久化说明 |
| [docs/API.md](docs/API.md) | **学校上游协议事实源**：端点、参数、证据等级与修订记录 |
| [docs/PRIVACY.md](docs/PRIVACY.md) | **隐私与数据边界**：本机存储位置、敏感字段白名单、清理规则与反馈脱敏要求 |
| [docs/ANDROID-DEVELOPMENT.md](docs/ANDROID-DEVELOPMENT.md) | **Android 构建与验收**：工具链、模拟器视觉闭环与发包门禁 |
| [docs/INDEX.md](docs/INDEX.md) | **完整文档目录**：测试策略、协作规范、发布记录与审计归档 |

---

## 持续集成与发布流水线

- [`.github/workflows/mirror.yml`](.github/workflows/mirror.yml)：带 `concurrency` 取消旧运行与 Rust/Gradle/FRB 工具缓存的架构、UI 规范与网络冻结门禁、FRB 绑定零漂移、Rust 全工作区测试、Flutter 分析测试、Android 单 ABI 校验与 Windows 集成构建。
- [`.github/workflows/android-release.yml`](.github/workflows/android-release.yml)：`android-v*` 标签触发的外部签名 ARM64 Release 构建，复用 `scripts/build-android-release-apk.sh` 完成非调试、单 ABI、`zipalign`、签名与 `.sha256` 校验。
- [`.github/workflows/desktop-release.yml`](.github/workflows/desktop-release.yml)：`desktop-v*` 标签触发的双端并行发布流水线，分别在 macOS / Windows runner 上构建 Universal DMG 与 x64 安装器/便携 ZIP，并汇聚统一 `checksums.txt` 自动创建 GitHub Prerelease。
- [`.github/workflows/ci.yml`](.github/workflows/ci.yml) / [`.github/workflows/ios.yml`](.github/workflows/ios.yml)：按 Apple 路径精确过滤触发的冻结基线被动编译守护。

---

## 许可证与致谢

本项目基于 [MIT License](LICENSE) 开源发布（完整版权与许可声明见 [LICENSE](LICENSE)）。

感谢以下开源项目及其作者与贡献者：

- [BUAASubnet/UBAA](https://github.com/BUAASubnet/UBAA)
- [fontlos/buaa-api](https://github.com/fontlos/buaa-api)
- [CoolwindHF/Auto-BUAA-icw](https://github.com/CoolwindHF/Auto-BUAA-icw)
