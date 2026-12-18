# Ginkgo 回归与质量保证测试矩阵

更新：2026-12-17。本文记录历史线上回归（Beta 3–Beta 13）与核心工程不变量对应的**真实可执行测试与自动门禁**，取代早期草稿中已失效的占位文件名。完整分层策略与执行命令见 [TESTING.md](TESTING.md)。

---

## 1. 历史回归追溯矩阵（全部绑定真实源码测试）

| 历史版本 / 缺陷 | 根因与不变式 | 真实可执行回归与门禁 | 覆盖层级 |
| --- | --- | --- | --- |
| **Beta 3** 缺验证码交互界面 | 登录挑战须支持图片展示、输入与刷新，不丢失上下文 | `flutter/test/auth_challenge_widget_test.dart`、`gateway_challenge_test.dart`、`rust/crates/ginkgo_upstream/src/auth/challenge_tests.rs` | L1 + L3 |
| **Beta 4** 首页隐式触发敏感读取 / 更多页底栏遮挡 / 刷新闪烁空分区 | 首页禁止隐式触发签到/认证读取；底栏安全留白；后台刷新保持空态隐藏 | `flutter/test/stability_constraints_test.dart`、`service_directory_injection_test.dart`、`today_progressive_widget_test.dart`、`scripts/check-beta-flutter-regressions.py` | L3 + 历史回放 |
| **Beta 5** 验证码类型白名单 / 课表七日与四模式窄屏溢出 / Demo 作业详情失配 | 接受非 `local` 挑战类型；320–430dp 大字号可用；宿主 FFI 演示列表/详情一致 | `flutter/test/stability_constraints_test.dart`、`schedule_day_strip_regression_test.dart`、`schedule_modes_regression_test.dart`、`demo_bridge_contract_test.dart` | L3 + L4 |
| **Beta 6** 多模块并发重试 / 北京时间壁钟双转换 | 凭据拒绝全局锁定；壁钟只按 `Asia/Shanghai` 解释一次 | `rust/crates/ginkgo_upstream/src/services/tests/session_lifecycle.rs`、`flutter/test/school_wall_clock_bridge_test.dart`、`scripts/check-session-regressions.py` | L1 + L4 |
| **Beta 7** 登录失败缺少客户端退避 / 成绩首读失败后无法选学期 | 3/4/5+ 次凭据失败分别退避 60/120/300s 并持久化（无凭据）；成绩失败仍可选学期 | `flutter/test/login_retry_backoff_test.dart`、`stability_constraints_test.dart`、`grades_term_recovery_test.dart` | L3 |
| **Beta 8** 仅 WebVPN + 验证码登录阻断与高频风控保护 | 冻结 Beta.9 认证/路由/Cookie 状态机，不省略票据消费，不自动重发密码 | `scripts/check-network-freeze.py`、`scripts/check-session-regressions.py`、`rust/crates/ginkgo_upstream/tests/transport_loopback.rs` | L0 + L1 |
| **Beta 9** 后台提醒失败污染前台会话 / 账号切换迟到响应串号 | 后台失败不触发前台登出；账号/服务切换后丢弃迟到响应并停止旧控制器排程 | `flutter/test/background_reminders_test.dart`、`reminder_lifecycle_test.dart`、`bug_fixes_test.dart`、`scripts/check-android-background-reminders.sh` | L3 + L5 |
| **Beta 10–13** 超时保留旧快照 / 写操作不重放 / 离线首屏与桌面交互 | `TimeoutException` 与网络故障保留旧值及原 `fetchedAt`；写操作 `Uncertain` 零重放 | `flutter/test/resilience_and_budget_regression_test.dart`、`offline_first_startup_test.dart`、`desktop_ui_phase1_test.dart`、`desktop_ui_phase2_test.dart`、`rust/crates/ginkgo_core/tests/workspace_ports.rs` | L1 + L3 |
| **2026-12-17** 深色模式动态色未解析导致黑字 / 登录开关缺 TalkBack 标签 / 云打印全链路 | 自动化深色文本解析审计、Flutter 官方 `labeledTapTargetGuideline` 校验、云打印全栈隔离与不变量回归 | `flutter/test/theme_and_accessibility_matrix_test.dart`、`cloud_print_page_test.dart`、`notices_page_test.dart`、`flutter/integration_test/cloud_print_test.dart`、`rust/crates/ginkgo_domain/tests/domain_invariants.rs`、`rust/crates/ginkgo_core/tests/application_invariants.rs` | L1 + L2 + L3 + L5 |

---

## 2. 自动化门禁与自测覆盖清单

| 门禁脚本 | 守护目标 | 配套自测脚本 | CI 位置 |
| --- | --- | --- | --- |
| `scripts/check-network-freeze.py` | 保护 64 个 Beta.9 认证/网络基线文件不被擅改 | `check-network-freeze-test.py` | `mirror.yml` (`contracts`) |
| `scripts/check-mirror-architecture.py` | crate 依赖方向、UI 零 `infrastructure`/`jsonDecode`/600 行上限、Rust 锁不跨 await | `check-mirror-architecture-test.py` | `mirror.yml` (`contracts`) |
| `scripts/check-design-tokens.py` | 设计令牌硬编码字面量只减不增 | `check-design-tokens-test.py` | `mirror.yml` (`contracts`) |
| `scripts/check-ui-language.py` | 5 个一级标签、图标徽标、汇总层、单行说明与无卡片内刷新按钮 | `check-ui-language-test.py` | `mirror.yml` (`contracts`) |
| `scripts/check-test-quality.py` | 禁止空壳恒真断言、无生产导入剧场测试、无条件 `skip: true`、废弃测试 API 与硬编码目录长度 | `check-test-quality-test.py` | `mirror.yml` (`contracts`) |
| `scripts/check-api-doc.py` | 适配器、FFI 命令数、文档锚点与协议索引一致性 | `check-api-doc-test.py` | `mirror.yml` (`contracts`) |
| `scripts/check-contracts.py` | 协议新鲜度锁与候选发布验收门禁（含云打印人工写入必验项） | `check-contracts-test.py` | `mirror.yml` (`contracts`) / `android-release.yml` |
| `scripts/check-mirror-windows-cmake.py` | Windows FFI CMake / Cargokit 打包接线 | `check-mirror-windows-cmake-test.py` | `mirror.yml` (`bindings`) |
| `scripts/summarize-test-report.py` | Flutter JSON → JUnit XML、排除生成物的分层覆盖率、CI Job Summary | `summarize-test-report-test.py` | `mirror.yml` (`contracts` + `bindings`) |

---

## 3. 待人工外部验收边界（自动化不可替代）

以下事项受真实校园账号风控、学校写接口不可逆性或物理硬件限制，**保持未验收状态**，详见 [ANDROID-RELEASE-CONTRACT.md](ANDROID-RELEASE-CONTRACT.md) 与 [MIRROR-TODO.md](MIRROR-TODO.md)：

- 物理 Android 设备性能基准（点击 < 100ms、切页 < 300ms、滚动掉帧 < 1%）与实机 TalkBack 读屏
- 校内直连 / 校外 WebVPN 真实账号全模块只读与冷恢复验收
- 图书馆预约、课程签到、CGYY 研讨室、个人文件作业与图书馆云打印上传/删除的本人显式确认写入与回查
- 签名 Release APK 覆盖升级与数据保留验证
- 认证 / 保险库 / TLS / 加密学习快照人工安全审查
