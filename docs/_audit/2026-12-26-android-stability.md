# 2026-12-26 Android 日常使用与稳定性验证

以 `56cc5ed` 为比较基线。在 Apple Silicon Mac 上使用 Flutter 3.47.0、Dart 3.13.0 和 Rust 1.99.0，采用合成数据和本机桥接。未使用学校账号，未执行学校写入。工作树仍为 `0.1.0-beta.15+25`，本轮未发布。

## 复现与回归

| 范围 | 修复前可复现的问题 | 回归检查 |
| --- | --- | --- |
| 共享刷新 | 同步监听器重入时发起两次读取，或使替换后的服务丢失结果。普通查询还可能先于已排队的手动刷新执行 | `refresh_section_test.dart` 覆盖同步重入、代次切换和刷新顺序 |
| 今天页 | 昨天的签到贴到今天的同名课，折叠后待签到入口消失。刷新失败时旧课表可能过滤掉刚收到的签到 | `today_snapshot_and_checkin_test.dart` 覆盖跨天、同名不同场、折叠、旧快照和重试。考试与空闲提示另见 `today_exam_section_test.dart` 和 `today_v2_widget_test.dart` |
| 云盘 | 目录不可用时扩大搜索范围，迟到的查询回填旧条目。系统尚在保存时又允许下载，查看器失败覆盖了保存成功的提示 | `bhpan_operation_lifecycle_test.dart` 覆盖查询范围、超时、旧结果失效、离页、系统保存和打开结果。原有传输方式与文件大小上限保持不变 |
| 通知 | 长列表首屏构建全部行，筛选及部分来源失败时操作受限，同一通知在不同来源的摘要可能混淆 | `notices_page_test.dart` 覆盖搜索末行、滚动、局部重试、键盘及详情来源 |
| 财务与余额 | 缺失的实发被应发或零替代，已打开的页面金额遮挡状态不同步，遮挡按钮缺少可触发的语义动作 | `finance_page_test.dart`、`campus_card_page_test.dart` 和 `network_account_page_test.dart` 覆盖金额缺失、筛选、偏好同步、48 dp 触控目标、语义点击和窄屏大字号 |

## 列表与显示检查

- 在 390 × 844 逻辑像素的组件测试窗口加载 100 条合成通知，等待布局稳定后统计挂载的 `DateTile`。原实现为 100 行，改动后为 8 行。搜索第 100 条、清除筛选、滚动到底均可完成，未增加来源请求。测试断言少于 25 行，给字体和视口缓存留出空间。行数无法换算成真机帧率或进程内存降幅。
- 财务页用两个月共 120 笔合成明细核对。初始显示 1–50 笔，总金额按 120 笔汇总。筛选单月后有 60 笔，分页从第一页开始。汇总及月份分组在收到新报告时重建。
- 使用项目字体检查浅色、深色和窄屏大字号。320 dp 宽、1.6 倍字号下，网络账户的免费剩余比例和总量能分行显示。工作台状态区、通知、财务、网络账户和云盘的组件截图及 Flutter 测试摘要保存在本机忽略目录 `artifacts/local/2026-12-26-android-stability/`。读屏验证仅覆盖 Flutter 语义树。

## 检查结果

| 命令 | 本次结果 |
| --- | --- |
| `bash scripts/check-mirror.sh` | 通过。Rust 格式、Clippy、分层及工作区测试通过。宿主动态库参与 Flutter 测试，静态分析无问题，1,234 项通过，0 失败，0 跳过。会话变体与 FRB 生成差异检查沿用脚本判定的同输入通过记录 |
| `python3 scripts/check-network-freeze.py` | 通过。Beta.9 基线、64 个保护文件、32 项既有授权修订均未变更 |
| `python3 scripts/check-contracts.py --candidate` | 通过。契约锁仅更新客户端组的源码和说明摘要。接口索引与架构快照已同步 |
| `flutter build apk --debug --target-platform android-arm64 --target lib/main.dart --no-pub` | 隔离副本先离线解析依赖，正常入口 Debug 构建通过。核对应用源码、启动 Activity、ARM64 的 Flutter 和 Rust 动态库。Debug 注册表包含开发依赖，未做生产签名与 Release 验证 |
| `python3 scripts/check-contracts.py --release` | 仍阻断。既有验收与候选源码、契约及版本未匹配，P0/P1 未清零，维护者审核及相应级别的验收证据不足 |

候选源码摘要为 `285d9388ded3d4d73fc887d7ce883802d2716b8a615912303e4ac8f0466278d0`，契约摘要为 `cac64ca72d673799012a7ad3d94d7965ce0af1c4fe638c4598ccffbe51fe05c1`。商定的验收范围见[发布契约](../ANDROID-RELEASE-CONTRACT.md)。

独立 Android ARM64 模拟器在加载应用前以 SIGILL 退出。本次没有设备运行结果，也未验证 Windows 构建、macOS 桌面启动、真机 TalkBack、签名覆盖升级或学校真实业务。后续验收统一跟踪于[镜像待办](../MIRROR-TODO.md)。
