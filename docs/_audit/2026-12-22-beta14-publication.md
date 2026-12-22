# Ginkgo Beta.14 发布记录

2026-12-22（北京时间） · `0.1.0-beta.14+24` · [Android b108565](https://github.com/JUANWANG-BUAA/ginkgo/commit/b108565233d05f0d790000d14ca7ed81377454a6) · [Desktop 1063ef7](https://github.com/JUANWANG-BUAA/ginkgo/commit/1063ef7808460f1c588c6630cb8ecb3572255bb5)

- [Android 预发布](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/android-v0.1.0-beta.14) · [升级说明](../releases/android-beta14.md)
- [Desktop 预发布](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/desktop-v0.1.0-beta.14) · [安装说明](../releases/desktop-beta14.md)

## 范围与例外

维护者在获知正式验收缺口后批准继续更新。沿用手动预发布流程。[自动签名工作流](https://github.com/JUANWANG-BUAA/ginkgo/actions/runs/51045133931)按契约在签名前停止。`python3 scripts/check-contracts.py --release` 仍报告 blocked，历史证据没有绑定本次候选。未改动验收状态、最低版本门禁或网络冻结清单。

未使用真实校园账号，未执行学校写入。物理 Android 覆盖升级、个人数据保留、真实账号读写、实体打印、物理 x64 Windows、Apple 公证和人工安全审查均未验收。Windows 安装器未签名。macOS 记住密码改为沙盒私有文件，详见[隐私说明](../PRIVACY.md)。

桌面标签比 Android 多一笔 Windows 打包改动，应用源码一致。安装器备注使用实际版本，安装版和便携版都附带 MIT 许可。已手动上传并核验桌面包，取消了标签触发的[重复发布工作流](https://github.com/JUANWANG-BUAA/ginkgo/actions/runs/51046627880)，避免替换已核验的附件。

## 验证

| 环境 | 结果 |
| --- | --- |
| macOS 宿主 | 两轮完整 `bash scripts/check-mirror.sh` 通过。会话回归检出 34/34 个可编译错误变体，Rust 工作区、FRB 生成一致性和 Flutter 分析通过，末轮 Flutter 1,169 项通过，无跳过。协议锁仅同步隐私和功能文档摘要。 |
| Android ARM64 | 生产入口外部签名，检查版本、单 ABI、非调试、对齐与签名。临时 API 37 模拟器由 Beta.13 覆盖升级至 Beta.14，首次安装时间不变，冷启动并进入离线演示，查看作业、云盘和云打印。截图来自该演示。 |
| macOS Universal | 检查 arm64 与 x86_64、签名、隔离目录启动 4 秒、DMG 校验及只读挂载复验。 |
| Windows 11 虚拟机 | 本地 NTFS，PowerShell 路径测试通过。修正 3 个测试文件的路径分隔符后，这些文件共 17 项通过、1 项宿主桥接测试按环境跳过。最终安装器通过静默安装、必需文件检查和卸载。便携 ZIP 独立解压后比对关键文件摘要，启动后进程保持 8 秒。主程序、Flutter 和 Rust 动态库均为 AMD64。 |
| 宣传页 | Node 10 项通过。Chrome 核查 320、390、1440 像素宽度，深色模式、移动导航、截图筛选与键盘切换。 |

此前 [Windows CI](https://github.com/JUANWANG-BUAA/ginkgo/actions/runs/51040656918) 有 5 项上传用例失败。合成路径中的斜杠在 Windows 被保留到文件名中，触发文件名校验。修复只涉及测试数据，保留原断言。远端构建进度见[候选 CI](https://github.com/JUANWANG-BUAA/ginkgo/actions/runs/51044289591)。

## 发布附件 SHA-256

从公开 Release 重新下载四个安装文件，逐项核对 SHA-256，与本地构建及 GitHub 附件摘要一致。

```text
b9866148238350406849198245feb23276314a968cc84b7179f0c259021640d4  Ginkgo-0.1.0-beta.14-android-arm64.apk
4a0ba2431cf5fa290bd686ff393f48059b901bef92404b791d0d80dec39e3baa  Ginkgo-0.1.0-beta.14-macos-universal.dmg
d7bf15ce7e0341f705d924f71acc810475bdeffb90a528f00250491998d212f5  Ginkgo-0.1.0-beta.14-windows-x64-setup.exe
7961d9cf102bbc63c99abd78402b6841f1453ec769ae25815d0eb9ba3b74c920  Ginkgo-0.1.0-beta.14-windows-x64.zip
```
