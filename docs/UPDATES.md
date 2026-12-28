# Ginkgo 应用内更新

桌面版从 [Beta.18](_audit/2026-12-28-desktop-beta18-publication.md) 开始内置更新器。Android 的新验签流程尚未发布。[本次验证记录](_audit/2026-12-28-built-in-updates.md)包含公钥指纹和实测范围。Beta.17 桌面客户端需先手动安装一次包含更新工具的版本。普通 `flutter run` 和直接构建的开发包不包含独立安装工具。使用仓库的发布脚本装配，桌面脚本通过 `GINKGO_RELEASE_VERSION` 保留语义版本。

## 信任与分发

1. 沿用匿名 GitHub 发布列表。设置页可随时检查。启动检查不阻塞首帧，同一版本成功检查后 24 小时内跳过。稳定版忽略预发布，已安装预览版可接收更新的预览版或稳定版。
2. Rust 选择精确的标签、文件名、URL、大小与摘要，拒绝重复匹配。预览版本用 SemVer 排序。Windows 依据安装目录内 Inno 卸载文件区分安装版和便携版。
3. `scripts/sign-update.py` 用独立 RSA-3072 私钥对下列 UTF-8 字节做 SHA-256 与 PKCS#1 v1.5 签名。每行以 LF 结束，包含末行。长度为十进制字节数，摘要为 64 位小写十六进制。

```text
Ginkgo-Update-v1
<包含版本及目标平台的完整文件名>
<长度>
<文件 SHA-256>
```

发布正文每个包附一行 `<!-- ginkgo-v1 <文件名> <标准 Base64 签名> -->`。签名行不显示在新客户端的说明中。摘要由 Flutter 的 crypto 库计算，Rust 用内置公钥和 rsa 库验证。发布正文的描述文字不属于签名内容。没有有效签名时不提供应用内下载或安装。旧版已发布资产保持原样。

首次启用时，由维护者授权执行 `python3 scripts/provision-update-key.py --enroll`。该工具只创建新密钥，拒绝覆盖已有配置。新公钥须随源码提交，私钥从内存交给仓库的 Actions Secret，不保留本地副本。

私钥通过 GitHub Actions 的 `GINKGO_UPDATE_SIGNING_KEY` 注入签名步骤。公钥以 SubjectPublicKeyInfo PEM 格式保存到 `rust/crates/ginkgo_upstream/src/codecs/update-public.pem`，随客户端一起构建。公钥未配置或与私钥不匹配时不得发布可安装更新。不要将私钥写入仓库、日志、普通构建产物或 Flutter 资源。换钥前需先用旧钥发布信任新公钥的过渡版本。

桌面发布流程自动生成签名正文。Android 发布门禁维持原状，工作流通过后将 `signed-notes.md` 作为手工预发布正文，勿剥离末尾签名行。离线签名时从仓库根目录执行如下命令，私钥通过受保护的环境变量传入。

```sh
python3 scripts/sign-update.py android dist-android "$NOTES" "$OUTPUT"
python3 scripts/sign-update.py desktop dist-desktop "$NOTES" "$OUTPUT"
```

## 下载与恢复

- 继续下载时按文件摘要定位部分文件，严格核对 206 的区间和总长度。200 全量响应从头写入。下载及安装前检查发布签名，完整文件和安装前分别校验文件摘要。
- Android 继续校验应用 ID、版本号、版本代码与证书，再打开系统安装界面。失败或取消由系统处理。普通应用没有静默降级已安装 APK 的权限。
- macOS 将请求文稿交给随包签名的辅助应用。辅助应用核对宿主、签名和文件摘要，只读挂载 DMG，复制并验证应用包，再准备替换。要求应用名为 Ginkgo.app 且上级目录可写。未提升权限，不关闭沙盒或系统检查。
- Windows 安装版调用经验证的 Inno Setup，便携版展开 ZIP。安装前暂存受管理的应用文件。工作台数据与账号存储不参与替换。应用内发行签名不等同于 Authenticode 或 Apple 公证。
- 更新工具在准备完成后通知旧进程退出。在同一文件系统暂存旧包，安装后启动新进程，等待匹配本次随机标识和目标版本的首帧回执。安装报错、首帧前退出或 60 秒未收到回执时尝试恢复旧程序。无法恢复时保留安装目录旁的 `.ginkgo-backup-*`。回滚仅覆盖应用文件，不恢复 Inno 注册表、外部文件、用户数据或已提交的业务操作。断电、更新工具本身被强杀和首帧后的应用崩溃不属于自动恢复范围。
