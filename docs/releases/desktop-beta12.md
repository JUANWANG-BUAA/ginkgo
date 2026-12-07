# Ginkgo Desktop Beta.12（macOS + Windows）

版本：`0.1.0-beta.12`（GitHub tag `desktop-v0.1.0-beta.12`）· GitHub prerelease

Release：[desktop-v0.1.0-beta.12](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/desktop-v0.1.0-beta.12)

桌面端与 Android / Rust 共用同一份业务核心，在 Beta.12 中完成了围绕大屏与键鼠交互的两阶段 UI 重构（Stage 1 + Stage 2）：

## 桌面端重点改进

- **Stage 1 · 桌面基座与品牌识别**
  - 重新生成 macOS `.icns`（AppIcon 1024px 含圆角安全区）与 Windows `.ico` 多分辨率银杏品牌图标（`scripts/generate-desktop-icons.sh`），替换早期遗留桌面图标。
  - 配置 macOS 透明标题栏与紧凑左栏导航，`window_manager` 默认 `1280×800` 尺寸（最小 `960×640`），贴合桌面系统视窗习惯。
  - 新增全局命令面板 **`⌘K` / `Ctrl+K`**（`DesktopCommandPalette`），支持键盘上下选择与回车跳转主要校园服务模块及快捷操作。
  - 课表筛选与设置选项升级为桌面弹窗选择器（`DesktopPickerDialog`），macOS 构建统一关闭重复网络权限提示噪音并稳定 Keychain 访问。
- **Stage 2 · 多栏布局与高信息密度界面**
  - **今日工作台（7:5 Bento 看板）**：左侧展示实时课程节奏与课前签到状态，右侧并排呈现 SPOC 截止提醒、校园通知与个人待办。
  - **周课表与右侧检验面**：顶部工具栏内嵌周次切换与教学楼空教室查询；点击课程或考试卡片在右侧滑出 `ScheduleDesktopInspector`，无需打断全周上下文。
  - **作业与通知 Master-Detail 分栏**：左侧可筛选列表 + 右侧实时阅读题目正文、截止倒计时与附件下载（`DesktopSplitPane`）。
  - **学业成绩多列表格**：`GradesDesktopTable` 支持按学期、课程名、成绩、学分排序，支持关键词实时过滤与培养方案学分进度条展示。

## 分发产物与 SHA-256 校验

| 平台 | 文件 | 大小 | SHA-256 |
| --- | --- | --- | --- |
| **macOS（Universal：Apple Silicon + Intel）** | `Ginkgo-0.1.0-beta.12-macos-universal.dmg` | 45 MB | `e98f328e54a1544597795fdb2dd8ac5fc498a981547a346377842b300b9020a4` |
| **Windows x64（安装器）** | `Ginkgo-0.1.0-beta.12-windows-x64-setup.exe` | 23 MB | `10fef8e1245b98089ad4aab34a3a97b16d06c925bdd58612218126d196359d59` |
| **Windows x64（便携版）** | `Ginkgo-0.1.0-beta.12-windows-x64.zip` | 29 MB | `a46e1d222ec7c103b7172dba5d3a5c3d85aea21d884c0f05adb9a7a8d84f5675` |
| **校验清单** | `checksums.txt` | 319 B | 与以上三项摘要一致 |

## 首次启动说明

- **macOS**：个人开源构建未使用付费 Apple 开发者证书公证。将 `Ginkgo.app` 拖入「应用程序」后，若系统提示“无法验证开发者”或“已损坏”，请右键点击应用选择“打开”，或在终端运行：
  ```sh
  xattr -dr com.apple.quarantine /Applications/Ginkgo.app
  ```
- **Windows**：安装器基于 Inno Setup 构建并打包 x64 运行时，暂未购买商业代码签名证书。若 Windows SmartScreen 弹出提示，请点击 **「更多信息 → 仍要运行」**，并在下载后核对上方 SHA-256 校验码。

> 本软件为非官方个人开源项目，测试版仍在推进真实学校场景验收（详见 [MIRROR-TODO](../MIRROR-TODO.md)），重要日程、预约与学业记录请以学校官方系统为准。
