# 宣传文案与关键词

> 用途：GitHub 仓库信息、社区发帖、社交分享的统一口径。发布时直接复制，避免各文档说法不一致。
> **三端统一（Android + macOS + Windows）**：桌面端公开版本 `desktop-v0.1.0-beta.13`（macOS Universal DMG + Windows x64 EXE/ZIP），Android 公开版本 `android-v0.1.0-beta.13`（单 ARM64 ABI 签名 APK）；早期 SwiftUI macOS / iOS 源码已冻结归档（停在 `0.1.0-alpha.7`）。

## 当前口径（三端统一工作台）

**核心介绍**：三端统一的北航校园工作台（Android + macOS + Windows）。打开就知道今天要关注什么——课表、作业、签到、图书馆座位、研讨室与校园账户收进一套应用；免费开源，Flutter + Rust 本地直连学校系统，不经过项目自建中转服务器。

| 平台 | 状态与入口 |
|------|----------------|
| **Android** | **公开试用（Beta）**。公开版本 `0.1.0-beta.13`（build 23），Android 7.0+ / 单 ARM64 ABI 签名 APK；覆盖工作台、课表与考试（含按学期绑定本机自建课与 `.ics`/WakeUp 导出）、SPOC 作业共享同步与学习、实时签到码、图书馆扫码查书/座位扫码与选座、研讨室与门锁码、空教室、博雅、研究生与本科生教务、校园卡、网费流量、财务收入只读、评教状态检查、校车、宣讲、校园通知、离线首屏缓存与桌面小组件 |
| **macOS（Flutter + Rust）** | **公开试用（Beta）**。公开版本 `desktop-v0.1.0-beta.13`，Apple Silicon + Intel 通用 DMG；搭载银杏图标、透明标题栏、`⌘K` 全局命令面板、今日 7:5 Bento 看板、课表右侧详情与空教室抽屉、作业/通知 Master-Detail 分栏、成绩排序表格及 Beta.13 稳定性与离线恢复优化 |
| **Windows（Flutter + Rust）** | **公开试用（Beta）**。公开版本 `desktop-v0.1.0-beta.13`，x64 Inno Setup 安装器 + 便携 ZIP；与 macOS 共享全套桌面大屏交互与 Beta.13 稳定性优化 |
| SwiftUI macOS / iOS | **历史归档（已冻结）**。保留早期的原生 SwiftUI 源码与 `v0.1.0-alpha.7` 归档，不再排期新功能 |

下载链接分别指向 `desktop-v0.1.0-beta.13`（macOS / Windows）与 `android-v0.1.0-beta.13`（Android）；官网宣传页会根据 GitHub Release API 自动更新三端链接与版本号。国内下载速度取决于 GitHub 连通性，页面提供第三方代理备用入口并提示核对 SHA-256。**不夸大未验收能力**：所有尚未完成真实学校账号核对的写入或新模块仍标注为按待办推进验收；对外致谢开源项目（`BUAASubnet/UBAA`、`fontlos/buaa-api`、`CoolwindHF/Auto-BUAA-icw`）时仅表达致谢。主页与 README 素材均来自**离线演示模式**的合成数据，不含真实账号信息。

## 命名与品牌

- **仓库名 / 应用显示名**：`Ginkgo`（北航校园工作台）；应用内标题、登录页与通知文案已统一为 Ginkgo。
- **Android 标识**：`cn.edu.buaa.ginkgo.ginkgo_mirror`；旧 macOS 标识 `com.buaaassistant.app`、钥匙串 service `com.buaaassistant.credentials` 与本机缓存目录保留，避免老用户丢数据。

## 免责声明（发帖时请附上）

> Ginkgo 是非官方个人开源项目，与北京航空航天大学及其任何部门无隶属、合作或授权关系。项目仅出于个人学习与自用目的直连学校公开服务，不提供破解或绕过风控的能力；数据以学校官方渠道为准；使用者应遵守学校服务条款并自行承担使用风险。代码按 MIT 许可“按原样”提供。

## GitHub 仓库信息

- **仓库名**：`ginkgo`（完整地址 `github.com/JUANWANG-BUAA/ginkgo`，"BUAA"在账号名里）
- **Description（≤ 120 字符）**：
  `北航校园工作台 · Android / macOS / Windows（课表/作业/签到/图书馆/研讨室）· Flutter + Rust · 本机直连无自建中转`
- **Website**：`https://juanwang-buaa.github.io/ginkgo/`
- **Topics**：
  `buaa` `beihang` `android` `macos` `windows` `flutter` `rust` `campus` `schedule` `checkin` `library-booking` `graduate` `student-tools` `open-source` `ios`

## 关键词

北航、BUAA、Beihang、北航助手、校园助手、Android 应用、Flutter、Rust、课表、课程表、签到、打卡、iclass、图书馆预约、座位预约、研讨室预约、CGYY、门锁密码、研究生教务、培养方案、学分地图、博雅、成绩查询、GPA、空教室、学校作业、SPOC、校园通知、待办、应用内更新、APK 下载、直连、隐私、本地缓存、开源

## 一句话介绍

- **极简版**：把北航的一天，收进三端工作台。
- **完整版**：Ginkgo 把北航课表、作业、签到、图书馆扫码选座与研讨室收进 Android / macOS / Windows 三端统一工作台；免费开源，本地直连学校系统，不经过项目自建中转服务器。

## 长介绍（README / 仓库首屏）

> 打开就知道今天要关注什么。
>
> Ginkgo 把北航常用的校园系统收进三端统一工作台：**课表**（周视图与每日清单、学期与周次、考试安排、按学期绑定的本机自建课程与 `.ics`/WakeUp 导出）、**作业**（SPOC 列表与详情、截止倒计时、跨页共享同步、个人文件提交需确认）、**签到**（iclass 状态逐课核对，课前实时签到码与只读回查）、**预约**（图书馆座位、扫码查书与座位扫码、教学楼研讨室 CGYY 与门锁密码），另外还有成绩与 GPA 本地试算、研究生教务学分地图、博雅课程、评教状态检查、空教室、SPOC 学习、本人借阅、校园卡与网费流量、财务收入只读、校园通知和本机待办。
>
> Flutter + Rust（Edition 2024）同一套工程，手机底部标签导航、桌面端自动展开为侧栏与双栏工作台（含 `⌘K / Ctrl+K` 命令面板）。查询在设备进程内直连学校系统或经北航官方 WebVPN，不经过项目自建中转服务器；密码可选存入系统安全存储（Android Keystore / macOS Keychain / Windows Credential Manager），个人待办与日常离线快照按账号隔离保存在本机。

## 社交分享文案

**论坛标题（V2EX / 少数派 / 北航社区）**：

```
[开源] Ginkgo：北航三端校园工作台（Android / macOS / Windows，Flutter + Rust 本地直连）
```

**正文模板**：

```
分享一个自己写的北航校园工作台：Ginkgo（Android / macOS / Windows，Flutter + Rust）。

它把北航常用的校园系统收进三端统一工作台：
- 工作台：当天课程、签到码、近期作业、近期考试和个人待办，支持跨午夜自动刷新与离线首屏缓存
- 课表：周视图 / 每日清单、学期与周次切换、按学期绑定的本机自建课程、考试安排及 .ics / WakeUp 导出
- 作业：SPOC 列表与详情、截止倒计时，跨页共享同步，个人文件提交前需确认
- 空间：图书馆扫码查书与选座、教学楼研讨室（CGYY）与空教室
- 账户与其它：成绩与 GPA 本地试算、博雅、研究生学分地图、评教状态检查、SPOC 学习、校园卡、网费流量、财务收入只读、校园通知和本机待办

请求在本机直连学校系统或走北航官方 WebVPN，不经过自建中转服务器；密码只有勾选后才存入系统安全存储（Keystore / Keychain / Credential Manager）。

当前公开测试版为 0.1.0-beta.13（Android 7.0+ ARM64 APK / macOS Universal DMG / Windows x64 安装器与便携 ZIP）。签到、预约和作业提交都会先确认，结果不明时只回查、不自动重发；部分真实写入场景仍在验收，重要信息请以学校官方系统为准。反馈请勿附密码、Cookie、真实学号或未打码截图。

GitHub: https://github.com/JUANWANG-BUAA/ginkgo
项目主页（含截图与演示录屏）: https://juanwang-buaa.github.io/ginkgo/
```

**朋友圈 / 小红书短文案**：

```
写了个北航用的三端校园工作台（Android / macOS / Windows）：课表、作业、签到、图书馆扫码选座一个应用看完。
Flutter + Rust 本地直连学校系统，不经过自建中转服务器；开源在 GitHub，北航同学自取。
当前 Beta.13 公开试用中，重要信息请以学校官方记录为准。
（非官方项目，与学校无隶属关系；使用请遵守学校相关服务条款）
```

## 视觉素材

- **桌面端高清截图**（1920 × 1200 PNG + `*-1280.webp`，离线演示合成数据）：
  `docs/images/desktop-today.png`（今日 Bento 浅色）、`desktop-today-dark.png`（今日 Bento 深色）、`desktop-schedule.png`（周课表双栏与右侧详情）、`desktop-homework.png`（作业 Master-Detail 分栏）、`desktop-grades.png`（成绩多列排序表格）。
- **Android 原始截图**（1080 × 2400，离线演示合成数据，无个人信息）：
  `docs/images/android-today.png`（工作台）、`android-schedule.png`（课表）、`android-homework.png`（作业）、`android-checkin.png`（签到）、`android-reservations.png`（预约）、`android-cgyy.png`（研讨室）、`android-library.png`（图书馆）
- **页面优化图**：对应的 `desktop-*-1280.webp` 与 `android-*-640.webp` 用于页面首屏加载，原始高分辨率 PNG 保留用于灯箱放大预览。
- **演示录屏**：`docs/media/ginkgo-android-demo.mp4`（约 20 秒，真实 Android 构建的离线演示模式）与 `docs/media/ginkgo-cold-start.mp4`（冷启动品牌动画）。
- **应用图标**：统一使用银杏叶品牌标识；`scripts/generate-desktop-icons.sh` 负责生成 macOS `.icns` 与 Windows `.ico`。
- **生成方式**：Android 素材由 `flutter/integration_test/promo_capture_test.dart` 生成，桌面端素材由无头 `flutter test` 高分屏渲染导出（仅合成样例数据）。
- **社交预览图**：`docs/images/ginkgo-android-social.png`（1200 × 630）；首页 OG 与 Twitter 大图指向该素材。
- **项目主页**：`docs/index.html`（GitHub Pages：main 分支 /docs 目录）；展示桌面端 + 移动端双设备首屏、三端安装卡、Beta 边界、脱敏反馈、演示录屏和截图灯箱。

## 发布节奏建议

1. 先发校内渠道（班级/实验室群、北航开源社区），收集 Android 与桌面端的第一批试用反馈；
2. 真实写操作（签到/预约/提交）验收完成后再发 V2EX、少数派等公开渠道；
3. 每个渠道都带 **项目主页 + GitHub** 两个链接；README 首屏同步展示桌面端工作台与移动端截图/录屏，降低理解成本；
4. 每次发布 `android-v*` 或 `desktop-v*` 后同步更新：仓库 Description、README 顶部下载链接、主页版本号（自动）、[docs/RELEASE-NOTES.md](RELEASE-NOTES.md) 与 [docs/releases/](releases/)。
