# Ginkgo Desktop Beta.13（macOS + Windows）

版本：`0.1.0-beta.13`（GitHub tag `desktop-v0.1.0-beta.13`）· GitHub prerelease

Release：[desktop-v0.1.0-beta.13](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/desktop-v0.1.0-beta.13)

桌面端与 Android / Rust 共用同一套业务核心，在 Beta.13 中同步合入了课表可靠性、跨页作业共享同步、离线连接状态条与 Rust 并发续期加固：

- 课表离线缓存默认周与指定周去重并兼容旧缓存；本机自建课程按学期绑定、写入失败保留弹窗草稿、损坏文件只读保护，宽屏分栏与窄窗下的工具栏按实际栏宽自适应排版。
- 「今天」与「作业」页共享作业缓存源与刷新队列，减少重复请求并显著加快作业截止排序；跨午夜按模块独立刷新，不再被慢请求阻塞或自动轮询签到。
- 离线恢复直达课表、作业等非首页标签时展示连接状态条与一键重试连接/重新登录入口，并保持各标签子树状态不丢失。
- 底层同步升级至 Rust Edition 2024，合并并发无感续期、加固会话退出/恢复竞态与可信重定向边界；新增统一桌面端 CI/CD 发布流水线与本地校验脚本。

## 分发产物与 SHA-256 校验

| 平台 | 文件 | 大小 | SHA-256 |
| --- | --- | --- | --- |
| **macOS（Universal：Apple Silicon + Intel）** | `Ginkgo-0.1.0-beta.13-macos-universal.dmg` | 45 MiB | `dddb969a8dcf7fbaa9de428757b55a7d7e553b007b85419240e1aba73c5304ca` |
| **Windows x64（安装器）** | `Ginkgo-0.1.0-beta.13-windows-x64-setup.exe` | 23 MiB | `10bdac677e4f9fb6824eed403a375abdc74894a83dcf7cc0a87e7ffa5272ec0c` |
| **Windows x64（便携版）** | `Ginkgo-0.1.0-beta.13-windows-x64.zip` | 29 MiB | `3e5f61ec5c86ba29fd9f7fb275fa6365c96210ec6178f6c09cddf74d0d125601` |
| **校验清单** | `checksums.txt` | 319 B | 与以上三项摘要一致 |

## 首次启动说明

- **macOS**：个人开源构建未使用付费 Apple 开发者证书公证。将 `Ginkgo.app` 拖入「应用程序」后，若系统提示“无法验证开发者”或“已损坏”，请右键点击应用选择“打开”，或在终端运行：
  ```sh
  xattr -dr com.apple.quarantine /Applications/Ginkgo.app
  ```
- **Windows**：安装器基于 Inno Setup 构建并打包 x64 运行时，暂未购买商业代码签名证书。若 Windows SmartScreen 弹出提示，请点击 **「更多信息 → 仍要运行」**，并在下载后核对上方 SHA-256 校验码；便携 ZIP 需完整解压后运行 `ginkgo_mirror.exe`。

> 本软件为非官方个人开源项目，测试版仍在推进真实学校场景验收（详见 [MIRROR-TODO](../MIRROR-TODO.md)），重要日程、预约与学业记录请以学校官方系统为准。
