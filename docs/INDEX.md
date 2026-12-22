# Ginkgo 文档索引

Android、macOS 和 Windows 共用 Flutter 与 Rust。旧版原生 SwiftUI 工程已冻结。查找安装包请从[下载与安装](../README.md#下载与安装)进入，查看每版变更请读[发布记录](RELEASE-NOTES.md)。

## 产品与开发

- [参与贡献](../CONTRIBUTING.md) · [平台与交付范围](MULTI-PLATFORM-STRATEGY.md)
- [功能与读写边界](FEATURES-AND-PROTOCOLS.md) · [项目说明](../README.md) · [宣传文案](PROMOTION.md)
- [Android 开发设定](ANDROID-DEVELOPMENT.md)：当前范围、体验与平台约束。
- [实施现状](MIRROR-IMPLEMENTATION.md)：工作树已实现内容。
- [唯一待办](MIRROR-TODO.md)：全部未完成事项。
- [平台差距](MIRROR-PARITY.md)：能力与验收边界。
- [UI 设计](UI-DESIGN.md)：当前 Android 规则及历史 SwiftUI 参考。

## 架构与协议

- [架构拓扑](ARCHITECTURE-TOPOLOGY.md) · [可交互调用图](architecture/index.html) · [生成说明](architecture/README.md)
- [接口索引](INTERFACE-INDEX.md)：应用契约与生成源码索引。
- [Rust / Flutter 架构](MIRROR-ARCHITECTURE.md)：依赖和职责。
- [学校协议](API.md)：协议事实的唯一来源。
- [网络冻结](NETWORK-FREEZE.md)：Beta.9 固定基线、具体授权例外与强制门禁；没有自动到期解冻。
- [隐私](PRIVACY.md)：数据位置、账号隔离及清理边界。

## 测试与交付

- [测试策略与质量工作流](TESTING.md) · [协作与人工审查](COLLABORATION.md)
- [回归与质量保证矩阵](COMPLETE-TESTING-MATRIX.md)：Beta 3–13 历史缺陷与自动门禁的真实测试映射。
- [Flutter 工程指南](../flutter/README.md)：完整门禁、设备测试、正常入口构建。
- [发布验收契约](ANDROID-RELEASE-CONTRACT.md)：候选绑定、真实账号/设备/写入/人审证据要求。
- [机器验收状态](android-release-readiness.json)：按层记录证据和手动发布例外，不代表完整验收通过。
- [历次审计](_audit/)：按日期查阅构建、测试、发布与未覆盖范围。

历史优化总结、设计草稿、测试数量和“发布就绪”标题不能替代当前候选的门禁或真实验收。新的未完成事项只进入 MIRROR-TODO，不从历史计划推定新授权。
