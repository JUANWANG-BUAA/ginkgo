# Ginkgo Beta.17 发布记录

2026-12-26（北京时间） · `0.1.0-beta.17+27` · [发布源码 31548bc](https://github.com/JUANWANG-BUAA/ginkgo/commit/31548bca77dc5951c20809946b37644744eac989)

- [桌面预发布](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/desktop-v0.1.0-beta.17)包含 macOS 通用 DMG，以及 Windows x64 安装器和便携包。[桌面发布流程](https://github.com/JUANWANG-BUAA/ginkgo/actions/runs/51937283054)完成 macOS 启动检查、Windows 集成测试和安装卸载验证。macOS 使用 Ginkgo Local Signing 本地签名，未经 Apple 公证。Windows 安装器未签名。
- [Android ARM64 预发布](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/android-v0.1.0-beta.17)使用维护者本次授权的手动签名。证书摘要与 Beta.16 相同，已校验版本、单一 ABI、非调试、16 KB 对齐和 APK 完整性。
- [候选检查](https://github.com/JUANWANG-BUAA/ginkgo/actions/runs/51937283030)的四项任务均已通过。另见[本机性能对照](2026-12-26-macos-performance.md)和[桌面布局与缓存对照](2026-12-26-desktop-ui-cache.md)。Android 真机覆盖升级、真实账号读写及人工复核未完成，正式验收仍为 [blocked](../android-release-readiness.json)。最低版本和网络冻结清单未改动。

## 桌面验证范围

macOS 构建机检查了主程序的 arm64 与 x86_64 架构，应用内部版本为 `0.1.0.17`，构建号为 `27`。将应用复制到仓库外启动，进程运行 4 秒且日志未出现动态库加载错误或 panic。只读挂载 DMG 后再次验证应用签名。Windows 在原生测试程序中将 Flutter 逻辑宽度从 1280 调整到 600 再恢复，未模拟手工拖动系统窗口。安装器通过静默安装、文件检查和卸载验证。

## 版本衔接

Beta.16 的 [Windows 集成测试](https://github.com/JUANWANG-BUAA/ginkgo/actions/runs/51935630136/job/160574391070) 发现宽窄窗口切换时根路由引用旧组件。桌面版未公开。Android Beta.16 已单独发布，原附件保留，APK 的 SHA-256 为 `d2d4e71d865886d06720153f87cedeadc7585d61e82e5a6d8b9bccd44255deaa`。

Beta.17 使用新的发布标签与 build 27。修复覆盖打开作业详情、切换页面、缩窄再放宽窗口并返回列表。本机执行 `bash scripts/check-mirror.sh` 通过，Flutter 1,279 项通过。两次 Android 发布均获得单独手动签名授权。[Beta.17 自动签名流程](https://github.com/JUANWANG-BUAA/ginkgo/actions/runs/51937386885) 止于正式验收检查。

## 公开附件校验

重新下载四个安装包，逐一核对 GitHub 提供的 SHA-256 和随包校验文件，结果一致。Windows 便携 ZIP 通过完整性、运行文件和 x64 架构检查。下载的 DMG 通过本机镜像完整性与签名验证。本机会话挂载镜像时返回“设备未配置”，镜像内应用的签名验证采用上方 macOS 构建机的结果。

```text
0abe7ad8c04fc25b04f9cd0fcbedfd9225ed88b480f5afc5eb9290088f770cb6  Ginkgo-0.1.0-beta.17-android-arm64.apk
b31d7a47828cf02ac8ad3626cba6b1161b51591bb261f0e92056e194f3a4eb1f  Ginkgo-0.1.0-beta.17-macos-universal.dmg
4b0ad70f55b86ce65ec4ab1e4a2b3ac163d153854ae9775144bfa5bf3c238212  Ginkgo-0.1.0-beta.17-windows-x64-setup.exe
c6e23c7d9481297a0f821fb7b36e02807f99aa1ccae3fa8d68b64baf005adeec  Ginkgo-0.1.0-beta.17-windows-x64.zip
```
