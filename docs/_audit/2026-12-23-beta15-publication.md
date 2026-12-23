# Ginkgo Beta.15 发布记录

2026-12-23（北京时间） · `0.1.0-beta.15+25` · [两枚发布标签对应的源码 5b9762c](https://github.com/JUANWANG-BUAA/ginkgo/commit/5b9762ce0680078e62befc49b6466635d471c502)

- [Android 预发布](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/android-v0.1.0-beta.15) · [升级说明](../releases/android-beta15.md)
- [Desktop 预发布](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/desktop-v0.1.0-beta.15) · [安装说明](../releases/desktop-beta15.md)

## 授权与限制

[Android 自动签名](https://github.com/JUANWANG-BUAA/ginkgo/actions/runs/51257735330)在签名前的正式验收检查处停止。本次候选缺少 Android 物理设备覆盖升级、真实账号完整读写和人工安全审查等证据。维护者知悉后明确批准本次 Android 手动签名预发布。正式验收仍为 [blocked](../android-release-readiness.json)，未修改最低版本或网络冻结清单。

本轮发布未使用真实账号，也未向学校提交操作。开发期曾在 macOS 使用本人账号只读验证锻炼查询，详见[接口证据和界面回归](2026-12-23-exercise-and-notices.md)。另见[工作台和个人待办回归](2026-12-23-today-and-tasks.md)。重点通知按标题关键词筛选，没有后台推送。打卡仍由官方平台完成。

## 验证范围

| 环境 | 结果 |
| --- | --- |
| [候选 CI](https://github.com/JUANWANG-BUAA/ginkgo/actions/runs/51255531577) | Rust 契约与会话回归、FRB 生成一致性、Flutter 分析和测试、Android Debug 构建及 Windows 集成检查均通过。开发期在 macOS 上另以单路执行 Flutter 测试，1,199 项通过。 |
| Android ARM64 | 通过正常入口和外部签名生成 Release APK，校验版本名、build 25、非调试、单一 ARM64 ABI、16 KB 对齐、签名及压缩包完整性。证书摘要与已发布的 Beta.14 相同。未验证真机升级后的本机数据保留。 |
| [桌面发布工作流](https://github.com/JUANWANG-BUAA/ginkgo/actions/runs/51255531048) | macOS 完成启动冒烟和只读挂载签名验证。Windows 完成组件与集成测试、安装器静默安装及卸载。macOS 未经 Apple 公证，Windows 安装器未签名。 |

## 公开附件 SHA-256

从两份公开 Release 重新下载附件，逐一比对 GitHub 摘要及校验文件。Android 附件另与本地签名产物比对。

复查下载的 DMG 时，只读挂载后验证了应用签名。主程序、Flutter App 和 Rust 桥接库都包含 x86_64、arm64 两种架构，Info.plist 标记为 `0.1.0.15`（build 25）。Windows 便携包通过 ZIP 完整性检查，包含许可和运行文件，主程序与两份核心 DLL 为 AMD64。

校验结果如下。

```text
9d84a0239326941d817a8e2713b4290921ff48f86650666a98d5460ee457100f  Ginkgo-0.1.0-beta.15-android-arm64.apk
580673a838737e27b77675698f74f9f92f2b53834a0a97a821a47e55161bfaf6  Ginkgo-0.1.0-beta.15-macos-universal.dmg
1c3a04282880fe5469d9bd55514104f540e847dd91554a43c96ec7b34ba0083d  Ginkgo-0.1.0-beta.15-windows-x64-setup.exe
f97cce794f8a39d4df47dfa153a50277375b0cdb94e3b649d96c51cdac49499c  Ginkgo-0.1.0-beta.15-windows-x64.zip
```
