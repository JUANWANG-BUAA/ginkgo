# 发布说明

## 桌面版 0.1.0-beta.18（2026-12-28，build 28）

macOS 和 Windows 支持在设置中下载并安装更新，下载中断后可继续。工作台突出当前课程和截止时间，侧栏新增前进与后退。快速跳转支持多词搜索，作业和通知双栏可拖动调宽。

桌面 Beta.17 及更早版本需手动安装一次。Android 仍为 Beta.17（build 27）。本次仅发布桌面预览版。

[桌面安装提示](releases/desktop-beta18.md) · [下载](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/desktop-v0.1.0-beta.18) · [验证与 SHA-256](_audit/2026-12-28-desktop-beta18-publication.md)

## 0.1.0-beta.17（2026-12-26，build 27）

修复了在作业详情页缩窄窗口、再放宽时可能出现的界面异常。建议 Android Beta.16 用户升级。桌面工作台把常用入口移到宽窗口顶部，侧栏能记住滚动位置，快速跳转支持连续键盘选择。离线课表、今日课程和作业减少重复读取，读盘失败时保留原缓存。

[Android 变更与升级提示](releases/android-beta17.md) · [macOS 和 Windows 变更与安装提示](releases/desktop-beta17.md) · [下载](../README.md#下载与安装) · [验证与 SHA-256](_audit/2026-12-26-beta17-publication.md)

本次为预发布，正式验收状态仍为 [blocked](android-release-readiness.json)。Android 真机覆盖升级和完整账号读写尚未验收。

## 历史版本索引

各版升级说明与已知限制见下表。更早的原生 Apple 版本沿用独立版本号。

| 版本 | Android | 桌面端 |
| --- | --- | --- |
| Beta.16 | [Android](releases/android-beta16.md) · [附件](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/android-v0.1.0-beta.16) | 跨布局回归未通过，未发布 |
| [Beta.15](_audit/2026-12-23-beta15-publication.md) | [Android](releases/android-beta15.md) | [macOS 与 Windows](releases/desktop-beta15.md) |
| [Beta.14](_audit/2026-12-22-beta14-publication.md) | [Android](releases/android-beta14.md) | [macOS 与 Windows](releases/desktop-beta14.md) |
| Beta.13 | [Android](releases/android-beta13.md) | [macOS 与 Windows](releases/desktop-beta13.md) |
| Beta.12 | [Android](releases/android-beta12.md) | [macOS 与 Windows](releases/desktop-beta12.md) |
| Beta.11 | [Android](releases/android-beta11.md) | — |
| Beta.10 | [Android](releases/android-beta10.md) | — |
| Beta.9 | [Android](releases/android-beta9.md) | — |
| Beta.8 | [Android](releases/android-beta8.md) | — |
| Beta.7 | [Android](releases/android-beta7.md) | — |
| Beta.6 | [Android](releases/android-beta6.md) | — |
| Beta.5 | [Android](releases/android-beta5.md) | — |
| Beta.4 | [Android](releases/android-beta4.md) | — |
| Beta.3 | [Android](releases/android-beta3.md) | — |
| Beta.2 | [Android](releases/android-beta2.md) | — |
| Beta.1 | [Android](releases/android-beta1.md) | — |
| Alpha.9 | [Android](releases/android-alpha9.md) | — |
| Alpha.8 | [Android](releases/android-alpha8.md) | — |
| Alpha.7 | [Android](releases/android-alpha7.md) | — |
| Alpha.6 | [Android](releases/android-alpha6.md) | [Windows](releases/windows-alpha6.md) |
| Alpha.4 | — | [Windows](releases/windows-alpha4.md) |

## Ginkgo（Apple macOS / iOS）0.1.0-alpha.8（2026-10-20，草稿包）

> 版本号空间提醒：本节是同号但**不同平台**的 Apple 草稿包，与 Android `0.1.0-alpha.8` 不是同一产物，不可互换或互相引用为验收依据。

### 本轮重构与体验改进

- **业务边界继续收敛**：课表、考试、成绩、作业、空教室和 BYKC 的默认组装经 Repository 注入；筛选、排序、学期策略和课表快照操作进一步从 ViewModel/网络客户端中拆出，便于独立测试和后续跨语言复用。缓存键与既有 JSON 快照格式保持兼容。
- **教务界面层次优化**：新增统一的学术页面标题、分区标题和指标摘要组件；成绩、作业、博雅与课表页面按“上下文—摘要—筛选/统计口径—结果”的阅读顺序组织，使用 macOS 语义色与轻分组增强层级。
- **iOS 边界维护**：由 XcodeGen 规范更新 iOS 工程文件；原生博雅/空教室页面与设置页同步适配 Repository、筛选结果和缓存清理边界。
- **镜像工程准备**：新增 classroom、BYKC、北京时间和课表快照跨语言 fixtures；更新 Rust + Flutter 实施计划，冻结 Android + Windows 范围，并定义 workspace、首个垂直切片、只读 MVP 顺序与阶段完成标准。此版本不包含 Rust/Flutter 可执行工程，也未改变上游协议。
- **验证**：2026-10-20 macOS 全量 XCTest 与 iOS 27.0 / iPhone 17 Pro 模拟器 XCTest 均通过；`git diff --check` 通过。发布工作流的 Release 构建及草稿资产校验将在 tag CI 中完成。

### 发布边界

本版本作为 Swift/SwiftUI 阶段的 Alpha 基线草稿包。发布工作流会先生成 GitHub Draft Release 及 ZIP、DMG、校验和，需人工检查后才可公开；当前仍未配置 Developer ID 公证。真实上游写操作未纳入本轮验证。

## Ginkgo 0.1.0-alpha.7（2026-10-19）

### 本轮重构与修复

- **共享基础设施抽取**：新增 `LocalStore`/`SnapshotCache`、`SchoolTime`、`JSONValue`、`HTMLText`、`FormURLEncoding`、`AESCipher`、`AutoRefreshGate`、`StatusPresentation`、`GraduateCredit`，替换 11 个手写缓存、27 处时区/日期处理与多处重复的取值、实体解码、AES 和刷新节流实现。缓存目录、文件名与 JSON 结构保持不变，升级后旧查询快照可继续读取。
- **双端统一编排**：macOS 与 iOS 共用 `WorkspaceHost`、`WorkspaceCoordinator` 与 `WorkspaceLifecycleModifier`，集中处理签到轮询、课程提醒、WebVPN 会话、前后台/网络恢复刷新与账号切换。iOS 博雅、研究生教务页面不再各自持有 ViewModel。
- **iOS 复用边界收紧**：iOS target 不再编译 macOS 功能页面、`PageComponents` 与 `MacViewModifiers`，随之删除不可达的紧凑布局分支；iOS 设置页清理查询缓存时补上博雅与研究生教务。
- **删除未挂载代码**：图书馆研讨间页面、ViewModel、解析器和只读 API（以及 9 项测试）整体删除；图书馆产品范围保持“座位预约”，历史研讨间记录仍可在“我的预约”中查看和取消，教学楼研讨室（CGYY）不受影响。
- **缺陷修复**：缓存写入/刷新失败被 `try?` 静默吞掉、图书馆重新登录重试丢失 `extractData`、HTML 实体二次解码（`&amp;lt;`）、图书馆日期未固定 locale、两处既有过期测试；钥匙串与 TLS 未改动，写操作仍然不自动重试。
- **验证**：macOS 212 项、iOS 27.0 模拟器 212 项单元测试通过，0 失败；两端构建通过；`git diff --check` 通过。本轮以真实账号只读页面更新了 README 与项目主页截图（姓名、学号、课程、作业与培养方案信息均已打码），**尚未完成正式签名包的全链路回归**；真实上游写操作未验收。

### 研究生教务与 CGYY 修正

- 学分地图区分“全校累计已修（`yxxf`）”与“方案已认定（`yhpyfaxf`）”，并把当前学期在修学分作为蓝色独立指标和进度段；在修/待考核不从官方缺口扣除。学期或课程学分未确认时显示待核对，不显示假 0。
- 在类别/课组/课程层显示在修状态；无法精确归入执行报告层级的课表课程单独列出。成绩未通过标红，待考核、课程池候选状态各自区分。
- 课程类别默认折叠；课程池每类 20 门分页，成绩每页 25 条，层级要求每页 12 项，培养方案原文每页 5 章。学籍页移除未实现的服务应用目录。
- 教务卡片改用 macOS 系统语义背景、分组层次和绿/蓝/橙/红状态色。参考 [Apple Human Interface Guidelines：Color](https://developer.apple.com/design/human-interface-guidelines/color)。
- CGYY 的 SSO 和业务请求改为始终直连，忽略全局 WebVPN 路由，匹配 UBAA `LocalCgyyApi`。本轮未发送真实预约/取消请求；新进程启动后处于登录页，CGYY 只读链路还需登录后验收。
- 验证：macOS build、iOS generic build、`git diff --check` 通过；全量单元测试结果见本节末尾。

- **自动 WebVPN 回退**：新增自动/直连/WebVPN 网络路线；直连 UC 被 HTTP 483 访问策略拦截时，自动切换北航官方 `d.buaa.edu.cn` 网关并重试。真实账号已通过 WebVPN 完成 CAS 登录，`uc/status` 返回 `code == 0 + data`。
- **原生 iOS 页面层**：iPhone/iPad 登录与原有核心功能页改为原生 SwiftUI，支持登录页工具栏切换网络路线、iPad 侧栏与系统空状态；新增博雅与研究生教务原生只读入口；“研讨室”入口为教学楼 CGYY。图书馆研讨间只读页面因产品范围调整已删除。
- **WebVPN 业务适配**：修复 `routedData` 重编码 POST body 导致的研究生课表空响应；研究生课表现在可读取 30 周、7 门课程。SPOC 登录补齐 SPA 预热、完整 CAS 回调与角色对象解析，实测读取 13 项作业。学期尚未发布排课时返回 `code=1` + 三个空数组现按合法空课表处理。
- **教育系统只读覆盖**：同一授权账号经 WebVPN 实测可读取研究生课表（20 学期/30 周/7 门）、成绩服务、空教室（3 栋/158 间）、图书馆座位（3 馆）、图书馆公开人数（2 校区）、校园通知（5 条）、SPOC（13 项作业）、iclass 当天状态与 UC userinfo JSON；未执行任何写操作。Judge 课程列表结构仍待适配。
- **新增原生只读页面**：博雅课程库（74 门课程、类别筛选、课程详情、已选与完成统计）、研究生教务（学籍白名单摘要、10 章培养方案、59 门计划课程、成绩/考试数量与 7 类 46 个应用目录）。两个页面均通过真实账号 live UI 进入并读回数据；未执行选课或提交。2026-10-19 将两类数据页面补齐到 macOS，并补充课程代码、签到配置、学期范围、楼层筛选等字段。
- **图书馆座位生命周期**：“我的预约”拆分为进行中与历史；进行中记录按上游 `flag_in/flag_out/flag_leave/oksign` 显示签到入座、返回入座、临时离开、完全离开和取消预约。临时离开保留座位，完全离开结束使用；均需二次确认，提交后回查，不自动重试。写协议来自 H5 公开静态资源的前端调用，**真实写操作未验收**。
- **图书馆研讨间代码移除**：此前未挂载的图书馆研讨间页面、解析器与只读 API 已在 0.1.0-alpha.7 删除；图书馆只提供座位预约，研讨室请使用教学楼 CGYY 入口。协议资料保留在 `docs/API.md` 与 `docs/EDUCATION-DATA-MAP.md`。
- **培养进度与缓存**：研究生教务增加“进度 / 培养方案 / 成绩与考试 / 学籍与目录”四档。方案最低总学分 32，课程池 59 门/114 学分；按“已修/在修/未修/待核对”计算总学分进度；2026-10-19 进一步接入学校培养方案执行报告 `zxbg/loadXspyfazxbgInfo.do`，类别卡片显示思想政治理论课 3、基础及专业理论核心课 9、综合素养课 5、培养环节 1 等要求及数学课/当代科技等课组最低分，不再只显示课程池。研究生教务与博雅增加按账号隔离的磁盘缓存，进入页面先显示缓存再主动刷新；页面切换导致的取消不再显示为 `cancelled`。
- **教学楼研讨室（CGYY）**：按 UBAA 移植登录、MD5 签名、场馆/时段/订单/门锁密码接口与滑块图像匹配；macOS/iOS 提供预约、我的预约、门锁密码页面。自动验证码识别按用户明确要求启用，提交前二次确认，失败不自动重发；**真实预约/取消/门锁密码往返未验收**，使用前需自行评估上游条款与风控风险。
- **验证**：macOS 212 项、iOS 模拟器 212 项单元测试通过；iOS generic build 通过；真实账号 live UI 的只读数据验证沿用 2026-10-18 结果，本轮未重新执行。未主动发送签到、暂离、离馆或研讨室预约请求。
- **仍待适配**：培养方案类别/课组最低学分接口；Judge 课程列表结构；真实座位状态与 CGYY 预约/门锁密码往返；真机 Dynamic Type、VoiceOver、写操作与通知投递。


## Ginkgo 0.1.0-alpha（2026-10-16）

首个 alpha 基线，面向本人及少量熟人测试者。只读链路是验收重点；写操作仍属未验收范围。

### 包含模块

- **登录与会话**：CAS 登录、验证码分支、可选钥匙串保存、启动会话验证与静默恢复、登出。
- **今天与课表**：今日课程、本科/研究生周网格与学期总览、课程详情、本科考试安排、课程快照缓存。
- **成绩**：学期切换、成绩列表、参考绩点与加权均分。
- **图书馆**：楼馆/分区/当前时段座位查询、预约记录、确认预约/取消；官网公开在馆人数与沙河阅览室数据、本机小时趋势。
- **空教室**：校区/日期查询、楼栋概览/房间列表/节次对照、搜索与筛选排序、短时缓存。
- **学校作业**：SPOC 只读列表与详情（希冀来源暂时下线，代码与测试保留，见下方限制）。
- **内置更新**：从 GitHub Releases 检查新版本，可一键下载安装；安装只替换应用包，不清除课表、成绩缓存与本机待办。
- **课程签到**：iclass 只读状态查询、按日历史、逐课程人工确认的手动签到与提交后回查。
- **待办**：本机任务、截止时间、完成/恢复/删除，按账号摘要隔离。
- **系统集成**：菜单栏面板、全局快捷键 ⌃⌥B、登录时自动启动、课前 10 分钟提醒、签到状态通知。

### 验证证据（2026-10-16）

- `xcodebuild test`：141 项测试、0 失败（含空教室后台筛选一致性、研究生周次半开区间、希冀来源下线、版本比较与更新下载源回退）。
- **自更新端到端验证**：用 `0.1.0-alpha.1` 测试构建检查到 `v0.1.0-alpha.2`，经镜像下载、校验和比对、替换应用包并重启，版本变为 `0.1.0`；课表/成绩缓存与本机待办、登录会话均保留。
- `xcodebuild build -configuration Release`：通过。
- `git diff --check`：通过。
- 研究生账号真实观察：登录/恢复、当前学期课表（修复后刷新成功）、成绩空列表、图书馆公开人数、空教室查询、SPOC 作业列表、iclass 只读状态与按日历史（2026-10-12 查询到 2 条已签到记录）。
- 钥匙串兼容性：多次 ad-hoc 重新签名后，旧凭据条目的 ACL 可能要求系统授权；读取已改为**非阻塞 + 5 秒超时**，超时后回到登录页并提示“钥匙串需要授权”。首次运行或更新后若出现询问，选择“始终允许”即可继续自动登录。
- 详细验收记录见 [ACCEPTANCE.md](ACCEPTANCE.md)，实现范围见 [IMPLEMENTATION.md](IMPLEMENTATION.md)。

### 已知限制与风险

- **写操作需人工确认**：图书馆预约/取消、iclass 签到提交均可使用，但每次都需要你逐项确认；结果不明确时只提示核实，不会自动重发。
- **希冀（Judge）来源暂时下线**：真实课程列表结构与客户端预期不一致，且本机账号没有该来源作业；代码与测试保留，待拿到真实页面脱敏样本后再启用。作业页当前只显示 SPOC。
- **本科账号链路**（课表、考试、成绩）与验证码分支未做真实账号验收。
- 系统通知投递/点击、登录项批准、全局快捷键尚未人工验收。
- 浅色模式、窄窗口、键盘与 VoiceOver 完整流程未验收；无 UI 自动化测试。
- 研讨室专用预约、阳光打卡、作业提交/附件上传不在本版本范围。
- 图书馆座位历史估算需积累至少 3 个同星期/同小时样本后才显示。

### 运行方式

- 版本标识：`CFBundleShortVersionString` 与 tag 一致（发布构建由 CI 注入）。
- 直接下载：从 [GitHub Releases](https://github.com/JUANWANG-BUAA/ginkgo/releases/latest) 获取 DMG（拖入 Applications）或 ZIP；发布资产附 `checksums.txt`。
- 首次运行或更新后，macOS 可能询问一次钥匙串访问权限：发布包与本地构建都使用同一张稳定自签名证书（`Ginkgo Local Signing`），选择“**始终允许**”后后续构建/更新不再询问；即使弹窗未处理，应用也会在 5 秒后回到登录页并给出提示。签名方案详见 [SIGNING.md](SIGNING.md)。
- 自用：用 Xcode 16+ 打开 `BUAA-Assistant.xcodeproj`，⌘R 运行（本机已验证；Xcode 27.0 / macOS）。
- 命令行构建（`CODE_SIGNING_ALLOWED=NO`）的产物资源未封签，Dock 会显示白色占位图标；本地运行请用 Xcode ⌘R，或构建后执行 `codesign --force --sign - <App>` 再启动。
- 分发他人：当前未配置 Developer ID 签名与公证，首次打开可能需要在「系统设置 → 隐私与安全性」中允许；也可用内置更新在应用内升级。

### 反馈

问题请附运行日志（`AppLog` 输出已脱敏，不含账号/Cookie/正文）、复现步骤和账号类型（本科/研究生）。不要提交真实学号、Cookie、HAR 原件或含个人信息的截图。
