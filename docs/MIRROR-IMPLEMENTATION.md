# Ginkgo · Flutter 与 Rust 实施现状

源码范围与发行版本分别记录。安装包见[发布说明](RELEASE-NOTES.md)，真实验收见[待办](MIRROR-TODO.md)。下方历史记录中的发布状态以当日为准。

## 桌面 Beta.18 · 工作台和导航（2026-12-28）

- 桌面课程卡突出当前或下一节课，只有进行中的有效课程才显示时间进度。沿用上次课表提示和独立签到入口。宽行内将作业标题和期限分列，窄行和大字号回到纵向布局。
- 桌面侧栏可用按钮、鼠标侧键、⌘[ / ⌘] 或 Alt+左右键按模块返回与前进。最多保留 32 次访问，切换账号、服务或离开桌面布局后清空。快速跳转优先列出之前的三个不同模块，支持多词搜索、方向键和翻页键。
- 作业、通知双栏可拖动分隔线，双击复位。键盘聚焦分隔线后，左右键微调、回车复位。当前页面保留用户选择的宽度，窗口缩小时优先保证正文空间。详情、历史导航和悬停动画跟随减少动态效果设置。见[桌面交互回归](_audit/2026-12-28-desktop-interactions.md)。

## 三端内置更新（2026-12-28，桌面 Beta.18 已发布，Android 尚未发布）

- Rust 共用发布选择、签名验证与续传响应判定。Flutter 保留匿名下载、进度和用户确认，启动检查按版本记录上次成功检查时间。Android 保留系统安装确认与本机证书检查。
- 桌面发布包附带独立更新工具。安装或首帧确认失败尝试恢复旧应用文件。详见[升级与回滚](UPDATES.md)。Beta.17 已发布安装包不包含本次改动。

## Beta.17 · 跨布局导航修复（2026-12-26）

- Beta.16 的 Windows 原生集成测试发现，从桌面布局切换到窄窗后，作业根页可能访问已卸载的桌面组件。共享根路由改为从当前布局获取页面构建方法，保留导航栈和已打开的详情。
- 回归覆盖在作业详情与成绩、设置间往返，再按 1280、600、1280 逻辑像素切换窗口宽度并返回作业列表。旧实现触发空值异常，修复后通过。

## Beta.17 · 离线缓存和桌面交互（2026-12-26）

- 今日课程、课表和作业合并重复的并发读取。只保留一个账号的解码结果，切换账号不删除原有磁盘记录。读盘失败、文件损坏或顶层结构异常时，局部保存会跳过，避免覆盖其他周的课表。
- 桌面工作台把课表、作业、成绩和空教室放到宽窗页头。窄窗或大字号时入口移至标题下方。右栏按可用空间展示考试、待办和常用校园服务。
- 侧栏收起时保留滑出内容和滚动位置，跳转后让选中项可见。快速跳转面板固定搜索框位置，方向键能滚到屏幕外的结果。离线状态跟随工作区提示。
- 桌面切页复用已访问的导航容器，按侧栏顺序决定动效方向。收起侧栏时共享页头在 macOS 横向避让窗口按钮。减少动态效果时直接切换。验证记录见[桌面交互与缓存对照](_audit/2026-12-26-desktop-ui-cache.md)。

## Beta.17 · 本机性能（2026-12-26）

- 云打印预览在页面退出动画结束后移除不再使用的解码图像，保留仍在显示的同一图像。借阅列表只在会话中缓存重新进入时会用到的第一页。
- 同一账号、同一文件的本地偏好读取可合并。写入和删除会隔开前后读取。仅读取或删除空记录不创建 `ginkgo_local` 目录。
- Rust 本机待办共享同一文件未完成的读取、解析和排序。写事务仍持锁完成校验与原子替换。并发读取更快，5,000 条的单次读取和压力进程峰值内存略有增加。
- 启动时显示偏好和离线提示共用在途的应用目录查询。保留原有版本门禁行为，补测阻断后重试放行。无窗口测试中首帧耗时和登录页常驻内存基本持平，完整桌面启动仍待验证。
- [macOS 性能对照与测试条件](_audit/2026-12-26-macos-performance.md)记录了首帧、进程内存、文件读写和并发结果。

## Beta.17 · 日常使用与稳定性（2026-12-26）

- 今天页只把同一校历日、规范化全名和开始时间均唯一匹配的签到贴到可见课程上。折叠课表仍能处理待签到项。课表读失败时保留原成功快照，不用旧课表过滤新签到。重试时保留更新提示。
- 校园通知按滚动位置创建列表行，搜索范围仍覆盖已读入的全部通知。筛选后可单独重试失败的来源，详情保留来源及旧数据提示。
- 云盘限定目录搜索时要求有可用目录，过期的搜索不能覆盖新结果。下载等到系统保存结束才释放操作入口，文件已保存但查看器打开失败时分别提示。
- 财务收入按月汇总，明细每页最多 50 笔，翻页不改变汇总范围。缺失的实发、应发或税额分别标记。财务、校园卡、网络账户同步金额遮挡偏好，支持读屏操作。大字号下流量比例和总量可分行显示。
- 共享读取组件在通知页面前登记进行中的读取，避免同步回调重复查询或覆盖待执行的手动刷新。切换服务后，旧请求和旧超时均不能影响新结果。验证范围见[离线回归与 Android 构建记录](_audit/2026-12-26-android-stability.md)。

## Beta.15 · 校园通知与课外锻炼（2026-12-23）

- 更多页保留五个主标签，按日常、学业、空间、校园、资讯筛选。搜索覆盖全部服务，返回全部视图可继续编辑常用服务。
- 校园通知按来源独立刷新、失败重试，合并按发布日期排序。选中来源后只显示该来源的读取状态和结果。移动工作台预览近 30 天最多两条关键词命中的通知。没有后台轮询或系统推送。
- 阳光打卡与 TD 共用本人统计查询。学期合计列明三项来源，本周进度仅在次数和有效上限齐全时展示。仅按需读取，查询前复用校园应用激活，无教室查询、照片上传或原生写入。详见[接口证据与 macOS 本人只读实测](_audit/2026-12-23-exercise-and-notices.md)。

## Beta.15 · 工作台与个人待办（2026-12-23）

- 今天页和待办页先列今天尚未截止的事项，再列最近逾期、后续及无截止事项。工作台只预览三条，已展示的关联作业不重复占位。回到工作台时，编辑前发起的在途读取不会代替新读取。考试刷新失败保留最近成功快照，未知作业范围明确提示。
- 待办页每组超过 50 项时显示本地翻页控件，按 ID 跳转时自动选页。编辑页可选今天内、明天内或指定时间。只改标题保留原时区和小数秒，保存按钮随键盘上移。提醒更新与本机保存分开处理。
- Rust 读取空账号目录不再建目录，读写不再复制整份待办列表。无变化的命令不迁移 v1 文件。返回前在锁外缓存排序键。带中文备注的非标准作业时间归入待确认。
- 见[合成回归与本机读取耗时](./_audit/2026-12-23-today-and-tasks.md)。未修改学校协议、认证、数据文件格式或学校写入操作。

## Beta.14 代码变更

2026-12-22 工作树性能与交互动效修订

- 共享 Flutter 界面使用 Cupertino 轻动效。卡片和按钮按下用 80 ms，松开用 270 ms 回弹。同帧快点仍有反馈，操作不等待动画。移动端标签切换用 280 ms，旧页移动四分之一屏以内，新页覆盖其上。桌面只挂载已访问页面，切换内容用 260 ms，初次打开不额外淡入。课表切周及工作台分区内容到达时短距离上移，同一分区刷新不重播。系统或应用开启减少动态效果时跳过这些过渡。
- 启动进度线和加载银杏叶只播放一轮，等待状态和文字继续保留。底部弹层拖动只更新位移，未达关闭条件时平滑归位。保留原导航栈、无障碍焦点规则和 Android 返回行为。
- 离线快照将同账号连续、尚未开始的保存合并为一次原子替换，内容未改变则省略写入。读取、清理、跨账号操作会切开批次。相同账号、查询条件及失败标记的并发读取共享只读结果。工作台在一次构建中复用相同截止时间的判定，不跨分钟或账号缓存时间结论。
- 本地选取的云盘、云打印和作业文件在读取至上传接口返回期间共用前台缓冲额度。总计 32 MiB 以内可并行，超过 32 MiB 的合法单文件独占。冲突时提示稍后再试，无排队补发。额度仅覆盖本次上传的文件正文，不包含平台文件选择器、先前已下载内容、FRB 或原生网络缓冲。原生适配器对至少 1 MiB 的文件按 256 KiB 顺序交给 Rust，等待上一块完成后再读下一块。小文件和演示服务仍走原有字节接口。
- 云盘、云打印、作业的原生文件缓冲只允许匹配账号消费一次。长度、修改时间、在途页面状态及分块顺序校验失败会释放缓冲。云盘和打印组装表单时复用文件缓冲，保持表单内容与原有上传命令。Rust 仍需要完整的一份文件，图片转 PDF 等转换可能需要额外内存。
- 云盘目录、搜索和收到的分享超过 8 行时按可见范围构建。输入区独立挂载，滚动不清空未提交的内容。按当前目录快照、排序方式和筛选词复用可见列表，目录更新时重新计算。此优化不改变学校返回的条目数。
- 桌面恢复到作业等已保存的页面时按需创建「今天」。系统发出内存压力通知后，工作区释放可重新读取的会话快照，并在此前的离线读写结束后释放解码缓存。保留页面、表单草稿、待核实保护和磁盘记录。移动标签切换复用页边渐变，逐帧更新位移与透明度。已访问标签复用页面构建组件，标签构建函数或控制器替换时刷新，页面自身仍响应主题等依赖变化。
- 桌面侧栏按行挂载可见入口和邻近一行。折叠时保留当前选中项，收起中的其他入口立即停止响应点击与焦点。

2026-12-22 工作树日常体验修订

- 工作台在上课期间显示下一节的开始时间、地点和课程名。时间重叠时直接标出冲突。展开完整课程、课表过期或时间无法确认时，不重复展示预告。
- 工作台、作业列表与详情在可见时按北京时间的整分钟或更早的作业截止时刻更新。切回页面或回到前台时重新核对时间。截止归类仍使用学校规则端口，页面计时不发起作业查询，工作台保留原有跨天和过期课表恢复逻辑。
- 作业日期精确到秒时保留非零秒数，零点截止显示原时间。只有日期的条目在最后一小时显示剩余分钟。关键词在其他状态中有匹配时，可以保留关键词查看全部匹配项，仍遵循隐藏课程和助教课程开关。
- 合成回归见 `homework_daily_test.dart`、`today_upcoming_test.dart`。不改变作业提交、签到、提醒排程或网络认证行为。

2026-12-21 工作树稳定性修订

- 显式退出时，应用在清空工作区前取得账号，按账号清理出分摘要和未读提示。今日课程、课表、作业、成绩和四类个人查询页在收到结果时检查缓存是否已失效。清理后返回的学期列表不会再触发成绩查询。清除查询缓存同时清空 Android 课表小组件。
- 云盘本地文件上传先确认文件数和目标目录，整批沿用该目录。云打印延迟到确认后逐个读取本地文件。两者在读取前后检查文件长度和可用的修改时间，发现变化或读取失败时不发送该文件。单文件仍通过原有字节接口提交。
- 云盘和云打印的删除请求在发送中或结果待核实时拦截重复操作。仅当结果返回后发起的成功查询再次列出同一条目时，才允许用户重新确认删除。真实账号在发送前独占创建本机标记，存储失败时不发送。标记跨进程重启和账号重新绑定保留，首次恢复列表不自动解除保护。后续成功回查只允许手动重新确认。演示服务保持内存隔离。
- 云盘转云打印复用内存字节，避免对同一个文件再执行一次流切片和整块复制。本地文件的单文件字节桥接仍保留。
- 回归见 `delete_journal_test.dart`、`transfer_pressure_test.dart`、`local_snapshot_lifecycle_test.dart`、`campus_card_page_test.dart`、`grades_term_recovery_test.dart`、`bhpan_write_safety_test.dart` 与 `file_transfer_stability_test.dart`。本次不修改学校协议、认证链或桥接绑定，合成测试不代表真实业务已验收。

2026-12-18 工作树（零冻结文件改动）：在不修改 `docs/network-freeze.json` 任何冻结文件的前提下，完成 **北航云盘（`bhpan.buaa.edu.cn`，AnyShare `7.0.6.3`）一期全栈实网接入、仿真后端与 Cupertino UI 闭环**。
- **匿名实网探测与协议定界**：实网核验 `bhpan.buaa.edu.cn` 为 AnyShare `7.0.6.3`（`20250526`）、CAS 2.0 `BHMoudle` 无双因素/验证码，确认已部署与 404 微服务边界，并从官方 Web 前端包（`main.2582f47f.chunk.js`）核实单文件 `osbeginupload(reqmethod: "POST")` + `multipart/form-data` 上传形态、`ondup=1` 冲突拒绝参数与微秒级 `client_mtime` / 8 位小写十六进制 CRC32 格式。
- **Rust 领域 / 上游 / 核心 / FFI 桥接**：落地 `ginkgo_domain`（`features/bhpan.rs`、`ports/bhpan.rs`）、`ginkgo_core`（`application/bhpan.rs`）、`ginkgo_upstream`（`codecs/bhpan.rs`、`adapters/bhpan_http.rs` 零冻结 `GET`/`POST` 实现：隔离 Direct CAS → AnyShare OAuth2、匿名收件分享 `Set-Cookie: link_token:<id>` 提取与权限探测、分页 `sub_objects`、全盘搜索、秒传 `predupload`/`dupload`、单文件 `POST multipart` 上传与裸对象安全下载、`services/bhpan_service.rs` 与 `module_state.rs` 代次隔离 Token 清理）及 `ginkgo_flutter_bridge`（`api/live/bhpan.rs` 14 个账号绑定类型化命令、独立单飞写锁 `BHPAN_WRITE` 与 FRB 生成绑定），并补齐 `fixtures/bhpan/` 合成契约样例。
- **Flutter 应用 / 基础设施 / UI**：落地 `application/bhpan.dart`、`infrastructure/native_bhpan.dart`（接入 `NativeMirrorService` 与 `ServiceEndpointId.bhpan` 健康追踪，通过 `studentServiceUrl('official-bhpan')` 零硬编码获取分享主机）、`infrastructure/{demo_bhpan_seed,demo_bhpan}.dart` 及 `features/bhpan/`（多库浏览、实时配额条、面包屑/筛选排序、全盘/当前目录检索、收件分享解析另存、文件增删改移复、上传进度/取消/待核实横幅与云打印直印联动），同步完成全站 UI 一致性与交互多轮闭环审计修复。当前已完成离线 Rust/Flutter 全量合成回归与门禁校验；真实校园账号读写验收仍待真机执行，>100 MiB 分片 `PUT` 与我的分享改删留作二期（需显式窄范围传输解冻），Android 正式发布 readiness 保持 `blocked`。

2026-12-17 工作树（零冻结文件改动）：在不修改 `docs/network-freeze.json` 任何冻结文件的前提下，完成 **图书馆云打印（`print.lib.buaa.edu.cn`）** 全栈分层接入。
- **Rust 领域 / 上游 / 核心 / FFI 桥接**：新增 `ginkgo_domain`（`features/cloud_print.rs`、`ports/cloud_print.rs`）、`ginkgo_upstream`（`codecs/cloud_print.rs` 含零依赖纯 Rust JPEG→单页 PDF 1.4 封装、`adapters/cloud_print_http.rs` 复用冻结 `HttpTransport` 与隔离内存打印站 Cookie 会话、`services/cloud_print_service.rs` 与 `services/module_state.rs` 隔离状态清理）、`ginkgo_core`（`application/cloud_print.rs`）及 `ginkgo_flutter_bridge`（`api/live/cloud_print.rs` 5 个账号绑定类型化命令，上传与队列读独立排他避免慢查询阻塞上传），并同步 `fixtures/cloud_print/` 合成契约样例与 FRB 绑定。
- **Flutter 应用 / 基础设施 / UI**：新增 `application/cloud_print.dart`、`infrastructure/{native,demo}_cloud_print.dart`、`PlatformActions.cloudPrintFilesPicker`、`features/cloud_print/`（多文件选择与格式校验、打印参数配置、JPEG 转 PDF 开关、上传/删除二次确认、逐页 PNG 缩放预览、打印点分组状态与官网入口降级），并登记于 `workspace_catalog.dart`、`service_search.dart` 与 `LibraryPage` 快捷入口；严禁接入充值或资金接口，文件字节与预览图仅内存不落盘。当前仅完成匿名静态/协议核验、Rust/Flutter 离线合成回归、全量门禁与正常入口 Android ARM64 Debug APK 构建；真实校园账号读写与真机验收仍待执行，Android 正式发布 readiness 保持 `blocked`。

## Beta.13 及更早记录

2026-12-13 发布更新（Beta.13：`0.1.0-beta.13+23`，`android-v0.1.0-beta.13` / `desktop-v0.1.0-beta.13`）：

- 以下 2026-12-11 至 2026-12-13 的图书馆扫码、Rust Edition 2024 与会话栈加固、并发无感续期合流、课表离线缓存去重、自建课程按学期绑定与损坏保护、跨页作业共享同步、离线连接状态条及单 ABI Android 打包收窄已随 **Beta.13** 三端同步公开，并同步完成 CI/CD 缓存/并行桌面流水线优化与历史集成测试修复。
- 本轮已在 Android 模拟器（`Medium_Phone_API_37.0`）、macOS（Universal DMG 深度签名与隔离冷启动冒烟）及 Parallels Windows 11 VM（路径检查、集成测试、Release 构建与 Inno Setup 静默安装/卸载往返）实测通过；物理真机、真实校园账号与写入验收仍未执行，正式验收状态保持 `blocked`，详见 [Beta.13 发布审计](_audit/2026-12-13-beta13-publication.md)。

2026-12-13 课表与工作台改进（已随 Beta.13 公开）

- 课表默认周和指定周共用同一份离线记录，兼容旧缓存。新增或重新保存的自建课程只在对应学期展示，旧版无学期记录保留原行为。写入失败保留草稿，读到损坏数据时暂停写入。编辑器在读取前防止重复打开，退场动画结束后释放输入控制器。
- 今天页隐藏时暂停计时，返回时按需补读跨日数据。今天与作业页按工作区和服务实例共用作业快照与刷新队列，保留各页独立的筛选条件。离线横幅根据实际操作显示重试连接或重新登录。课表工具栏按可用栏宽排列，主界面保持 Cupertino 样式与默认字号。
- 仅在显式指定 Android ARM64、未分 ABI 构建且未禁用 ABI 过滤时收窄原生库筛选。构建产物、真机和真实校园账号仍待验证。详见[工作台回归与性能记录](_audit/2026-12-13-cupertino-workspace.md)。

2026-12-13 工作树（未发布，零冻结文件改动）：在保持 Beta.9 网络冻结清单与 `docs/network-freeze.json` 零改动的前提下，完成第二阶段 Rust 深度解耦与 Flutter 大文件拆分。
- **Rust 并发无感续期合流、Core 收口与 Bridge 按域拆分**：`ginkgo_upstream` 在非冻结 `services/module_state.rs` 新增有界 `SilentLoginLedger`（64 条上限 + `InFlightSilentLoginGuard`）与 `silent_login_gate`，在 `services/recovery.rs` 实现 `TrackedOwner::reconcile` 与 `SchoolClient::recover_silent_login`，并发调用共享单次同会话无感续期并在退出、换账号、换线或 `A -> B -> A` 场景严格闭失败；`ginkgo_core/src/application/` 将薄转发文件收口为 `academic.rs`、`campus.rs`、`library.rs`、`learning.rs`、`session.rs`（保留全部核心逻辑模块与 `Workspace<U>` 命令签名）；`ginkgo_flutter_bridge/src/api/live.rs` 精简为会话与公共 DTO 入口，对外公开 18 个 `api/live/<domain>.rs` 域子模块并重新生成对应的 `flutter/lib/src/rust/api/live/*.dart` 绑定及 Dart 导入。
- **Flutter 会话壳与扫码弹窗拆分**：`flutter/lib/main.dart` 瘦身为薄入口与基础设施装配，根会话生命周期状态机与壳层连接拆出至 `flutter/lib/app/ginkgo_session_controller.dart`（`GinkgoSessionController`）与 `flutter/lib/app/ginkgo_session_shell.dart`（`GinkgoSessionShell`）；`flutter/lib/features/library/library_scan_sheet.dart` 的纯展示组件拆出至 `flutter/lib/features/library/library_scan_widgets.dart`，保留原有预约同步与单次写入回查边界。本次同样仅覆盖离线与宿主自动化基线及 Android NDK Rust 交叉 Clippy，不含真实校园账号、真机运行、学校写入或 Windows 主机验收，Android 正式发布 readiness 仍为 `blocked`。

2026-12-11 工作树（未发布）：在用户明确授权（“同意全部解冻，开始操作”）下完成全仓 Rust / Flutter 架构解耦、网络与会话缺陷加固及 Edition 2024 升级；既有未提交的图书馆扫码能力保持不变，Beta.9 网络冻结基线与 `rust/Cargo.lock` 未改动。
- **Rust 工作区与核心/上游解耦**：升级至 Edition 2024 / `resolver = "3"`、统一 `[workspace.dependencies]` 与 `[workspace.lints]`，新增 `rust/clippy.toml` 与 `rust/rustfmt.toml`，release 启用 `strip = "symbols"`，`ginkgo_flutter_bridge` 收敛为 `cdylib`/`rlib`；`ginkgo_domain` 将 7 项读取结果统一至 `ReadSnapshot<T>` 并抽离 `foundation/qr.rs` 与 `features/cgyy.rs` 取消规则；`ginkgo_core` 引入无 `tokio` 依赖的异步 `CgyyPendingStore` 端口、强类型 `CgyyEnvelope`/`TaskCommand` 并加固 `tasks_store.rs`（路径/大小/符号链接校验与 Windows 句柄释放）。冻结网络核心完成 3 项 P0（三级锁序消 ABBA、冷热退出与凭据库串行化防竞态、全链路可信 `buaa.edu.cn` 重定向白名单）与 8 项 P1 加固（全路径登录/恢复代次校验与回滚、冷恢复清理、WebVPN 跳转规范化、验证码免 60s 冷却、短探针失败 TTL 与时钟回拨容错、RFC 6265 CookieJar 加固与 `cookie_date`/`cookie_domain` 抽离、Vault 与 `CredentialVault.kt` 错误透传、HTTP/Transport/CAS 加固），并将 11 项业务运行态从 `SchoolClient` 抽离至非冻结 `services/module_state.rs`。非冻结层抽离 `PublicClient<T>` / `PublicService`（共享 `SharedReqwestTransport`）、`services/recovery.rs`（`TrackedOwner`）、`adapters/{gateway,redirect_chain,headers,spoc_auth}.rs`、`codecs/{html,json}.rs` 与 `api/dto_mappers.rs`，拆分原 `schedule_service`、`cgyy_booking_service`、`network_account` 与 `api/live/utilities.rs`，并将契约路由移入 `tests/contracts/router.rs`。
- **Flutter 审计与生命周期收敛**：在 `flutter/analysis_options.yaml` 启用 `cancel_subscriptions`、`close_sinks`、`literal_only_boolean_expressions`；修复 `GinkgoRoot` 迟到会话恢复竞态与无关重建、分离课表/成绩页账号代次与请求序号、将 CGYY 草稿从全局静态表迁至网关作用域 `SessionMemoryCache`、消除 `native_learning` 强解包并收紧 `reconcileHomeworkFile` 时限、修复 `OfflineCacheStore`/`LocalFeatureFileStore` 与 Windows 路径/原子替换边界、修复 `ServiceHealthTracker` 构帧期通知及事件回调 `.of(context)` 误用；新增 `SafeChangeNotifier`、`SerialTaskQueue`/`KeyedSerialTaskQueue`、`infrastructure/atomic_file.dart`、`infrastructure/native_platform_actions.dart`、`shared/currency_format.dart`、`widgets/sensitive_balance_chrome.dart` 及登录/设置子分区拆分，全部非生成 Dart 文件保持 600 行上限内。
- **验证与未覆盖边界**：完整冻结文件修订清单、macOS 宿主端到端门禁及 Android NDK（`aarch64-linux-android`）Rust 交叉 Clippy 证据见 [2026-12-11 审计记录](_audit/2026-12-11-rust-flutter-decoupling-and-network-hardening.md)。本次未执行真实校园账号、真机/模拟器运行、学校上游写入或原生 Windows 主机 MSVC 构建，Android 正式发布 readiness 仍为 `blocked`。

2026-11-23 发布更新（Beta.11）：完成会话恢复与换线、即时退出与无损重登、记住密码回填、Android 全站下拉刷新与滚动防抖、冷启动并发合流、本人借阅 WebVPN 重定向解包、实时接口可用性看板及课程签到码链路更新。
- **课程签到码与状态回查**：`ginkgo_domain` 内置零依赖 QR 矩阵编码与 `CheckInQrTicket`（原始 URL 不跨 FFI），在课前 10 分钟至下课窗口内按需获取实时签到码，支持自动刷新、前后台感知暂停/重验、Android `MediaStore` 单张覆写保存（`Pictures/Ginkgo/ginkgo_checkin_qr.png`）与只读状态回查。
- **会话体验、全站滚动、冷启动合流与实时接口看板修复**：显式退出登录立即切回登录页并持久化退出标记，不再受慢速读锁阻塞；同时新增无损「重新登录（保留已记住密码）」通路（`SessionReauthScope`），会话过期时从首页状态栏、实时接口看板或设置页均可一键回填已存凭据重登而不清空 Keystore。新增系统保险库凭据只读回填（`SavedCredentialGateway`）、`rememberPassword` 持久化与 `CredentialVault.kt` 密钥自愈。全站 `CupertinoApp` 注入 `GinkgoScrollBehavior`，修复 Android 全部 18 个页面 `CupertinoSliverRefreshControl` 因默认 `ClampingScrollPhysics` 无法下拉刷新的系统级缺陷，并移除首页、成绩页、研究生教务页的 `SliverLayoutBuilder` 逐像素布局重算。修复 `ReminderController` 关闭签到/作业开关后仍后台轮询的问题；为冷启动并发 `today` / `schedule` / `homework` 读取增加 Dart + Rust 双层 Singleflight 合流；修复图书馆「本人借阅」在 WebVPN 下未解包 302 `Location` 导致首跳失败及网关未自愈的问题；确认本科生门户后不再将 BYXT 故障误降级到 GSMIS；收紧 `UpdateGate` 国内网络冷启动超时上限至 `1.8s`。详见 [本轮修复记录](_audit/2026-11-23-session-scroll-and-health-repair.md)。

会话恢复候选（未发布）：Android 登录后的设置换线与退出分离。目标路线用已有 Cookie 验证同一账号才采用；目标未授权时保留原会话，不后台提交密码。Automatic 冷启动仅在原路线不可达时考虑另一条已有会话。今天页和设置显示最近验证的路线，不宣称实时联网。签到和预约在读取失败时区分旧结果与确认空；提交后的重试只读状态。此次没有真实账号测试，不改变 24 小时冷恢复上限，也不修改冻结清单。

本次候选验证：合成上游测试覆盖双方向恢复、并发换线/退出、写盘取消、当前 WebVPN 的签到与图书馆认证拒绝；Flutter widget 测试覆盖换线失败保留选择与签到回查不重发。Rust 严格 Clippy 和 Flutter analyze 通过。完整镜像门禁因认证实现与冻结基线不同而阻断，未调整保护规则；正常入口 Android Debug 构建因 Gradle 9.4.1 分发下载超时未产出新 APK。

2026-11-05 交接收尾：启动更新编排与提示导航分层，维护页外壳转为共享组件；维护自检使用最小公开统计端口。提醒控制器账号不可变，切换时由 scope 销毁旧实例，移除无意义的自身账号比较。学校网络、认证与超时行为保持冻结；工具生成的架构与覆盖边界见 [工程架构](architecture/README.md)。 变更动机、静态审图结论与验证边界见 [交接审计](_audit/2026-11-05-engineering-handoff.md)。


2026-11-05 工作树：将纯学校时间解析与 shared 格式化分离，本机待办直接依赖 application 时间值工具，解除 application/shared 循环；保留解析实现和全部调用者行为，见 [本轮审计](_audit/2026-11-05-time-value-boundary.md)。尚未发布。

2026-11-05 工作树：研讨室共享值类型从页面目录分离到 application，网关和三个 native/demo/DTO 适配文件消除对 features 的反向依赖；订单文案、摘要和地点拼接留在功能展示扩展。新增双层依赖门禁及路径变体自测，详见 [边界审计](_audit/2026-11-05-cgyy-contract-boundary.md)。不改变学校读写协议或网络冻结行为，尚未发布。

2026-11-05 工作树：官网外链已拆分为 application 的 `ExternalLinkLauncher` 端口、shared 的纯 HTTPS/凭据校验、platform 的系统浏览器适配，以及 widgets 的作用域与失败弹窗。`ginkgoApp` 在导航器上方统一注入，页面不再借共享函数隐式创建系统适配器；缺失端口明确失败。共享平台导入例外清空，门禁自测阻止旧依赖回流。验证与边界见 [本轮记录](_audit/2026-11-05-external-link-boundary.md)。该变化尚未发布。

2026-11-04 发布更新：以下 Beta.9 之后的 UI、后台提醒、恢复提示与非认证生命周期修复已随 Beta.10（build 20）公开。用户明确要求真实账号测试暂停期间手动发布，正式验收不冒充通过；本人借阅认证仍为已知问题。最终公开链见[发布记录](_audit/2026-11-04-beta10-publication.md)。下方日期过程中的“未发布”保留当时含义。

2026-11-04 Beta.10 候选复核：共享按压/取消/减少动态效果、学业总览与课程/通知详情层级、图书馆入口和大字号布局进一步统一；修正博雅、CGYY 订单详情和门锁页在服务替换后的旧响应隔离。完整本地门禁、全目录四模式合成视觉、设备导航及后台回归通过；物理设备与真实业务证据仍独立验收。本人借阅只修正误导性重登提示和诊断代码，用户报告的读者认证失败仍未解决。全量范围、离线/模拟器证据及发包阻断统一见 [本轮审计](_audit/2026-11-04-beta10-code-and-visual.md)。该轮候选已按后续用户指令随 Beta.10 发布，公开结果以上节为准。


更新：2026-11-03。公开基线为 Android Beta.9 / Windows Alpha.6；以下“工作树”不代表已发布。学校协议以 [API](API.md) 为准，未完成事项只维护在 [TODO](MIRROR-TODO.md)。

## Beta.10 过程记录（Beta.9 之后）

工程债首批：课程范围状态不再直接做文件 IO；`CourseVisibilityFileStore` 由工作区/后台组合入口注入，保留账号摘要文件名、digest 列表及原子替换。恢复失败或对象销毁后的排队修改禁止写盘。提醒平台共享一个容错串行入口，入队即复制计划和分组，调用方后续修改不改变排程。过程与验证见[文档及工程债记录](_audit/2026-11-03-docs-and-engineering-debt.md)。

2026-11-03 工作树：按用户具体授权增加 Android JobScheduler 周期后台提醒发现、重启重排与可观察状态；冷启动存储/恢复暂时错误保留为重试，不冒充退出。后台 Cookie 副本没有密码、不改前台持久会话，CAS/验证码/HTTP 保持 Beta.9 冻结。分组失败保留旧计划、账号/代次拒绝迟到结果；周期任务不是实时常驻。实现、局部解冻与实际验证见[本轮记录](_audit/2026-11-03-background-reminders-and-recovery.md)。尚未发布。

2026-11-03 用户后续确认 Beta.9 登录成功，并要求冻结网络部分。该次 Beta.8 WebVPN/验证码登录阻断已关闭，共享网络与认证链以 Beta.9 `c4afc0c3` 冻结；[冻结规则](NETWORK-FREEZE.md) 和本地/CI 文件哈希门禁禁止未经具体授权的修改。此现场结果不外推到冷恢复、其他路线和全模块验收，也不改变总体 readiness。以下发布时的“待现场结果”属于历史时点。

## Beta.9 发布及此前过程

本节保留各轮记录的当时状态；其中“未发布”“登录待验证”不是当前结论，最终发布与用户反馈以上节及 Beta.9 审计为准。

2026-11-03 发布收尾：下述认证调整已随 Beta.9（build 19）公开，PR #4 已合并；远端 Mirror、macOS、iOS 检查通过，含严格登录/冷恢复转录与 22/22 已知错误变体检出。下方同日过程记录中的“未执行/未发布”保留其当时含义，不代表最终发布状态。最终证据见 [Beta.9 发布审计](_audit/2026-11-03-beta9-publication.md)；真实登录阻断仍待用户现场结果，readiness 保持 blocked。

2026-11-03 Beta.8 发布后，用户明确指定认证主链统一采用固定 UBAA `e8a397fc`：验证码作答前在原路线 GET `/login`，优先保留传入 execution；密码固定 POST `/login`，不采纳页面 action；到期确认使用当前请求 URL 去 query；UC 激活最终落地页不替代 status 身份校验。已撤销临时 Safari/连接头回退，保持参考默认配置；先前猜测性 HTTP/2 增补也已撤回。安全重定向、严格 Cookie 隔离、有效身份/账号匹配及密码不自动重发保持不变，未复制额外直连密码事务。对应转录与回归只修改源码，未改独立 UBAA 捕获；按用户要求未执行测试、构建或学校请求，修改未发布，不宣称现场原因已锁定或真实故障已消失。差异及证据缺口见[源码审计](_audit/2026-11-03-webvpn-captcha-source-comparison.md)；真实登录阻断保留于唯一 TODO。

同轮继续移除认证控制流差异：初始 3xx 不消费其 Location，直接激活 UC；CAS 提交链先消费跳转、处理一次到期提示，再检测最终错误，其他非 200 不额外拦截 UC；UC 导航不扫描 CAS 错误查询；提交失败不自动转换成新验证码挑战。Cookie 按 UBAA 插入/轮换顺序发送，不按路径长度重排。用户随后要求收尾发包，版本准备为 Beta.9（build 19）；构建、公开结果及本轮未执行的检查分开记在发布审计中，不复用 Beta.8 的通过记录。

2026-11-03 当前工作树补充：恢复今天页签到显式读取，首屏/服务替换/本机计时不发签到请求；修复日期条大字高度与窄屏 48dp 触控边界。扩展原 Ktor 工厂实际对照后补齐认证、成绩和空教室协商头/表单字符集；通用安全 GET 跳转只继承 UA/Accept/Accept-Language。历史问题矩阵与原测试时钟失败的边界见 [本轮复核](_audit/2026-11-03-beta-regression-coverage.md)。这些工作树修改未发布，前一 network-candidate 产物不包含本轮新增修复。

2026-11-03 网络继续收敛：原 UBAA 工厂、Cookie 存储与 Android OkHttp/CIO 引擎在 JVM 本机执行，补真实 socket 请求 golden、超时/取消/大小限制和丢失响应 POST 单次提交检查；修复不匹配 Domain 被发回、请求耗时提前消耗 Cookie Max-Age。Automatic 业务 GET 可在目标 UC 确认同一账号后迁移并保存实际路线，失败不补交密码、不丢原身份；目标没有有效会话时仍需用户显式 WebVPN 登录。非空签到增加双实现五字段比较。证据、明确保留的 Cookie 路径差异与本轮检查见[网络修复记录](_audit/2026-11-03-network-transport-and-routing.md)。工作树变更未发布。

2026-11-03 继续补完整 SchoolClient 生命周期的离线回归：登录后并发读取非空课表/考试、签到课程和图书馆场馆，保存模块 Cookie，销毁客户端后按启动顺序设置偏好、恢复并再次读取；覆盖四类路线选择与记住/不记住密码，以及单模块 503/网络中断隔离。故障注入另确认并修复“UC 有效但可选密码读取失败阻断恢复”，旧实现实际失败。执行结果、候选构建和保留边界见[生命周期记录](_audit/2026-11-03-session-lifecycle-candidate.md)。

2026-11-03 按 Beta.3 与 UBAA 源码修正认证：完整跟随 CAS 服务跳转，表单/验证码/会话快照绑定实际路线，网关事务独立选路，业务认证失败先复核 UC，冷启动不轮流试多个保存账号；本科探测/课表查询失败仍可读取 GSMIS。随后获授权运行离线合成回归，修正编译错误、表单和图书馆请求头差异，并收紧未知 UC 响应处理。范围、旧 Automatic 快照兼容边界、保留差异及未覆盖项见[离线审计](_audit/2026-11-03-offline-session-parity-and-agent-review.md)。未使用真实凭据、学校请求、应用或模拟器；不能证明真实故障消失或已发布。

同日补实际 UBAA 固定源码/原客户端构造函数的离线执行，采集直连与 WebVPN 的学期、签到读取、图书馆场馆请求；按执行结果对齐 Accept 和 WebVPN 空路径，保留修正前后 JSON。独立参考请求固化为普通 Rust 门禁的 golden，新增两项旧错误变异检查；完整镜像门禁通过。范围和保留差异见[可执行参考审计](_audit/2026-11-03-ubaa-executable-reference.md)，这些有限场景不构成全协议或设备验收。

2026-11-03 非登录修复：空教室服务替换清除旧查询并隔离日期/查询迟到响应；本机设置重读等待保存且不覆盖新选择；学习快照确认/保存/错误恢复绑定原 gateway；通知权限读取与请求按代次隔离。修复和分层验证见 [非登录生命周期回归](_audit/2026-11-03-non-auth-lifecycle-repair.md)。该轮修改尚未发布；随后用户授权静态认证对齐，真实登录仍暂停。

2026-11-03 工作树补空教室激活失败与策略分类，成绩首读失败仍可切学期、切换等待明确旧数据归属。公开六组真实匿名查询已解析成功，受保护账号与本人写入继续未验收；[当前复核](_audit/2026-11-03-protocol-and-release-review.md)。

更新：2026-11-02。功能与本地接口统一索引见 [功能和接口协议](FEATURES-AND-PROTOCOLS.md)，全代码接口总览与逐层清单见 [接口索引](INTERFACE-INDEX.md)。本页描述工作树；公开 APK 的内容以对应发布记录为准。模块差距只维护在 [功能对照](MIRROR-PARITY.md)，未完成事项只维护在 [待办](MIRROR-TODO.md)，过程与历次测试见 [历史证据索引](archive/mirror/README.md)。

2026-11-02 工作树正在修复认证与路线回归，状态与验证见 [修复记录](_audit/2026-11-02-backend-repair.md)。登录页提供自动/直连/WebVPN 选择；设置页经独立能力端口提供网关验证码读取/刷新/单次作答，要求账号与挑战 ID 匹配；Android 会话 Cookie 使用独立 Keystore 密钥加密并在冷启动后向 UC 验证再恢复；固定 24 小时期限不因读取或 Cookie 轮换延长，UC 暂不可用不发布缓存身份。登录与网关验证码过期/刷新失败可显式 GET 更新，旧答案不可重发；路线操作检查类型化失败，密码明确拒绝有本地退避。未发布、未完成 Android 设备、真实账号验收及敏感存储人工审查。

图书馆根页在服务实例变化时销毁旧 `LibraryController`，从空快照重新读取新服务，避免保留旧账号数据或继续调用旧 service；预约操作确认弹窗捕获原控制器，弹窗期间替换服务后确认不会提交。`library_service_replacement_test.dart` 覆盖旧快照清除、新服务读取、旧响应隔离和确认撤销，两条回归均在修复前失败、修复后通过；图书馆与写操作相关的 18 项定向测试通过。该改动未执行真实学校写入，也未完成 Android 设备验收。

座位预约和签到确认已绑定服务与查询代次，确认后刷新或更换上下文即撤销提交资格；签到重查当前时间并禁止旧快照提交。座位写后回查异常会释放忙状态并显示核实失败，迟到结果不更新替换后的页面。合成回归及未覆盖边界见 [修复记录](_audit/2026-11-02-backend-repair.md)，尚未真实设备或学校写入验收。

预约操作确认也已绑定预约读取代次，已销毁控制器禁止新写入；已开始的提交仍保留原回查。共享确认框阻止重复关闭，签到复用同一实现。共享列表在窄屏或大字号下将核对时间等附加信息换到副标题下方；已完成组件合成渲染与布局回归，尚不能视为全页面设备视觉验收。

认证错误当前按 API 修订 116：CAS 提交链结束后检查明确错误和 401，非成功状态不自行替代 UC status；UC 导航不复用 CAS 错误解析。只有明确凭据文案保留凭据错误类型，未知失败不删除已保存密码，后台冷却和单次提交不变。此前“提交后的验证码响应自动转新挑战”已撤销；用户下一次登录重新 GET。历史真实请求仅定位到 POST 401 的边界不变，具体正文未保留，不反推本次原因。

CAS 错误解析按固定 UBAA 对照补齐 `p.errors`，已知错误/提示区域跳过空占位，避免明确拒绝被忽略后继续 UC。新增显式宿主 `auth_stage_probe`，默认匿名、可选单次提交，输出固定元数据与关键词标签；当前表单字段/值多重集合与 UBAA 一致仍返回 401，根因待确认，不计作 Android 成功验收。

密码到期确认当前按固定 UBAA：取当前请求 URL 去 query，忽略提示页 action，校验 CAS 安全目标后只提交新 execution 和确认事件一次；原先保留 action/service/query 的策略已撤销。确认后的响应走同一错误流程，不自动提交密码或构造新挑战。对应直连/WebVPN 回归已修订源码，真实到期页与设备流程尚未验收。

本机偏好保存已按每次请求捕获快照并串行执行，旧失败不污染新结果，释放对象后不再通知；读取失败阻止自动路线初始化/会话恢复，登录页可显式重读并遵守保存的退出标记。登录页可恢复退出标记/路线写失败，外观页可重试当前设置，均不重新发学校认证；本机 v1 文件格式与原子替换适配器不变。已有合成回归，设备存储故障与强停/冷启动仍未验收。

呈现读取超时现在会结束调用方 Future，释放刷新等待与队列；图书馆预约/场馆的期限独立，旧完成不会清掉新期限或强刷槽。通用 RefreshSection 同步使用读取期限，丢弃迟到结果；已提交操作的原回查顺序和不确定保护仍保留。该机制不取消 Rust 请求、不修改学校协议/业务 TTL，不代表真实弱网已验收。

网关验证码页补齐实例替换生命周期：更换 gateway 清除旧挑战/答案并重新读取；读取和作答捕获实例及页面代次，迟到成功/失败不改写新页面，旧失败不触发新实例补读，旧 finally 不清除新忙状态。已有合成回归，Rust 端账号/挑战绑定机制不变，尚未设备或真实网关流程验收。

协议与客户端契约已加入 [源码/文档锁](protocol-contracts.json)，完整门禁和 CI 检查漂移。下一次发包必须满足 [强制验收契约](ANDROID-RELEASE-CONTRACT.md)；当前发布状态为 blocked，不能用本页“已实现”解除真实账号/设备/本人写入验收要求。

## 产品与验收边界

| 平台 | 当前状态 | 证据与限制 |
| --- | --- | --- |
| macOS / iOS | 独立 SwiftUI 应用，共享 Swift 客户端、模型与工作区编排 | Apple 测试见 [TESTING](TESTING.md)；模拟器通过不代表真机、签名分发或真实写入通过 |
| Android | Rust + Flutter；公开包 Beta.9（build 19）；readiness 仍 blocked | [Beta.9 发布记录](releases/android-beta9.md)；用户明确要求在仍 blocked 时发布；真实账号/验证码、物理设备、学校写入和维护者安全审查仍未完成；以下 Beta.4 历史记录只代表当时证据 |
| Windows | Rust + Flutter；公开包 Alpha.6（build 7），Windows 10 / 11 x64 单文件安装器 + 便携 ZIP | [首发记录](archive/mirror/MIRROR-WINDOWS-ALPHA4.md)、[主机验证](archive/mirror/WINDOWS-2026-10-21.md)；系统保险库、宽屏侧栏、窄屏底部导航、键盘与返回栈基础通过；安装器未签名，物理 x64 / 干净系统运行依赖 / 真实学校业务仍未验收 |

2026-10-21 的只读成功和后续集成登录失败分别保留于 [验收记录](archive/mirror/MIRROR-ACCEPTANCE-2026-10-21.md) 与 [认证异常诊断](_audit/2026-10-21-auth-redirect-incident.md)。当前用户已确认 Beta.9 登录成功；历史结果和单次成功都不推广为全模块/冷恢复验收，不把工作树改动当作已经发布。

手机一级入口为 **今天 / 课表 / 作业 / 图书馆 / 更多**；桌面使用分组侧栏与独立目的地栈。`main.dart` 已按可用宽度 760px 选择手机或桌面布局。「更多」承载其余服务，常用服务置顶后从原分组动态移除，避免同一页面出现重复导航项。Android 保险库使用 Keystore；Windows Credential Manager 合成往返已通过，macOS 镜像保险库分支仍待验收。

Alpha.4 起，手机端使用 iOS 式大标题、分组列表和触控尺寸；宽度达到 760px 后切换为 macOS 式“分区 / 标题 / 说明 / 操作”固定页头、较小圆角和桌面侧栏。Windows 首发包复用同一界面规则，在宽屏显示分组侧栏、窄窗口切换底部导航。系统返回一次先离开非工作台主页面，详情只退一层；工作台第一次返回只显示退出提示。显示与阅读、通知与后台、账号与隐私、UBAA 致谢和分享入口均已进入设置；未接入的后台提醒或品牌自启动能力在页面中明确说明。

2026-10-22 源码新增渐进加载样板：工作台的今日课程与个人课程作业分别读取、完成即显示，局部失败可单独重试；研究生教务保留学籍与执行报告的独立加载。两页参考原生 `IOSTodayView`、`IOSGraduateAcademicView` 的分组与局部状态，并沿用桌面的紧凑圆角及固定页头。加载使用主题色银杏叶轻微呼吸，首次内容出现时淡入；刷新时保留已有结果，不逐字输出课程或成绩。减少动态效果或所在标签页关闭 ticker 时停止呼吸动画；桌面支持 `Ctrl+R` / `⌘R` 刷新当前页。这些改动已进入 Android Alpha.5 公开包。

同日进一步优化大量结果浏览：座位与空教室每页 50 条、固定查询栏、按需构建、直接跳页；空教室增加楼栋选择与搜索输入合并，同一查询刷新保留页码和位置。课表固定节次轴、触摸横滑按天对齐、周次平滑定位与滑条、周次/星期直接选择。长页提供纵向滚动条及深处返回顶部入口。详见 [交互与更新边界](MIRROR-INTERACTION.md)；本地呈现分页不代表学校服务端分页或已接入远程代码补丁。同轮壳层收敛为功能登记表：移动端标签、桌面侧栏与今日快捷入口由同一条目派生，`main.dart` 只保留启动与登录状态机；登记仍是编译期静态表，不引入运行时插件加载。

同日补上最低版本门禁：客户端启动时读取 GitHub Pages 上的 [update-gate.json](update-gate.json)，已安装 build 低于 `minBuild` 时进入更新页并引导到 Releases；清单拉取失败、结构异常或无法读取版本时一律放行，保证离线可用。清单目前只做门禁，不包含签名、差分或灰度；维护方式见 [MIRROR-TODO](MIRROR-TODO.md)。

Android 更新检查仍读取 GitHub Releases，但 Alpha.4 起可在应用内下载官方 APK（Alpha.5 保留），支持暂停、断点续传、GitHub 发布与 API 两个官方入口、SHA-256、包名、版本和签名证书校验。安装始终交由 Android 系统确认。没有自控国内 CDN 时，直接下载速度仍取决于 GitHub 连通性；页面保留手动发布入口。

2026-10-26 接续修复共享状态徽标：窄屏大字允许完整状态换行，不再以省略号隐藏限定语；徽标与图标底座的显式动态颜色按当前深浅主题解析。图标底座尺寸不变，字形随系统字号适度放大并限制在底座的 75% 以内；显式大图标同样有界，父级图标主题不会重复缩放。新增截断/语义/动态色及缩放边界回归，设备证据见 [集成记录](_audit/2026-10-26-module-integration.md)。物理设备和完整 TalkBack 验收未完成；改动随 Alpha.9 公开。

## Beta.4 会话、提醒与发布可靠性（2026-11-01）

手动登录与业务只读恢复原协议的有界自动 WebVPN 回退；学校直连与 WebVPN 的恢复失败分别冷却，验证码不再跨两类会话传播。明确凭据拒绝及需人工处理的认证提示采用 30 分钟后台冷却，不再由各模块自动重复提交密码；用户重新登录或显式切换路线可立即解除，锁定到期后允许再自动尝试一次，因此不会永久锁死。网络中断、超时、网关 5xx 和结构变化只保留 60 秒冷却并在下次读取时重试，未明确原因的认证提示须用户检查，不能靠缩短冷却反复试密码。登录页对学校明确拒绝的登录增加客户端退避：连续 3 次后暂停 60 秒、第 4 次 120 秒、第 5 次起 300 秒，期间禁用提交并显示剩余秒数，成功登录清零；避免用户反复提交密码把账号推向更高风控。匿名公开读取始终直连且不携带或接收 Cookie，不在 Automatic 下错误回退网关。`space.lib.buaa.edu.cn` 与 `lib.buaa.edu.cn` 共用既有按主机作用域的 GlobalSign 中间证书，其他主机的 TLS 校验不变。登录验证码不再按 `config.captcha.type` 白名单拒答：任何 type 都取图并允许输入，只有取到的内容不是图片时才判为不可作答（此前 `type == "local"` 的判据来自合成 fixture，会把学校真实提供的图形验证码判成“不支持”）。网关二次登录需要验证时保留其登录页，`更多 → 设置 → 网络路线 → WebVPN 验证` 可读取图片并提交一次答案，成功后才放开网关，失败保留挑战并重取图片；空答案不提交。相关协议修订见 [API](API.md) 第 89/90/91 条；TLS 变化在正式发布前仍需人工安全审查。

提醒排程增加进程内串行队列、存储失败保护、权限与通知类别恢复；自动轮询优先复用新鲜页面快照，手动刷新仍可强制读取。首页只保留课程签到入口，不再在首屏隐式发起签到读取，因此打开首页不会再触发统一认证或验证码；签到专页与既定提醒语义不变。首页已有内容在后台刷新时保持几何稳定，空分区不闪现；“更多”末项保留完整滚动空间。SPOC 无快照失败保留真实错误码，不再统一映射为本地异常。正常入口真实账号复测、接口耗时、阻断项和完整门禁见 [Beta.4 回归修复记录](_audit/2026-11-01-beta4-hotfix-regression.md)。

## Flutter 交互语言复原与视觉闭环（2026-10-31 工作树）

Flutter 导航、页面汇总、状态三件套和系统选择交互已按冻结的 Apple 语义复原；「更多」中的账号置顶服务会从目录原位置移除，测试验证编辑后仍只有一个导航入口。深浅色、正常/大字号、3.2×徽标及滚动末尾已在隔离 API 37 Android 模拟器完成截图→修正→复拍，最终 76 张本机合成截图与设备集成测试通过。追加视觉克制批次已将移动分组圆角收至 16dp、减淡图标底座并将分区图标改为次级色；完整截图与验证边界见 [2026-10-31 交互语言记录](_audit/2026-10-31-ui-ios-language-restore.md#视觉克制补充)。这不代表物理设备、真实账号、学校写操作或 Windows 主机验收，也不代表已发布。

## 学生核心任务 UI A–E（2026-10-31 工作树）

按 [学生核心任务设计](STUDENT-CORE-UX-DESIGN-2026-10-31.md) 修订 Flutter 页面，不改冻结的 SwiftUI 应用及学校协议：图书馆把预约、查书与本人借阅并列，场馆列表改为进入后按需读取；借阅首次读取放在内容区，读取成功后才显示工具栏刷新；预约区分当前、历史与待核实。作业首屏压缩课程范围和重复元信息。

更多页将账号/设置固定在上部并提供本地内联服务搜索，目录置顶去重且保留原分组顺序。今天页的待办、作业、签到、通知和考试分区按确认空/加载/失败/旧缓存/部分成功分别显示，确认空隐藏，异常状态保留并可操作，长列表只显示有限预览。课表详情不能可靠关联签到时说明原因并直达签到列表，不按课程名猜测关联。

共享控件使用轻量 Cupertino 工具按钮（无玻璃模糊和阴影，忙状态可读，触控区不小于 48dp）；离散选择使用系统操作表，有序选择可显式选择滚轮；摘要长值在窄屏和大字号下换行。Flutter widget/integration 回归覆盖行为与状态，生成接口索引已同步到新搜索文件路径。模拟器、测试和未覆盖平台证据见 [逐页视觉审计](_audit/2026-10-31-ui-ios-language-restore.md)。首页兴趣配置需要独立定义存储/账号隔离契约，当前仍是设计外的后续扩展；不把它写成已实现能力。

全页面持续优化首轮（2026-10-31）：登录表单的验证/认证错误由纯文字改为共享 `SectionFeedback`，增加图标与 live-region 朗读；提交中品牌进度标记也明确朗读“正在登录”。`login_layout_widget_test.dart` 覆盖空凭据反馈、320dp/1.8×大字号与进行中状态。在 API 37 `emulator-5554` 上安装正常入口 Debug APK，以空凭据触发错误并查看图标/文案，确认未发起学校登录；随后进入离线演示并留在今天页，当前截图 `/tmp/ginkgo-login-error-final.png` 和 `/tmp/ginkgo-style-demo.png` 未入库。全路由审查仍在进行，后续按 `MIRROR-TODO.md` 的持续 Goal 分批闭环；模拟器不代表真机或 TalkBack 验收。

## Flutter 偏好存储边界（2026-10-31 工作树）

`shared/app_preferences.dart` 仅持有外观与显式退出状态，通过读写回调对接存储；文件路径解析、JSON 编解码和原子替换由 `infrastructure/display_preferences_file_store.dart` 负责，正常入口在 `main.dart` 创建并注入同一个偏好实例。`display-preferences-v1.json` 的文件名与字段保持不变。架构门禁禁止共享状态新增文件/平台 API 依赖，并固定追踪 `course_visibility` 文件存储和 `school_links` 系统链接两项待迁移例外。临时目录读写往返、根会话注入、边界自测和 Flutter 定向测试通过。正常入口 Debug APK 已装到 API 37 `emulator-5554`；通过模拟器触控浏览今天、课表、作业、图书馆、更多（含目录滚动）与外观设置，切换深色并强制重启确认偏好恢复，之后还原跟随系统并留在今天页。复启检查期间关闭 Wi-Fi/数据，完成后恢复；全程使用离线演示，未登录真实账号或执行学校写入。当前截图 `/tmp/ginkgo-style-demo.png` 未入库；这些证据不替代物理设备 / TalkBack 验收，本变化未发布。

## 工作台状态修正（2026-10-28 工作树）

学校作业与历史关联本机待办仅在作业确实显示于工作台时去重；作业失败、过滤或未进入展示行时关联待办仍可见。空课表的日期不是学校今天时提示日期待更新，不再显示“今天没有课程”。作业区域展示学期及 Rust 原成功同步时间；演示和无快照时显示未确认，失败回退保留原时间。作业列表成功但课程身份辅助查询失败时，工作台和完整作业页均明确显示“作业结果不完整 / 课程身份未能全部核对”，即使列表为空也不将范围冒充已确认。日期仅今天统一显示“今天截止”，日期仅与精确时间的 24 小时内紧迫色一致；跨午夜、未知及非法日期有合成回归。

近期时间线已移除，不再重复课程、作业、待办或签到。考试使用独立 `TodayExamSection`：成功确认无有效考试时隐藏，首次加载失败显示重试，有旧值时保留记录并说明更新失败和原成功时间；刷新与账号/服务替换继续隔离旧响应。Today 分区的压缩与空/失败/部分成功规则见上方「学生核心任务 UI A–E」一节。多来源作业部分成功契约与真实账号/设备验收仍见 [待办](MIRROR-TODO.md)。

2026-10-28 本地完整镜像门禁通过；Android ARM64 模拟器上 `integration_test/today_test.dart` 以演示数据验证课程和考试条件显示，正常入口 Debug APK 另行构建。这些证据不包含物理设备、真实账号或学校写入。

## 学生服务搜索（2026-10-28 工作树）

移动工作台保留原有 iOS 分组行，搜索已内联到「更多」页；搜索名称、领域、说明及本地别名，不发起学校请求、不检索个人记录。原生目的地复用工作区登记表，校车也登记为目的地；打印、住宿、就业、学术活动和网络指南标记“前往官网”，地址由 Rust upstream 提供，经 runtime / bridge / 应用接口传递，未知 ID 拒绝。置顶服务不再重复列在分组目录；研究生旧学分图别名不重复出现。更多入口和设备/读屏验收仍见 [待办](MIRROR-TODO.md)。

## 就业活动只读（2026-10-28 工作树）

新增独立“就业活动”入口：Rust upstream 匿名读取学校就业网公开月度日历，只接受 `state=1` 和数组结构，投影标题、校区、地点、时间、类型、状态原文和详情链接；成功结果进入 5 分钟查询缓存，失败保留旧快照和原时间，首次返回与缓存命中使用同一成功时间。Flutter 通过应用接口展示月份选择、同步时间、空态、失败重试，用户点击才打开详情；不发送个人数据、不提交报名，也不推断状态语义。合成覆盖正常、空、结构变化和缓存回退；真实非空设备与网络验收未完成。

## 学术文化只读（2026-10-28 工作树）

新增独立“学术文化”入口：匿名读取学校官网讲座与演出，分别投影类型、标题、发布日期、活动时间、地点和官方详情。后续页按首页当次总页数计算倒序页码，不把当前总页数写死；相对链接归一化为官方 HTTPS 地址。无列表项或结构漂移不冒充确认空，失败保留旧快照与原成功时间。页面回归覆盖字段、来源和失败旧值，Rust 回归覆盖解析、缓存、详情链接和总页数变化；真实设备与官网对照仍未完成。

就业活动与学术文化均采用类型化桥接 DTO；学校响应结构变化在 upstream 分类，不向 Dart 透传 JSON 信封。两者均保留 Rust 返回的旧快照和失败码。切换月份或页码时清除旧查询呈现。共享刷新容器按请求代次管理看门狗和强制刷新槽，旧任务完成不会取消新请求的超时保护。

## 校园卡余额与签到重复记录（2026-10-28 工作树）

新增独立 `CampusCardGateway` 与航财通只读链路：`channel=BUAASSO` 复用北航统一认证，Rust 依次读取校园卡列表和余额，金额以整数分跨桥；不调用银行卡、消费明细或任何资金写接口。移动服务目录和桌面校园侧栏增加“校园卡”入口，用户点击才查询，金额默认遮挡，失败仅在本页保留旧值，离页/后台/换账号清除且不写通用快照。协议证据见 [校园卡余额记录](_audit/2026-10-28-campus-card-balance.md)，真实回跳和金额一致性未验收。

签到同场次的不同上游 ID 仅在存在未签到目标时分别显示并保留提交入口；已签到等无需操作的重复记录折叠为一行，同 ID 真重复仍折叠，冲突仍待确认。Flutter 统计和提醒按上游 ID 去重，不再误合并不同教学班。相关合成回归已接入，真实签到写入仍未验收。

## 安全加固与接口解耦（2026-10-28 工作树）

显式退出登录完成三处修复：`GinkgoApp` 向 `WorkspaceShell` 补传账号、路线和退出回调，设置页不再拿到空操作；Rust 退出不再等待上游登出 GET，本地身份、Cookie、快照和已保存密码直接清理；根页面先返回登录页，再等待退出标记的磁盘写入。合成回归覆盖退出期间零上游请求，以及从工作区设置确认退出后返回统一认证页。真实设备退出仍待用户复验。就业活动和学术文化页面在服务替换时清理旧状态并丢弃迟到响应；CGYY 核心命令与待办写均通过 `spawn_blocking` 移出异步 worker，写互斥与 pending marker 语义不变。

`tokio`、`rustls-webpki`、`webpki-roots` 已升级到安全公告修复版本。个人待办临时文件在 Unix 使用 `0600`，保留原子替换和损坏不覆盖；`AccountOwner` 与代次校验归回 `session_service`，CGYY、本人借阅、校园卡只消费统一身份接口，不再跨业务模块调用。项目主页 CSP 增加 `frame-ancestors='none'` 与 Trusted Types，保持自托管脚本和 GitHub API 白名单。`rsa` 的 RUSTSEC-2023-0071 公告无修复版本，当前博雅协议仍需要该依赖，风险单列于 [安全加固记录](_audit/2026-10-28-security-hardening.md)，未通过忽略公告或降低检查标准掩盖。

## 实现与维护边界

2026-10-26 正常 Android 安装包实测后，课表普通字号控制区改为学期/周次并排，大字号仍分行；修复周次文字溢出、已提交作业超期误提示与学习成功加载误报诊断。手机目录补齐学习、学分图和本人借阅入口。桥接空账号查询在运行时创建前拒绝。实测画面、环境和验收限制见 [正常包 UI 实测](_audit/2026-10-26-installed-app-ui-qa.md)，改动随 Alpha.9 公开。

2026-10-26 Alpha.9 增加连续左右翻页：点击移动标签时旧页与新页同屏交接，底部栏可左右轻扫切换相邻标签；各页仍只有一个导航栈，保留筛选与滚动位置。退场页停止 ticker 且不接收点击、焦点或读屏操作，减少动态效果时直接切换，不抢占课表横滑。提交文件响应另修复显式失败被文件 ID 误当成功的问题。验证与未覆盖范围见 [交互与协议接续记录](_audit/2026-10-26-page-turn-and-protocol-followup.md)。借阅真实认证、校车余票与新作答方式仍未打通。

| 层 | 定位 | 职责 |
| --- | --- | --- |
| 领域 | [domain](../rust/crates/ginkgo_domain/src/) | 数据模型与纯规则；无网络、平台保险库和 Flutter 依赖 |
| 协议 | [adapters](../rust/crates/ginkgo_upstream/src/adapters/)、[codecs](../rust/crates/ginkgo_upstream/src/codecs/)、[auth](../rust/crates/ginkgo_upstream/src/auth/) | 上游请求、认证、Cookie、路由与响应分类 |
| 上游会话 | [services](../rust/crates/ginkgo_upstream/src/services/) | 学校/业务会话恢复、token、查询缓存、协议时序 |
| 应用 | [application](../rust/crates/ginkgo_core/src/application/) | 只依赖 domain 业务端口的应用命令、投影和本地待办 |
| 组装 | [runtime](../rust/crates/ginkgo_runtime/src/) | 连接 core 与真实学校/平台实现 |
| 桥接 | [bridge API](../rust/crates/ginkgo_flutter_bridge/src/api/) | 类型映射与粗粒度命令；生命周期 RwLock 排斥身份变更和进行中的读取 |
| 呈现投影 | `lib/features/*/*_models.dart` | 消费类型化 DTO 的纯呈现转换；学校原始 JSON 不跨 FFI，页面、模型与共享组件不解析学校响应。早期 payload JSON 逃生舱已删除，该边界由架构/API 门禁检查 |
| 设计系统 | [design tokens](../flutter/lib/design/tokens/)、[widgets](../flutter/lib/widgets/) | token 层（颜色/布局/动效/圆角/间距/字体）+ 按职责拆分的组件模块（surfaces/controls/navigation）；`apple_widgets.dart` 仅作 barrel 转发 |
| 功能域 | [features/](../flutter/lib/features/) | 一个域一个目录：页面、域内组件（`<domain>_widgets.dart`）、模型与控制器同居；新增功能落在此处 |
| 功能组件 | `today_course_section`、`homework_widgets`、`homework_files_widgets`、`graduate_sections`、`library_cards`、`library_scan_widgets`、`shuttle_widgets`、`checkin_widgets`、`schedule_widgets`、`cgyy_widgets`、`cgyy_day_view`、`bykc_course_tile` | 大页面抽出的行级/区块组件与整页拆分（如 CGYY 日查询/订单页独立于 hub、图书馆扫码弹窗展示拆入 `library_scan_widgets`）；widget API 只收发类型值，不出现 `Map<String, dynamic>`（同由架构脚本强制） |
| 跨域共享 | [shared/](../flutter/lib/shared/)、[platform/](../flutter/lib/platform/)、[workspace/](../flutter/lib/workspace/)、[app/](../flutter/lib/app/) | 多域共用的时间/偏好/提醒状态、平台与系统集成、壳层与功能登记表、应用外壳与根会话控制器/壳层（`ginkgo_session_{controller,shell}.dart`）；本机文件读写由 infrastructure 适配器实现并注入 |
| 组合入口 | `lib/main.dart`、`lib/mirror_service.dart`、`lib/startup_page.dart` | `lib/` 根只放薄入口与基础设施装配；其余文件必须归入上表目录，由架构脚本强制 |
| 共享契约 | [fixtures](../fixtures/README.md) | 两种语言独立消费同一输入与期望领域投影；覆盖范围须明确 |

维护时遵守以下规则：

- 上游协议变化先记录 [API.md](API.md) 的证据及修订表，再修改适配器和版本化 fixture；结构漂移、业务拒绝与成功空结果保持区别。
- 同步锁不跨 `await`。可丢弃的内存状态中毒后整体重置；路线枚举保留完整值。持久化锁仍返回错误，不使用内存重置策略掩盖存储问题。
- 账号、profile 与待续登录由冻结的 `ginkgo_upstream::services::SchoolClient.identity` 管理，业务 token 与模块运行态由非冻结 `services/module_state.rs`（`ModuleRuntimeState` + `GenerationScoped<ModuleTokens>`）按代次绑定；增加身份或模块状态字段时同时检查登录、退出、切路线及恢复路径，并遵守三级锁序。
- 安全 GET 的有界回退与认证恢复维持现有规则；写请求不自动重放。签到和图书馆操作须由用户确认、单次提交、回查；结果不明时禁止重复提交。
- Flutter 复杂异步页面先收拢快照、加载和回查状态。图书馆已有 `LibraryController`；选择器和导航等局部交互继续由页面管理。状态颜色通过 `AppleDesign.status*` 表达，颜色之外保留文字。
- 修改桥接 API 才重新生成 FRB 绑定；禁止手改生成文件。代码搜索和规模审查排除 `flutter/lib/src/rust/` 与 Rust `frb_generated.rs`。
- Dart 文件按域分目录：新功能新建或加入 `lib/features/<域>/`，跨域能力才进 `shared/`、`platform/`、`workspace/`。`lib/` 根只保留组合入口，单个 Dart 文件上限 600 行——两条都由 `check-mirror-architecture.py` 的 `layout_violations` 强制，超出需拆分而不是放宽阈值。
- 真实网络、设备交互、人工视觉与自动化合成测试分别记录。演示入口不得访问真实账号；仓库不保存凭据、票据或个人内容。

## Beta.4 历史发布基线（2026-11-01）

Android Beta.4（`0.1.0-beta.4+14`）已公开；[发布与验收记录](_audit/2026-11-01-android-beta4-readiness.md) 包含全量本地门禁、签名、核心真实只读与视觉证据、公开 APK/校验文件回下载和验收限制。Beta.3 的历史发布见 [Beta.3 记录](_audit/2026-10-30-android-beta3-readiness.md)，Beta.1 的覆盖升级证据见 [Beta.1 记录](_audit/2026-10-27-android-beta1-preparation.md)。`docs/update-gate.json` 的 `minBuild` 仍为 5，未随本次发布提高。

## Android Beta.2 严重问题与工程收口（2026-10-29，已发布）

公开就业、学术文化、通知、校车、书目/馆藏、图书馆人数等请求此前复用了学校认证会话的 Cookie 容器。Rust `Session::send_anonymous` 为已迁移适配器创建隔离会话，移除 Cookie 与认证头，不导入响应 `Set-Cookie`，也不污染账号会话路线；父域 Cookie、响应 Cookie 和路线隔离均由合成回归覆盖。

本版同时按架构边界评审收拢 Flutter gateway、任务存储、提醒存储/平台通知与 native command 适配，补充单飞/迟到响应门禁并将可能阻塞的持久化工作移出异步执行路径。逐项依据和未完成项见 [工程整改记录](_audit/2026-10-28-review-remediation.md)。学校协议及其证据已同步到唯一事实源 [API.md](API.md)，完整 Dart/Rust 接口目录重新生成并通过新鲜度检查；发布范围与验收缺口见 [Beta.2 发布审计](_audit/2026-10-29-android-beta2-release.md)。

## 正确性与契约收口（2026-10-29 工作树）

退出登录的闸门超时补偿执行同一本地吊销与凭据清理；恢复型快照统一接受暂时性网络失败且继续拒绝认证回退；提醒整轮代次阻止超时后的旧签到/作业响应覆盖新计划。查询票在成功或失败落定后释放，主服务和更新 transport 仅缓存成功初始化并允许后续重建。

Dart 文件级 import/export/part 循环已消除并纳入架构门禁及自测。`FailureCode`、待办、提醒控制器和 workspace 导航值分别由叶子契约承载；目录与搜索显式共享 destinations。CGYY 七种写动作使用 sealed command，native 生成的学校 JSON 形状不变。逐项回归与未覆盖边界见 [正确性与契约整改记录](_audit/2026-10-29-correctness-and-contract-remediation.md)。这些改动未发布，未执行真实账号、物理设备或学校写入验收。

## 无障碍语义边界与模块级认证分层（2026-10-30 工作树）

页面缺少显式语义边界时，Flutter 会把整棵无自身属性的子树折叠成一个覆盖全宽的节点：校园卡“查询余额”按钮的节点覆盖整张卡片，作业行节点覆盖整个屏幕宽度，读屏与自动化会点错目标。`AppleSection` 现在是语义边界并使用显式子节点、标题标记 `header`；`AppleListTile` 每行一个节点，行尾控件另起节点，行本身的点击动作不被行尾动作覆盖。设备无障碍树复验：作业行收窄到卡片内，校园卡按钮节点收窄到按钮本身。

认证失败分层：CAS 登录页仍属全局会话失效；模块自己的拒绝（401/403、非 CAS 的 HTML、SPOC 信封 401/403）归为新的 `ModuleAuthRequired`，不触发全局静默重登，界面提示该服务需要重新验证身份且其他功能不受影响。学校跳转链本身未改动，真实凭据取证仍待完成。

“壳内文本输入触摸不聚焦”经设备取证确认为模拟器输入法配置所致，不是应用缺陷：输入框确实获得焦点并接受输入，软键盘被硬件键盘配置抑制。逐项证据见 [无障碍与认证范围记录](_audit/2026-10-30-accessibility-and-auth-scope.md)。这些改动未发布，未执行真实账号、物理设备或学校写入验收。

## 共享规则契约与页面分层清理（2026-10-30 工作树）

截止分类与签到窗口此前在 Rust（`ginkgo_domain::features::homework::classify_deadline`、`features::checkin::sign_in_window`）和 Dart（`homework_projection.dart`、`shared/reminder_rules.dart`）各有一份实现，Rust 侧的截止分类甚至无人调用。现在三处规则都只有领域实现：`fixtures/rules/` 的共享规则表锁定行为；`ginkgo_domain::features::reminders` 的 `plan_checkin_homework_reminders` 通过 `ReminderPlanningGateway` 注入；截止分类与签到窗口通过新的 `SchoolRules` 端口调用纯同步桥接命令，Dart 页面只做呈现。单元测试在 `flutter_test_config.dart` 注入 Dart 替身，替身与领域实现受同一张表约束，任一侧改出差异都会红。表覆盖跨零点、日期型与精确时刻型截止、无法解析的输入，以及签到窗口开放前一刻、开放瞬间、关闭瞬间、跨日与畸形时间。

页面分层：`infrastructure/service_factory.dart` 已删除。通知、待办、博雅、研究生教务四个页面不再在缺少注入服务时自行组装适配器——自行组装会让页面读到与工作区不同的账号绑定；博雅与研究生保留 loader 注入口，缺失时抛出明确错误。学习课程页、作业文件面板与设置维护页的默认实现也已上移：`MaintenanceService`、`AndroidDownload` 与文件读写端口迁到 `application/`，组合根（`main.dart`）绑定真实实现并经 `WorkspaceContext` 的 `PlatformActions` 传到页面，页面不再引用基础设施类型。架构门禁新增"`features/` 与 `workspace/`（组合根除外）不得导入 `infrastructure/`"，待迁移清单已清空。

## 研讨室入口与空教室呈现修复（2026-10-30 工作树）

预约聚合页现在把组合根解析出的 `CgyyBookingGateway` 继续传给研讨室页面，修复从“预约 → 研讨室与场馆 → 场馆”进入时预约按钮消失的问题；桌面/服务目录直达路径行为不变，演示模式仍不获得写能力。空教室仍一次读取学校完整结果并在本地每页 50 条懒加载，分页栏改为明确显示“本页范围 · 完整总数”；教室行直接列出排序、去重后的连续空闲区间，并保留空闲总数与最长连续节数，14 节状态矩阵留在详情页。连续区间合并、非连续/重复/乱序输入、320dp 2 倍字号和 600 间完整结果分页均有回归。真实账号与真实写入的验收边界见 [本轮记录](_audit/2026-10-30-classroom-and-cgyy-entry.md)。

## 学号字母大小写登录兼容（2026-10-30 工作树）

学号身份比较仅忽略 ASCII 字母大小写，兼容用户小写输入与 UC 返回大写 `schoolid` 的情况；不同学号仍 fail closed。内部账号和保险库键以 UC 规范学号为准，登录表单及密码不改写，旧大小写变体在保存成功或明确不保存时清理。手动登录与凭据恢复均有合成回归，真实账号复验边界见 [认证记录](_audit/2026-10-30-school-id-case.md)。

## 独立能力代次与 Beta.3 候选（2026-10-30 工作树）

研讨室 `bookingGateway`、研究生 `creditMapGateway` 和待办 `academicService` 均纳入替换失效处理；待办本机读写与学校来源查询使用独立代次，避免一种能力替换误取消另一种能力。设备与 live 验收入口显式注入同一读写适配器，研讨室/学分地图的 Android 演示链路已实际通过。页面 inline 错误继续记录脱敏诊断但不再额外弹全局 Hint，后台显式诊断仍可提示；银杏叶加载图标在紧约束下保持正方形。完整门禁及签名 Beta.3 候选静态检查通过；真实账号核心页面与剩余认证、Release 覆盖升级和公开资产验收边界见 [候选记录](_audit/2026-10-30-android-beta3-readiness.md)，当前尚未公开发布。

Alpha.9 在 Alpha.8 基础上带入连续左右翻页、SPOC 学习与资料保存、文件作业入口、验证码、学分地图、提醒、本人借阅、手机目录和视觉/无障碍修复。可选加密学习快照因尚缺人工安全审查，在公开 Release 中关闭。学校真实认证、借阅非空分页、校车余票和写操作仍未验收。

启动更新轻提示已进入 Alpha.7：真实入口首帧后非阻塞检查一次新版；查看进入更新页，稍后仅关闭本次提示，不自动下载或安装。错误诊断与最低版本门禁优先，失败静默放行；8 秒等待预算与迟到保护的历史实现证据见 [启动更新提示](_audit/2026-10-22-startup-update-hint.md)。

以下 10-22 小节保留各工作包的来源与历史边界，当前入口/行为以本节和 [功能索引](FEATURES-AND-PROTOCOLS.md) 为准，未完成任务只见 [TODO](MIRROR-TODO.md)。

## Android 工作台与外观精修（2026-10-22 工作树）

工作台移除首屏账户卡，保留页头设置；完整今日课程默认收起，下一节课与近期截止更早出现。待办保留本机完成主动作，编辑/删除移至可见更多菜单，已完成统一计数折叠，定位目标可展开；刷新移至页头次级菜单。常用服务由功能登记表提供候选，允许选择 0–4 项并按本机账号记忆；未知账号/演示仅内存，损坏读取拒绝覆盖、失败保存保留旧值，同账号重建时串行读写，避免旧保存覆盖新偏好。

显示设置扩为银杏绿、蓝、紫、湖水青、琥珀金、珊瑚橙、玫瑰红 7 组深浅强调色，提供选中标记、色样及无业务副作用的示例卡；不替换业务错误/警告色。10-22 的移动主栏目样板为 16px / 210ms；10-24 工作树改为整页宽纸感滑入、230ms、页缘阴影和书脊渐层，透明度恒为 1，保留原 Navigator、懒加载和浏览位置；不新增全屏横滑手势，系统/应用减少动态效果或进入非活跃状态时立即归位。Windows 继续共享源码，桌面保留原导航交互，Apple SwiftUI 不变。实现、合成验证及发布边界见 [体验精修记录](_audit/2026-10-22-android-workspace-polish.md) 与 [视觉语言记录](_audit/2026-10-24-android-visual-language.md)。

## Android 视觉语言与加载反馈（2026-10-24 工作树）

新增 `GinkgoIconTile`、`GinkgoBadge` 和 `GinkgoLoadingView` 原语；页面整页加载统一为固定银杏叶品牌色，局部 busy 使用小尺寸叶片，`flutter/lib/` 不再使用裸 `CupertinoActivityIndicator`。页头改为调用方显式提供 section/subtitle/icon，删除按标题字符串推断身份的表；服务目录、今日分区和快捷入口共用同一图标底座与徽标。

查书搜索区压缩并内嵌提交，馆藏按馆藏地、学校原始状态、索书号、册条码排序；校车首屏增加按北京时间推算的“下一班计划”，只展示静态计划和公布容量；图书馆与共享余量条降低视觉重量，未知余量继续用文字区分。主栏目切换仍是单时钟、单页绘制和独立返回栈，不复制 Navigator，也未实现保留旧页内容的真双页卷页。

源码、自动化、正常入口 APK、QEMU 实际只读截图及未覆盖边界见 [视觉语言记录](_audit/2026-10-24-android-visual-language.md)。该记录不表示已发布、已做物理真机验收或已通过真实学校写入。

## 2026-10-24 复核与安全收口（工作树）

对 2026-10-24 综合评审的可复现项完成第一批修复，全部为源码改动；相关修复现已随 Alpha.8／9 公开：

- **认证与身份**：CAS 登录表单 action 白名单（https + `sso.buaa.edu.cn`，拒绝端口/userinfo，`fetch_login_page` 与 `complete_login` 双重校验）；`complete_login` 与 restore 首段校验 `account == profile.school_id`，`set_authenticated` 对不一致 fail closed 并清 Cookie；Android 保险库枚举失败不再折叠为空列表，显式退出在 Rust 侧重试删除并在 Dart 侧持久化标记（`display-preferences-v1.json` 新增 `explicitSignOut` 字段），阻止下次启动自动恢复。
- **读路径与缓存**：`SnapshotCache` 增加全局单调请求票据，全部 12 处 await 后写入改为 `insert_if_current`，迟到旧响应不能覆盖新结果、clear 后旧代次票据全部失效。
- **Dart 可感知修复**：课程范围读取失败锁定编辑直至显式重试；课表选择仅由成功响应确认；作业详情倒计时取最新详情状态、午夜提示改解析比较；APK 原生校验失败后清理文件并转入可重下载；更新门禁返回前仅显示启动页、`releasesUrl` 收窄官方发布域白名单；待办空态文案、通知确认空态、校车“下一班”按分钟重算。
- **北京墙钟与绝对时刻的换算**（2026-11-01）：规则端口传入的是以 UTC 形状承载的北京时间，桥接命令 `classify_homework_deadline` / `checkin_sign_in_window` 取的却是绝对毫秒；`NativeSchoolRules` 直接把前者当后者，使截止与签到窗口整体晚判 8 小时——离截止 40 分钟的作业显示“已截止”。换算收口到 `schoolWallClockMillis`，同时接受墙钟和真实本地时钟两种入参，`flutter/test/school_wall_clock_test.dart` 覆盖；真实账号在模拟器上复验，`11月02日 00:00` 一条由“刚截止”恢复为“还剩 35 分钟 · 待完成”。
- **刷新合流**：`RefreshSection.refresh` 与 `LibraryController` 增加强制刷新补跑，在途非强制读期间的 `force` 不再被合流吞掉。
- **FFI 健壮性**：`ginkgo_upstream`/`ginkgo_core` 三处手写 `unreachable!()` 改为 `AppError::changed()`（FRB 生成文件内的同类不在手改范围）。
- **UI 重做**：`ReservationActionButton` 去描边、48dp 最小高度、主题语义 tint、新增行内紧凑款（图书馆座位/预约操作/CGYY 日期共用）；查书目页改为结果卡片（题名/著录/索书号两级）、上一页/下一页 Wrap 分页器与 `AppleEmptyState` 空态/错误态；`ginkgoTheme` 补 `navActionTextStyle`，修复导航栏返回键回退系统蓝。

验证：Rust core/upstream 全量 `cargo test` 与 `-D warnings` Clippy 通过；受影响 Flutter 页面逐一补回归（auth 26+、session 268、refresh_section、library_books 16、schedule、android_update 等）并 `flutter analyze` 无告警；模拟器 ARM64 Debug 正常入口构建安装，演示模式实机截图核对预约按钮、查书目页与导航栏像素颜色（返回键区域蓝色像素为 0）。未执行真实账号登录、学校写操作与发布；模拟器数据为离线演示，查书结果卡片在演示数据下不可见、由合成 widget 测试覆盖。

### 2026-10-25 授权账号只读验收（Android 模拟器）

账号所有者提供本人研究生凭据（仅环境变量与设备端输入，不入库、不写文件、截图不附姓名学号），在 ARM64 模拟器正常入口包完成只读闭环：CAS 真实登录进入工作台 → 课表真实学期/周次/课程渲染 → SPOC 作业真实条目与截止倒计时 → 公开目录真实检索（13933 条、结果卡片、上一页/下一页翻页、第二页加载）→ 校车静态时刻表与下一班计划 → 设置页退出登录确认 → 冷启动显示登录页、无自动恢复。本次登录链路同时实证 2026-10-24 的 CAS 表单白名单与账号身份校验在真实环境放行正常登录。图书馆座位/研讨室预约与 SPOC 首次读取显示"学校会话已失效"属账号类型边界（研究生无对应本科会话），局部失败保留其余分区可读。智慧校车 ShiftsSearch 实测定证见 [API §6C](API.md)。当时零学校写操作；2026-10-26 最新实网登录仍需复验。

## Android 视觉精修（2026-10-22 工作树）

在首批功能不变的前提下，Today与作业/待办流程参考iOS原生insetGrouped重新分配字重、字号、留白、灰阶与动作强调；不改全局token、业务/刷新/持久化/学校接口。具体视觉取舍、深浅/大字截图及验证范围见 [本轮记录](_audit/2026-10-22-android-visual-refinement.md)，该记录不证明与 iOS 逐像素一致；该精修现随 Alpha.8 公开，公开范围以 [Alpha.8 记录](_audit/2026-10-25-android-alpha8-release.md) 为准。

## Android 功能体验迭代（2026-10-22 工作树）

当前 Android 主开发方向见 [开发设定](ANDROID-DEVELOPMENT.md)。今天页新增正在/下一节课程焦点、近期作业直达及独立个人待办分区；返回详情/待办或切回工作台时只更新本地待办，不增加启动全模块读取。10-22 / Alpha.7 的作业详情曾支持经用户确认转为本机待办（当前工作树已移除此入口，历史来源记录仍兼容读取）；待办支持无截止、日期及精确北京时间编辑，完成状态不代表学校已提交。旧 v1 待办只读不改写，有效修改原子保存为 v2；损坏内容保持拒绝覆盖。提醒初始化/恢复仅在前台建立既有轮询，迟到响应不在后台重启计时器。

以上为该工作包当时的源码实现；后续公开范围见 Alpha.7 发布记录，自动化、Android 模拟器与正常入口包证据及剩余边界见 [迭代记录](_audit/2026-10-22-android-product-iteration.md)。本轮未修改学校协议和 Apple UI，也未执行真实学校写入。

## Android 研讨室写操作闭环（2026-10-22 工作树）

CGYY 沿用已取证的直连签名、草稿、人工拼图、单次提交/取消和回查路径；补完整预约/取消摘要、表单校验、忙时返回与连点保护。预约受理/未知返回实际订单页；订单保留原码并增加审批与保守取消资格。结果待核实保护按账号独立、先写本机最小标记再派发请求，重新登录/重启仍保留；核对页必须显示本次强读的最近 20 条，用户确认后凭 120 秒内一次性 ID 解锁，后台读成功不能自动解锁。正常入口请求绑定发起账号，防迟到回调作用于新会话；读契约 v1 和 Apple SwiftUI 保持独立。

10-22 当轮未使用真实账号/学校写入、当时尚未发布（后来随 Alpha.7 公开）；实现、分层回归与人工预约→回查→取消验收规程见 [CGYY 写流程记录](_audit/2026-10-22-android-cgyy-write-flow.md)。

## Alpha.6 工作树增强

签到新增课前十分钟的双层时间门禁；作业截止前 48 / 24 小时提醒、按账号未读角标、脱敏错误 hint 和 CGYY 用户确认写流程已接入。新增 UI 逐项对照 `IOSCgyyView` 的分组、时段网格、表单、人数步进与确认语义。Android 使用非精确本地系统提醒；Windows 暂仅应用内提示。设备覆盖与真实写入边界见 [Alpha.6 记录](archive/mirror/MIRROR-ALPHA6.md)，公开包以对应 Release 资产为准。

## 本次评审落实

原评审由用户提供，署名 **Opus 5.5**；本次核实与实现由 Codex 完成。逐项定位、采纳理由、已过时结论及回归证据见 [评审落实记录](_audit/2026-10-21-opus-review-followup.md)。

本次落地：Swift 扩展共享解析契约、Rust 锁中毒恢复与统一身份、Flutter 图书馆状态容器、跨页面状态色，以及落地页最小字号修正。未以大规模重写替代平台特性；剩余解析器拆分、契约覆盖、无障碍和设备验收见待办。

随后根据用户真机反馈完成的 Alpha.4 收口见 [发布记录](archive/mirror/MIRROR-ANDROID-ALPHA4.md)：手机视觉层级、Android 返回手势、设置完整性、SPOC 助教课程分类、iClass 首次读取反馈与应用内更新。Opus 5.5 原评审中仍成立的结构性问题继续保留在待办，不把本轮修复扩大为三端完全对齐。

## 本轮本地收口（2026-10-23）

本轮核对发布冻结点与后续源码，修正现状/任务清单漂移，补校车读取/外链/gateway 生命周期、实际复制菜单及查书排序/迟到响应回归与 Rust 公开会话隔离验证。结果和验证限制见 [推进收口记录](_audit/2026-10-23-android-progress-closeout.md)。不扩大为真实学校业务或新发包验收。

## 工作树：本人借阅读取（2026-10-26）

“本人借阅”由不支持说明页改为用户主动读取的独立模块，包含当前账号 Cookie 认证入口、
有界分页、题名/著者/索书号及借出/应还原文，失败与确认空分开。
不使用公开馆藏或选座 token 冒充私人记录；无磁盘快照、到期通知或续借写接口。
认证入口补充为官方公开配置/静态证据，App 真实认证与非空/多页仍未验收。
实现、安全审查范围与自动化结果见 [接续记录](_audit/2026-10-26-library-loans-integration.md)，随 Alpha.9 公开；真实认证与非空分页仍未验收。

## 工作树：原会话全范围集成与视觉闭环（2026-10-26）

学习、文件提交、验证码、严格学分地图、课程/待办提醒、可选加密学习快照及借阅的逐项实现、合成设备和真实只读边界，统一见 [本轮集成记录](_audit/2026-10-26-module-integration.md)。前五类能力随 Alpha.9 公开；加密快照默认关闭，且在公开 Release 中不可启用，仅覆盖 SPOC 学习元数据，需人工安全审查；不代表完整离线数据库。功能密集页、借阅和校车已做深浅色/窄屏大字的截图→修正→复拍，校车演示空数据误报已修，但本人借阅真实认证和实时余票仍未接通。

## 开发验证入口

工具版本和设备命令见 [Flutter README](../flutter/README.md)；Apple 构建与模拟器命令见 [TESTING](TESTING.md)。

```sh
bash scripts/check-mirror.sh
# 仅当桥接 API 变化
bash scripts/generate-mirror-bridge.sh
# Android 普通 main 入口（集成测试 APK 不能作为普通应用包）
cd flutter
flutter build apk --release --target-platform android-arm64 --target lib/main.dart
# 必须在 Windows 主机执行
flutter test integration_test/windows_test.dart -d windows
```

CI 入口为 [mirror.yml](../.github/workflows/mirror.yml)。本地通过不代表远端 CI 通过，平台结果只适用于记录中的环境与场景。稳定入口不手写测试/fixture 总数；某次运行的结果、环境和限制保存在带日期的验收记录中。

2026-10-22 模块拆分和边界防回退规则见 [MIRROR-ARCHITECTURE.md](MIRROR-ARCHITECTURE.md)；物理目录已调整，公开调用路径保留兼容导出。


## 工作树：SPOC 文件能力（2026-10-25）

独立业务端口、附件下载、更多提交信息、实验上传/确认/回查已接入，详见 [集成与分层测试](_audit/2026-10-25-spoc-homework-integration.md)。Alpha.9 普通构建开放个人文件上传/确认提交入口，先核对账号、能力及私有待确认记录，结果未知禁止重发。合成通路、Android 构建和未绑定账号的 FRB 设备通路不替代学校写入验收。

## 工作树：SPOC 学习只读能力（2026-10-26）

接续中断的课程、公告、资料、测验读取链路；Flutter 新增独立 gateway、业务类型与 native/demo 适配，失败旧快照携带 `stale/failure`，不丢弃或伪装新成功。`SPOC 学习` 为低频入口，不增一级标签；课程内分区独立读取与刷新，公告正文纯文本展示，当前工作树已接目录/面包屑/分页、本地搜索与显式多栏目选择，资料及公告附件可主动保存并打开；本轮增加被动接口状态说明和可选 Android 加密学习元数据快照。无标读、访问记录、考试开始/作答/提交请求，未实现能力不会因实现其他 gateway 隐式获得。

协议依据与证据等级见 [API §7.1.4](API.md#714-spoc-课程学习只读扩展2026-10-26静态证据与实测分开)，公开前端、真实只读及自动化结果分记于 [本轮记录](_audit/2026-10-26-spoc-learning-integration.md)。该学习能力随 Alpha.9 公开；本地构建与合成回归不替代真实非空公告/测验、下载和物理 Android 验收。

2026-10-26 用户补充准确官网入口后，校车外链由跳过认证的 indexPage 修为已验证的 HTTPS CASLogin，借阅官网由通用首页修为移动当前借阅页。仅外部浏览器入口修复，不宣称应用内余票或读者认证已打通；学校 CAS 的 HTTP service 回程未被 App 接管。证据见 [校车补充](_audit/2026-10-26-shuttle-auth-followup.md) 和 [移动借阅页复核](_audit/2026-10-26-library-loans-auth-followup.md)。

## Android Beta.1 工程收口与宣传重制（2026-10-27）

按 [接口索引](INTERFACE-INDEX.md) 的设计模式做了一轮跨层收口，并把仓库首页、GitHub Pages 主页与对外文案全部改成 Android 主推。

跨层改动：`edit_tasks` 不再因登录并发被丢弃（等待会话读锁，阻塞式 fsync 移到 `spawn_blocking`）；图书馆五处重复的令牌重建逻辑收敛为一个 `library_retry` 助手（行为不变，补回归测试）；upstream 删除 `pub use codecs as features` 别名，`features` 只指领域规则。

文档与门禁：`docs/INTERFACE-INDEX.md` 新增接口设计模式、返回形态与载荷契约、命令命名约定、自动化门禁四节，命令总数修正为 87；新增 `scripts/check-design-tokens.py`（硬编码视觉常量只许减不许增）与接口索引 `--check`，两者都接入本地基线与 CI。全量接口清单刷新为 36 个文件、1337 条记录。

宣传：新增 7 张真机尺寸 Android 截图与 1 段 20 秒离线演示录屏（`flutter/integration_test/promo_capture_test.dart` 在隔离模拟器上生成，仅合成数据），README 与主页换成 Android 素材与主推下载入口，`docs/PROMOTION.md` 全量重写。版本号提升为 `0.1.0-beta.1+11`，随后已随 Beta.1 公开，证据见 [Beta.1 发布与验收记录](_audit/2026-10-27-android-beta1-preparation.md)。

验证：全量 `check-mirror.sh` 通过（含 529 项 Flutter 测试、FRB 再生成零差异）；Android 模拟器上的离线演示截图与录屏驱动通过。真实账号、物理设备与学校写入仍未验收。

## CGYY UBAA 对照可用性修复（2026-10-27）

首页分为预约研讨室、我的预约和门锁密码。用途读取为空或允许降级的失败时使用 UBAA 十项内置用途并显示来源说明，认证失败不降级。新增 `order` / `lockCode` 两种只读查询：订单详情复用保守订单投影；门锁码按 UBAA `qrCode` / `dueDate` / `orderView` 白名单展示，无快照、无后台轮询，读取失败与无预约分开。保留手动拼图、单次写入、空档复核和待核实保护，未复制 UBAA 的写重试。分层 fixture 与 Flutter 页面回归覆盖用途、订单、门锁三态和大字号；真实预约、取消及门锁码读取仍未验收，相关源码已随 Beta.1 公开。

验证：59 项 CGYY Rust 专项与 52 项 CGYY Flutter 专项通过；完整 `check-mirror.sh` 通过（含 522 项 Flutter 测试及 FRB 再生成一致性）。ARM64 正常 main Debug APK 构建成功；`integration_test/cgyy_test.dart` 在 Android 17 ARM64 模拟器通过场馆、订单详情和门锁码真桥接演示链路。该设备结果为合成数据，不是物理设备或真实学校验收。

## 工作树：课表、研究生教务与 SPOC 使用体验（2026-10-27）

手机课表默认当日清单，提供七天星期切换；优先今天，其次首个有课日，宽屏仍默认周网格，搜索始终覆盖全周。研究生教务在同一页保留原概览、课程和学籍操作并嵌入严格学分地图，侧栏和移动目录不再重复出现“研究生学分图”，旧 ID 仅作兼容别名。SPOC 课程列表只保留一个刷新入口，空列表不显示搜索；课程详情改为资料/公告/测验分页，首次切页才读取对应分区，保留独立失败、旧快照、栏目、目录和下载上下文。

专项回归覆盖窄屏/宽屏课表、研究生单入口和学分语义、SPOC 懒加载、缓存、账号切换、下载及大字号触控目标。真实本科教务/学分地图仍未接入，未把研究生模型改名冒充；真实账号与物理设备验收边界不变。

## Android Beta.1 候选与宣传转化收口（2026-10-27，已发布）

项目主页进一步收口为 Android 下载与试用路径：首屏只保留一个主行动，新增三步安装、兼容性、Beta 已知边界、隐私和脱敏反馈，冻结平台退到页尾。发布前静态下载保持 Alpha.9，Release API 只在对应 Android 资产完整时同步版本、渠道与链接；API 失败和无 JavaScript 回退已验证。7 张页面截图新增 640px WebP，较原 PNG 减少 82.9%，另增 1200×630 社交分享卡。

最终完整门禁通过（当次 532 项 Flutter 测试）。正常入口签名 ARM64 Release 已核验版本、包名、证书、摘要、对齐与非调试边界；官方 Alpha.9 → Beta.1 模拟器覆盖升级保留首次安装时间和合成个人待办。GitHub prerelease、公开资产回下载与主页切换均已验证，完整证据见 [Beta.1 发布与验收记录](_audit/2026-10-27-android-beta1-preparation.md)。物理设备、真实账号与学校写入不因公开发布而标记验收。
