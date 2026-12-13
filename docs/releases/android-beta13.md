# Ginkgo Android Beta.13

版本：`0.1.0-beta.13+23`（versionCode 23）· GitHub prerelease

Release：[android-v0.1.0-beta.13](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/android-v0.1.0-beta.13)

- 图书馆新增扫码查书与座位扫码入口，支持快速识别馆藏条码与座位码并延续原有预约确认与回查边界。
- 课表离线缓存改为默认周与指定周共用单份记录并兼容旧缓存；本机自建课程按学期绑定、保存失败保留草稿、读取损坏时暂停写入，修复单节重叠课程数量标记遮挡课名与窄屏工具栏排版问题。
- 工作台与作业页共享同一作业缓存源并优化截止排序，减少重复读取；跨午夜按模块独立刷新且不自动轮询签到；离线启动直达课表、作业等主标签时直接展示连接状态与重连/重登入口。
- 加固 Rust 并发无感续期合流与会话栈隔离，并将单目标 ARM64 安装包原生库收窄为纯 `arm64-v8a`，去除多余架构库。

## 分发产物与 SHA-256 校验

| 文件 | 大小 | SHA-256 |
| --- | --- | --- |
| `Ginkgo-0.1.0-beta.13-android-arm64.apk` | 49 MiB | `d261020595491a3956244f13482d4065b69305054218d9a8c72b5aea886a7040` |
| `Ginkgo-0.1.0-beta.13-android-arm64.apk.sha256` / `checksums.txt` | 105 B | 与上方 APK 摘要一致 |

升级前建议备份重要个人待办；若曾安装本地 Debug 调试包，因签名不同请先卸载后再安装签名版。测试版，物理设备、真实校园账号与写入验收仍按 [MIRROR-TODO](../MIRROR-TODO.md) 记录。
