# Ginkgo · 北航校园工作台

在手机上查下一节课的教室，在电脑上看作业附件，或从北航云盘选一份资料加入图书馆打印队列。Ginkgo 是面向北航学生的非官方开源客户端，支持 Android、macOS 和 Windows。

[项目主页与演示](https://juanwang-buaa.github.io/ginkgo/) · [版本记录](docs/RELEASE-NOTES.md) · [文档目录](docs/INDEX.md) · [反馈问题](https://github.com/JUANWANG-BUAA/ginkgo/issues/new/choose)

## 下载与安装

| 平台 | 预发布包 | 安装前请注意 |
| --- | --- | --- |
| Android ARM64 | [签名 APK 与校验文件](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/android-v0.1.0-beta.17) | 覆盖升级前备份重要待办。卸载会清除本机数据。 |
| macOS · Apple Silicon / Intel | [通用 DMG](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/desktop-v0.1.0-beta.18) | 将 Ginkgo 拖入“应用程序”。当前版本未经 Apple 公证。 |
| Windows x64 | [安装器或便携 ZIP](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/desktop-v0.1.0-beta.18) | 安装器未签名。使用便携版时请完整解压，再运行 `ginkgo_mirror.exe`。 |

桌面版从 Beta.18 起支持在设置中检查、下载并安装更新。Beta.17 及更早版本请先手动安装一次。Android 当前仍为 Beta.17。

请将安装文件的 SHA-256 与对应 Release 中的 `.sha256` 或 `checksums.txt` 对照。校验不符时请勿安装。首次打开可选择**离线演示**，无需学号或密码。

## 日常使用

| 北航云盘 | 图书馆云打印 | SPOC 作业 |
| :---: | :---: | :---: |
| ![北航云盘目录和配额](docs/images/android-drive.png) | ![云打印选文件和打印参数](docs/images/android-print.png) | ![作业筛选和提交状态](docs/images/android-homework.png) |

*Android Beta.14 离线演示，使用合成数据。[查看更多桌面和手机界面](https://juanwang-buaa.github.io/ginkgo/#screenshots)*

- **上课与作业**　今天页提示下一节课和时间冲突。查看课表、考试、签到码和作业截止时间，也可以按学期添加本机课程。完成个人待办不会提交学校作业。
- **学习与教务**　阅读 SPOC 课程资料，查询成绩、培养方案、博雅课程与评教状态。绩点试算仅供参考。
- **空间与资料**　查馆藏、选座、找空教室、预约研讨室。北航云盘个人库需要直连，单文件上传与下载上限为 100 MiB。云打印单文件上限为 32 MiB，加入队列后仍需到打印点操作。
- **校园通知**　浏览新闻网、教务部、研究生院、学生中心和体育部的最新通知。重点筛选依据标题关键词，可能漏掉重要事项，办理时间请核对原文。
- **课外锻炼**　查看阳光打卡认定、TD 线、赛事奖励和本周进度。手机端从「更多 → 校园」进入，实际打卡请前往官方平台。
- **校园生活**　查看校车与就业活动。校园卡、网费和收入记录仅支持查询。

桌面端用 `⌘K` 或 `Ctrl+K` 快速切换服务。各平台的[功能与读写范围](docs/FEATURES-AND-PROTOCOLS.md)和[验收进度](docs/MIRROR-TODO.md)分别维护。

## 隐私与试用限制

学校请求由设备直接发往北航系统或经北航官方 WebVPN 访问，项目不设中转服务器。只有选择“记住密码”后才保存密码。各平台的凭据、会话和缓存存储方式见[隐私说明](docs/PRIVACY.md)。

预发布版尚未完成全部真机和真实账号验收。云盘、云打印等写操作请核对目标后再确认。若结果不明，请先刷新原目录、队列或学校系统核实，避免重复提交。重要记录以学校官方系统为准。

## 开发与贡献

Android 是功能开发目标。macOS 和 Windows 共用 Flutter 界面和进程内 Rust 核心。旧版原生 SwiftUI macOS 与 iOS 工程已冻结。

按 [Flutter 工程指南](flutter/README.md) 配置工具链，在仓库根目录运行完整检查。以下命令以已连接的 Android 模拟器为例。

```sh
bash scripts/check-mirror.sh
cd flutter
flutter devices
flutter run -d emulator-5554
```

提交前请阅读[贡献指南](CONTRIBUTING.md)、[架构与数据流](docs/ARCHITECTURE-TOPOLOGY.md)和[网络冻结范围](docs/NETWORK-FREEZE.md)。修复问题请附可复现步骤和回归测试，界面改动请使用演示数据截图。请勿提交真实学号、Cookie、票据、密码、原始日志或未脱敏截图。

## 许可与致谢

采用 [MIT 许可](LICENSE)。感谢 [UBAA](https://github.com/BUAASubnet/UBAA)、[buaa-api](https://github.com/fontlos/buaa-api) 和 [Auto-BUAA-icw](https://github.com/CoolwindHF/Auto-BUAA-icw) 的作者与贡献者。
