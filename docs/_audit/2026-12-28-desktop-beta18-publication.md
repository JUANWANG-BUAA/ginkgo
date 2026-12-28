# 桌面 Beta.18 发布记录

2026-12-28，版本 0.1.0-beta.18（build 28），[源码](https://github.com/JUANWANG-BUAA/ginkgo/commit/9ffe5551d50de0e52b5a9c9f59e1a78519cb9ebb) · [桌面预发布](https://github.com/JUANWANG-BUAA/ginkgo/releases/tag/desktop-v0.1.0-beta.18) · [构建记录](https://github.com/JUANWANG-BUAA/ginkgo/actions/runs/52285411186)。

- 本次只发布 macOS 通用 DMG、Windows x64 安装器和便携 ZIP。Android 仍为 Beta.17，没有新增签名包，未修改最低版本、正式验收状态或网络冻结规则。
- [首次构建](https://github.com/JUANWANG-BUAA/ginkgo/actions/runs/52284813162)的 Windows 合成升级未能写入新版本标记，发布被阻断。修复父进程已退出时的等待逻辑，增加退出码检查。未发布的桌面标签指向修复后的提交。已公开的历史版本与附件保持不变。
- 在 macOS 和 Windows 构建机使用临时程序验证升级和启动失败恢复。在 macOS 验证应用启动与镜像内签名，在 Windows 运行集成测试和安装卸载检查。测试不等于用户实际安装环境中的完整升级与回滚验收。参见[更新限制](../UPDATES.md)及[桌面交互回归](2026-12-28-desktop-interactions.md)。
- 从公开 Release 重新下载三个文件，逐一对照附件摘要与 checksums.txt，并使用客户端公钥验证发布正文中的三份更新签名。检查 Windows ZIP 完整性、x64 运行库与更新工具，验证 DMG 完整性及签名。macOS 未经 Apple 公证，Windows 安装器未做 Authenticode 签名。

```text
f855f70af3d25f432980f16b00c40767caf968837dae3993cfb3885e85d12275  Ginkgo-0.1.0-beta.18-macos-universal.dmg
cbcfce89269eed72282885751238eb6f7af95c8ce962dac181762969388d4b1f  Ginkgo-0.1.0-beta.18-windows-x64-setup.exe
0989acc931105493720da3a407a39d7deab6471fdf8716f4771ce8bb8dee16d9  Ginkgo-0.1.0-beta.18-windows-x64.zip
```

## 发布后复核

- 使用本版 Rust 核心读取 GitHub 的公开发布元数据，分别以 macOS、Windows 安装版和便携版为目标，从合成旧版本号匹配并验签。三个目标都拒绝改动长度后的证明。本版本号不重复提示，稳定版和 Android 不选择本次桌面预发布。该测试不代表 Beta.17 桌面客户端已内置更新器。
- 本次 Windows 包含 MSVC 额外输出的 `ginkgo_updater.pdb`，不影响手动解压运行或安装。Beta.18 的便携更新器会拒绝带此额外文件的新 ZIP。使用实际下载的便携包在临时目录验证，原始布局被拒绝，仅移出符号文件后通过本版 Rust 文件清单检查。后续打包脚本已移除这个文件并检查顶层条目，尚未用新脚本在 Windows 重新打包。已发布附件未替换。
