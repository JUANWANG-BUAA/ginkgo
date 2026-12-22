# Windows x64 安装器与便携包

在 Windows 本地磁盘检出完整仓库，按 [Flutter 工程指南](../../flutter/README.md) 配置 Flutter、Rust、Visual Studio C++ 桌面工具链和 Inno Setup 6。在仓库根目录运行 Windows PowerShell 5.1。

~~~powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check-mirror-windows-paths.ps1
Set-Location flutter
flutter pub get
Set-Location ..
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build-windows-release.ps1 -VerifyInstaller
~~~

脚本从 flutter/pubspec.yaml 读取版本，按生产入口构建。安装器与 ZIP 使用同一份 Release 目录，包含 MIT 许可、可执行文件、Flutter 与 Rust 动态库及 data 资源。默认输出到 artifacts/local/windows-release，校验文件为 windows-checksums.txt。验证模式会在临时目录完成一次静默安装与卸载，建议使用独立测试环境。

安装器按当前用户安装，未附商业代码签名。便携版需完整解压后运行 ginkgo_mirror.exe。公开发行由 [Desktop 工作流](../../.github/workflows/desktop-release.yml) 汇总 macOS 与 Windows 校验文件。早期 Alpha.4 的补发流程仅供历史追溯。

## Inno Setup 语言文件

`ChineseSimplified.isl` is the official Inno Setup Simplified Chinese language file, vendored from `jrsoftware/issrc` commit `1893601e5a3271000579777df8f347eb4df664cb` (Inno Setup 6.5.0+). Its maintainer and translation attribution are retained in the file header. Keeping it in the repository makes installer builds independent of the language files bundled with a particular Chocolatey package.
