# 参与 Ginkgo

## 反馈问题

请先搜索[已有问题](https://github.com/JUANWANG-BUAA/ginkgo/issues)，再用[反馈模板](https://github.com/JUANWANG-BUAA/ginkgo/issues/new?template=android-beta.md)写明版本、平台、复现步骤、预期与实际结果。能用离线演示复现时请优先提供演示步骤。

请勿公开真实学号、课表、成绩、文件内容、凭据、Cookie、票据、原始 HAR 或未脱敏日志。涉及账号或数据泄露时，请先私下联系维护者，避免在公开 Issue 中披露敏感细节。

## 提交改动

1. 从 `main` 建立 `feat/<模块>` 或 `fix/<问题>` 分支。查阅[平台范围](docs/MULTI-PLATFORM-STRATEGY.md)、[唯一待办](docs/MIRROR-TODO.md)和[架构边界](docs/ARCHITECTURE-TOPOLOGY.md)。
2. 让一次改动围绕一个问题。修复缺陷时先用合成数据复现，再增加回归测试。共享 Flutter 与 Rust 代码需兼容桌面构建。
3. 按[工程指南](flutter/README.md)配置环境。代码变更从仓库根目录执行 `bash scripts/check-mirror.sh`，宣传页可单独执行 `node --test scripts/check-landing-test.cjs`。提交前运行 `git diff --check`。
4. 提交主题使用简短中文。PR 写明问题、改动范围、关联 Issue、验证命令与未覆盖场景。界面变化附演示截图。按[测试指南](docs/TESTING.md)区分自动化、模拟器、真机和真实账号结果。

## 学校服务与隐私

共享网络和认证链受[冻结规则](docs/NETWORK-FREEZE.md)保护。修改前须取得明确授权，不得自行更新冻结清单。学校协议以 [API 文档](docs/API.md)为准。不要用真实账号运行自动化或自动提交学校业务。涉及凭据、TLS、日志、权限和沙盒的改动需按[协作规则](docs/COLLABORATION.md)人工审查。

仓库只接受合成或已脱敏的测试样例。数据保存和反馈要求见[隐私说明](docs/PRIVACY.md)。
