# 功能和接口协议

当前全范围协议/前后端复核见 [2026-11-03 记录](_audit/2026-11-03-protocol-and-release-review.md)。登录输入提示在深浅色表单背景上的实混色对比度至少 4.5，避免占位提示不可辨；不改变认证协议。成绩首读失败后学期选择仍可用；切换等待保留旧结果须明确显示所属学期。公开协议的非生产 `public_protocol_probe` 不接收账号、不调用保险库，只输出固定元数据，须显式网络 opt-in；不作为受保护协议或全功能实网验收证明。

更新：2026-12-22。本文是 **Android 当前源码的功能入口与本地应用契约索引**，用于长期维护，不是发布公告或验收报告。Android、macOS 与 Windows 共用 Flutter + Rust。旧 SwiftUI 工程已冻结。发布内容见[发布记录](RELEASE-NOTES.md)，真实验收见[待办](MIRROR-TODO.md)。

本轮网络实现补充见 [API §0.2](API.md#02-android-http-适配器的参考边界2026-11-03) 与[网络修复记录](_audit/2026-11-03-network-transport-and-routing.md)：Automatic 业务回退先验证目标身份，失败保留原身份且不补交密码；目标未认证需显式选择路线登录。实际 HTTP 对照仍明确保留更严格的 Cookie 路径边界。

## 1. 文档职责与事实来源

- **学校上游协议事实以 [API.md](API.md) 为单一来源**：URL、参数、认证、成功码、证据等级及修订记录都在那里维护。本文只链接对应章节，不重新复制端点清单；静态源码线索、合成测试、真实只读和真实写入不是同一种证据。
- 需要具体签名（Rust 端口、FFI 命令、Dart gateway、UI 组件）时查 [接口索引](INTERFACE-INDEX.md)：它给出分层总览、能力总表与模块 IO 契约，逐文件全量清单在 [interfaces/](interfaces/README.md)，由 `scripts/generate-interface-index.py` 从源码生成。
- 本文维护“用户能做什么、从哪里进入、是否写学校系统、哪些数据留在本机”以及 Flutter↔Rust 本地契约；本地 `action`、`state` 和字段名不是学校 HTTP 协议。系统间成功码不得统一，也不得把未知状态解释为成功或空数据。
- 产品方向见 [ANDROID-DEVELOPMENT](ANDROID-DEVELOPMENT.md)，实现状态见 [MIRROR-IMPLEMENTATION](MIRROR-IMPLEMENTATION.md)，平台差距见 [MIRROR-PARITY](MIRROR-PARITY.md)，未完成工作**只维护于 [MIRROR-TODO](MIRROR-TODO.md)**；本文不另建任务表。当前公开发布与升级边界见 [Beta.4 记录](_audit/2026-11-01-android-beta4-readiness.md)，历史操作规程见 [发包准备](_audit/2026-10-22-android-release-preparation.md)。
- API 中保留了带日期的历史实现记录，可能描述旧版“未接入”；判断当前 Android 是否有入口应核对下列源码，不能把历史只读限制误当现状，也不能反过来因入口存在而提高上游证据等级。

### 本地契约不变量

- **FFI-01**：学校原始 JSON、Cookie、token、execution 不跨 FFI；页面依赖类型化 gateway，失败先检查 failure，不从 signedOut/空列表推导成功。生成命令清单以接口索引和生成门禁为准。
- **REMINDER-01**：Android JobScheduler 后台刷新只使用验证过的 Cookie 内存副本，不读密码、不改前台持久会话、不自动签到/交作业；账号摘要、随机代次、前台可见性与开关变化拒绝旧结果。失败分组保留既有计划，成功空分组清空；启动空列表不清除尚未成功读取的组。系统周期至少 15 分钟并可能延迟，不宣称常驻或实时签到保证。恢复读取/解密故障不是退出，保留重试入口。具体范围见[修复记录](_audit/2026-11-03-background-reminders-and-recovery.md)。
- **UI-01**：用户主操作必须有反馈、忙状态、错误和恢复出口；验证码刷新不隐式再发密码，路线切换失败不保存错误偏好；不能因改版丢失既有详情/操作闭环。网关验证码页实例更换须清理旧挑战/答案，迟到读取、作答与 finally 不能改写新页面或触发新实例补读；该 UI 代次保护不替代 Rust 账号/挑战绑定。空教室服务替换须清除旧查询和日期，丢弃旧初始化/查询响应。学习快照的确认、保存与收尾绑定原 gateway；结果未确认时仅允许重新读取状态，不自动重放设置操作。通知权限读取不能覆盖更新的请求结果，旧服务的请求结果/收尾不能更新新实例。合成回归见 `non_auth_lifecycle_regression_test.dart`。
- **PREF-01**：每次设置保存捕获独立快照并串行写入；只由最新保存结果发布错误，销毁后不再通知监听者，已排队的写入仍完成。重新读取等待已排队保存完成；旧读取的成功或错误不得覆盖更新的本机选择或重读结果。读取失败或关键路线/退出标记格式异常时，不能推断用户未主动退出，不初始化路线或自动恢复会话；登录页提供显式重读，成功后按保存路线/退出标记决定恢复。写失败可在登录页/外观页重试当前本机快照，不重新发学校认证。`rememberPassword` 仅持久化开关布尔值，实际凭据仅存于系统安全存储，未显式退出且再次进入登录页（如冷启动遇学校验证码挑战）时自动回填且不清空待作答验证码；显式退出立即切回登录页并在后台排他完成保险库清理，后续登录串行等待前序注销结束。回归见 `preferences_consistency_test.dart`、`display_preferences_file_store_test.dart`、`non_auth_lifecycle_regression_test.dart` 与 `session_health_and_scroll_regression_test.dart`；文件格式仍为 v1，不含凭据或学校数据。
- **READ-01**：呈现读取超时须结束调用方 Future 并释放重试槽；分区期限互相独立，旧完成不能清除新期限/强刷队列，迟到结果不能覆盖新快照。显式排队强刷在前一次等待结束后执行；图书馆上下文失效丢弃普通读取并清理旧显示；通用分区的持有者仍按账号/查询边界清理旧值。普通读取销毁后结束等待，已提交操作保持原持有者的有序回查，不把读取超时变成写重发。此期限属于 Dart 呈现等待，不取消 Rust/学校请求，也不改变业务缓存 TTL。回归见 `library_read_deadline_test.dart`、`refresh_section_test.dart` 与 `library_controller_test.dart`。
- 座位预约与签到二维码准备绑定服务实例和查询代次；座位确认后重查可提交状态，签到在课前 10 分钟窗口内核验未签到状态并按需获取实时签到码。上下文切换丢弃旧结果；座位已发起操作回查原持有者，回查失败不能变成自动重发。该客户端约束的合成证据见 `library_seat_mutation_context_test.dart` 与 `checkin_mutation_context_test.dart`，不替代学校真机验收。
- 预约操作确认随预约读取代次失效，即使新快照内容相同也须重新确认；销毁的控制器不能发起新写入；预约读取中、失败或旧快照状态禁用操作按钮，成功刷新后恢复。共享确认框只关闭自身一次。共享列表在窄屏/大字号下将附加信息放到副标题之后，不缩小系统字号；回归见 `mutation_dialog_test.dart`、`library_service_replacement_test.dart`、`library_controller_test.dart`、`apple_list_tile_layout_test.dart`。
- 学校规则 AUTH-01–06、DATA-01、WRITE-01–02 见 [API 当前约束](API.md#当前约束与证据等级2026-11-02)。协议变更同步修订表和回归后才刷新 [协议锁](protocol-contracts.json)。
- 下一次发布按 [Android 强制验收契约](ANDROID-RELEASE-CONTRACT.md) 与候选绑定的证据检查；“源码覆盖”不等于真实业务通过。

认证调试使用非生产的 `rust/crates/ginkgo_upstream/examples/auth_stage_probe.rs`，由 `network` feature 编译，默认只读匿名入口/验证码；真实提交另需 `--submit` 与私有 stdin 管道，单次提交后结束。输出白名单与临时图片边界见 [隐私](PRIVACY.md)，复跑及 UBAA 对照证据见 [本次实测](_audit/2026-11-02-webvpn-live-acceptance.md)。该工具不参与 App 初始化，不证明真实 Android 登录成功；错误关键词标签未命中必须保留“未知拒绝”结论。

## 2. Android 功能覆盖

手机一级标签为 **今天、课表、作业、图书馆、更多**。“更多”承载签到、成绩、博雅、研究生教务、研讨室、空教室及其他服务，常用服务可按账号选择 0–4 项；图书馆与研讨室按需进入各自系统，不在打开目录时同时登录全部系统。宽屏侧栏来自同一[功能登记表](../flutter/lib/workspace/workspace_catalog.dart)。

2026-11-03 离线回归修复：今天页本身首次显示、服务替换和本机计时不发签到读取，避免隐式进入认证链；用户点击查看签到或显式刷新后才读取并显示签到状态。签到专页与已显式启用的提醒流程保持各自既定语义。课表日期条按字号增高，容不下七个 48dp 目标时横向滚动，周日可达；相关证据见 [Beta.3–7 复核](_audit/2026-11-03-beta-regression-coverage.md)。

“只读”按业务副作用分类：认证或查询可能使用 POST，不等于预约/签到写入。“本机写入”不修改学校记录。以下均表示源码链路覆盖，不是当前网络可用性或真实账号验收承诺。

| 模块与 Android 覆盖 | 入口 | 读写边界 / 学校系统 | API.md 对应章节 | 本机数据与关键限制 |
| --- | --- | --- | --- | --- |
| 认证：登录、恢复、退出，自动/直连/WebVPN 路线 | 启动登录页；今天；设置→网络路线 | 认证操作；CAS / UC 及各业务会话 | [§1.1 流程](API.md#11-流程总览)、[§1.8 会话验证](API.md#18-会话验证登录成功的唯一判据)、[§0.3 路线约定](API.md#03-通用请求约定) | 设置显示最近确认的实际路线，与用户偏好分开。已登录时只切到同账号已验证的路线，不能验证时保留原会话。两份 Cookie 隔离并以 Android Keystore 加密，固定恢复期限不续长；密码保存另行选择。主动退出清理身份、Cookie、快照与保存的密码。主登录和网关验证码仍须本人完成。真实设备与学校侧验收尚未完成。 |
| 今天 / 课表 / 考试：正在或下一节、全天课程、周网格/清单、学期/周次/搜索/详情、多日桌面小组件、局部 `.ics`/WakeUp 导出与本机自建课程，存在数据时展示考试 | 工作台；课表标签 | 学校只读；本科 BYXT、研究生 GSMIS；工作台复用作业和本机待办 | [§2.1 本科身份](API.md#21-门户探测与身份判定)、[§2.4 周课表](API.md#24-周课表核心)、[§2.6 考试](API.md#26-考试安排)、[§3.3 研究生课表](API.md#33-课表数据核心) | 查询快照与当前筛选；手机默认周网格，可切换每日清单，宽屏保留周网格，搜索覆盖全周。上课时预告下一节课，时间重叠时提示冲突。课程和作业分区独立加载，刷新失败保留旧结果。今天页与作业页在同一账号工作区内共享同一服务的作业读取，清除查询缓存或换账号后隔离旧响应。回到工作台更新本机待办。Android 4×2 桌面小组件支持 `widget_payload_v2` 多日快照（当日下课自动预告明日课程并跨午夜滚动，登出清空）。支持局部勾选导出 `.ics` 或 WakeUp 兼容格式，以及按账号隔离的本机自建课程（学校刷新不覆盖）。新增与编辑的自建课程绑定学期，旧版无学期记录再次保存前沿用原显示范围。跨天刷新日常内容时不自动请求签到。近期时间线已删除，考试仅在有未早于学校今天的记录时显示独立卡片，加载、失败和成功为空均不占位。不为研究生伪造考试安排。 |
| 成绩：学期、原始成绩、均分/GPA、本机勾选/规则试算与出分差异提醒 | 工作台→成绩（或常用入口） | 学校只读；buaascore | [§4.2 查询](API.md#42-成绩查询post)、[§4.3 结构](API.md#43-响应结构) | 进程查询快照；失败保留旧结果。工作树新增纯本地均分/GPA 试算模式（支持手工勾选与声明式 JSON 规则预设，明确提示仅供参考）与仅存 SHA-256 摘要的本机学期出分基线对比（首次建基线不误报，发现新出分时在成绩页/今天页给出不含分数的轻提示，登出即清）。空成绩不证明非空成绩和汇总已核对，不把本地汇总当学校学业结论。 |
| 学校作业：SPOC 列表/详情、教师与身份上下文、近期截止；已提交不显示倒计时 | 作业标签；工作台近期作业直达 | 学校读取 + 用户确认文件写入（工作树）；SPOC | [§7.1 作业来源与只读详情](API.md#71-bbaa-原版作业实现对照2026-10-15) | 查询快照；按账号/系统保存课程隐藏选择，学生优先，已确认助教课程默认收起并排除个人待完成统计，未知归属不擅自排除。`rolesComplete=false` 明确显示作业结果不完整，不冒充确认空。日期仅与精确时间共用今天、24 小时紧迫和逾期展示规则，日期仅边界不用于提醒排程。希冀未迁移。工作树新增附件下载、提交限制/已提交内容读取；普通构建已开放个人文件上传/确认提交入口；先配置私有提交保护记录，未知只回查，真实写入未验收；小组及非文件作答不支持。见 [集成记录](_audit/2026-10-25-spoc-homework-integration.md)。正文/截止/提交时间可缺失，不补造。 |
| SPOC 学习：学生课程、公告/详情、根目录资料与测验只读列表（工作树） | 工作台可选常用入口→SPOC 学习；宽屏学业侧栏 | 学校只读；SPOC，不标读、不记录课程访问、不开始/提交测验 | [§7.1.4 学习只读扩展](API.md#714-spoc-课程学习只读扩展2026-10-26静态证据与实测分开) | 四个独立 gateway，native/demo 业务类型一致；资料/公告/测验分页显示，首次切页才读取对应分区，失败及旧快照分别保留，无个人分数字段时显示未知。UI 已接目录/面包屑/分页、显式栏目选择及主动文件保存/打开；Rust 逐层复核当前课程目录路径，未知层级拒绝。可选 Android 加密学习元数据快照默认关闭；本会话能力证据可由课程页信息按钮查看。静态取证、实测与构建分别记于 [本轮记录](_audit/2026-10-26-spoc-learning-integration.md)，未发布。 |
| 个人待办：增删改、完成、无截止/日期/精确北京时间、兼容历史来源记录 | 工作台个人待办；服务目录→待办 | 仅主动本机写；无学校待办服务 | 无独立上游协议；作业来源见 [§7.1](API.md#71-bbaa-原版作业实现对照2026-10-15) | 按账号保存 `tasks-<SHA-1(account)>.json`；v1 只读，发生有效修改时原子替换为 v2，损坏拒绝覆盖。当前已移除作业详情转待办入口，首页不重复预览历史学校来源条目，但保留已有数据与待办页访问；学校刷新不改写/删除个人待办。完成不等于学校提交；不提供跨设备同步或完整待办提醒。 |
| 课程签到：当天/历史、重复冲突合并、阶段反馈、签到码展示与保存、前台只读刷新、单课提醒 | 签到入口 | 学校只读查询、课前 10 分钟签到码准备与状态回查；iClass | [§7.2 签到状态](API.md#72-iclass-签到状态与手动提交写协议尚待真实验收) | 日期隔离快照；课程隐藏偏好与提醒已读摘要按账号保存。通过 `prepare_checkin_qr` 获取领域层编码的二维码矩阵（原始 URL 不跨 FFI），支持单张覆写保存至相册与状态只读回查，见 [本轮记录](_audit/2026-11-23-session-scroll-and-health-repair.md)。真机闭环及后台覆盖仍待验收。 |
| 图书馆：馆→区→时段→座位、当前/历史预约、公开人数、Android 扫码选座/签到；预约及入座状态管理 | 预约→图书馆座位（Android 含「扫一扫座位 / 图书条码」） | 学校只读 + 用户确认后单次预约/签到/返回入座/暂离/离馆/类型匹配取消；booking.lib 与图书馆公开网站 | [§5.2 查询与预约](API.md#52-业务端点全部-post-json)、[§5.3 加密](API.md#53-预约请求加密aes-cbc)、[§5.5 人数](API.md#55-官网实时空间数据公开只读)、[§5.6 状态操作](API.md#56-当前预约与座位状态操作前端静态取证写入未验收) | 分区/按页进程快照，历史每页 40 条；公共人数 Cookie 隔离，镜像未迁移 Apple 的 60 天趋势。Android 经 `PlatformActions.qrScanner` 扫码后由 Rust 白名单解析短链并只读核对状态，不直接调用自动落单接口；Windows 隐藏扫码入口。动作依明确资格提示、确认、单次提交和回查；真实写入与实机扫码未验收。本人借阅为下述独立只读模块，不复用选座 token；教学楼 CGYY 不是图书馆研讨室。 |
| 本人借阅（工作树，待真实验收） | 服务目录→本人借阅；宽屏空间资源侧栏 | 用户主动只读；OPAC 私人 Cookie 会话 | [§6.2 本人借阅](API.md#62-本人借阅与隐私) | 独立 gateway，按需查询、逐页读取，失败与确认空分别呈现；离开栏目/后台/换账号清除页面记录，不持久化、不提醒、不续借。认证入口为公开配置与静态证据，App 实际认证、非空字段与多页仍待验收。见 [记录](_audit/2026-10-26-library-loans-integration.md)。 |
| 图书馆云打印（工作树，待真实验收） | 图书馆页快捷入口；服务目录→图书馆云打印；宽屏空间资源侧栏 | 学校只读（队列/预览/打印点）+ 用户确认后单次写（文档上传入队/队列删除）；`print.lib.buaa.edu.cn`（`cloud_print_http.rs`） | [§6K 图书馆云打印](API.md#6k-图书馆云打印printlibbuaaeducn工作树读写实网写操作待真机验收) | 独立 `CloudPrintGateway` 与隔离打印站 Cookie 会话；支持单文件 ≤ 32 MiB 文档/图片上传、可选本机零依赖 JPEG→PDF 封装、逐页 PNG 预览、队列删除及打印点状态只读。本地文件确认后逐个读取，删除结果不明时需刷新队列核实。上传与队列读取解耦，队列慢响应不阻塞上传；仅入待打印队列，不接充值或扣费写操作，文件内容、预览图与打印站 Cookie 仅内存不落盘。真实账号读写待真机验收。 |
| 北航云盘（工作树一期实网接入，待真实验收） | 服务目录→北航云盘；网费与流量页快捷入口；云打印页选文件入口；宽屏校园侧栏 | 学校只读（配额/四类库/分页列举/目录统计/全盘搜索/收件分享/≤100 MiB 下载）+ 用户确认后单次写（建目录/改名/移动/复制另存/删至回收站/秒传及 ≤100 MiB 单文件上传）；`bhpan.buaa.edu.cn`（`bhpan_http.rs`） | [§6L 北航云盘](API.md#6l-北航云盘bhpanbuaaeducnanyshare-7063工作树一期实网读写实网操作待真机验收) | 独立 `BhpanGateway`、`NativeBhpan` 与隔离 Direct CAS → AnyShare OAuth2 + 匿名分享 `link_token` 会话（均仅驻 Rust 内存按账号代次隔离，不跨 FFI 不落盘）；复用冻结 `GET`/`POST` 传输零改动 `network-freeze.json`，支持秒传与官方 Web 单文件 `POST multipart` 上传（≤ 100 MiB）、隔离裸对象下载及云打印直印联动。本地上传整批固定至确认的目录，删除结果不明时需刷新所在目录核实。个人库固定直连守卫（WebVPN 下阻断个人库并保留公开分享），默认 `ondup=1` 不覆盖同名项。真实账号读写待真机验收；>100 MiB 分片 `PUT` 与我的分享改删留作二期。 |
| 公开查书与馆藏：关键词、相关度/出版年/题名排序及升降序、Android 扫 ISBN 条码、按需查看复本 | 图书馆→查书目与馆藏 | 匿名公开只读；OPAC，与预约会话隔离 | [§6 目录与馆藏](API.md#6-图书目录馆藏与本人借阅2026-10-23-部分只读验证) | 只消费领域投影；Android 仅当 `qrScanner` 可用时展示扫条码按钮并校验 13 位 `978`/`979` ISBN 后填入检索（Windows 自动隐藏）；馆藏原文状态，不将计划馆藏或未知状态伪造成可借；不含本人借阅、续借、预约。 |
| 校园卡余额（工作树，待真实验收） | 服务目录→校园卡；宽屏校园侧栏 | 用户主动只读；航财通与北航统一认证 | [§6E 校园卡余额](API.md#6e-校园卡余额官方前端与脱敏结构真实-app-验收中) | 独立 `CampusCardGateway`，点击才读取；金额默认遮挡，失败仅在本页保留旧值；离页/后台/换账号清除，不持久化、不轮询；不含银行卡、消费明细、充值或挂失。真实回跳与金额一致性未验收。 |
| 财务收入（工作树，待真实验收） | 服务目录→财务收入；宽屏校园侧栏 | 用户主动只读；网上财务综合信息系统 | [§6H 财务收入查询](API.md#6h-财务收入查询网上财务综合信息系统工作树只读待真机验收) | 独立 `FinanceIncomeGateway`，按需读取助研津贴、助学金与劳务费记录；金额默认遮挡，白名单剥离证件号与银行卡号；离页/后台/切账号立即清除内存，不持久化、无资金写操作。 |
| 网费与流量（工作树，待真实验收） | 服务目录→网费与流量；宽屏校园侧栏 | 用户主动只读；统一信息门户与网络自助服务 | [§6I 门户个人指标与网费流量](API.md#6i-门户个人指标与网费流量统一门户与网络自助工作树只读待真机验收) | 独立 `NetworkAccountGateway`，按需读取网费余额、门户个人统计指标与校园网流量（含套餐可用流量 1024 进制折算）；金额默认遮挡、支持局部成功提示，离页/后台/切账号清除内存，不接入充值写操作。 |
| 课程评教状态（工作树，待真实验收） | 服务目录→课程评教；宽屏学业侧栏 | 学校只读；SPOC 评教系统，不接提交 | [§6J 课程评教状态查询](API.md#6j-课程评教状态查询spoc-评教系统工作树只读不接提交待真机验收) | 独立 `TeachingEvaluationGateway`，只读检查本学期评教任务、总课程数与已评/未评明细（5 分钟进程快照），提供官网入口交外部浏览器完成实际评教，物理排除评教提交写接口。 |
| 就业活动（工作树，待设备验收） | 全部服务→就业活动；宽屏校园侧栏 | 匿名公开只读；学校就业网，不接报名 | [§6G 就业活动月历](API.md#6g-就业活动公开月历工作树只读) | 按月读取宣讲会与双选会，显示校区、地点、时间、类型、状态原文和同步时间；5 分钟进程缓存，失败保留旧快照，不推断 `status` 语义；公开请求不携带账号 Cookie。 |
| 学术文化（工作树，待设备验收） | 全部服务→学术文化；宽屏校园侧栏 | 匿名公开只读；学校官网，详情交外部浏览器 | [§6F 学术文化](API.md#6f-学术文化公开列表工作树只读) | 分别显示发布日期和活动时间、地点与官方详情；按当次总页数读取倒序分页，失败保留旧快照，不做全站镜像。 |
| 校车时刻表：分方向班次、计划可乘人数、官方页面入口 | 服务目录→校车时刻表 | 公开只读；学校公开页面 | [§6C 校车](API.md#6c-智慧校车脚本静态本人查询页面观察未购票) | 不代理购票、不显示实时余票，临时调整以官方为准；源码接入不等于已公开新包。 |
| CGYY：校区/场馆/容量、日期空档、订单详情、门锁密码、审批与保守取消资格、手动拼图预约/取消、显式核对解锁 | 预约→研讨室；我的预约/门锁密码/预约表单分入口 | 学校只读 + 用户主动写；教学楼 CGYY，固定直连 | [§6B 协议与客户端保护](API.md#6b-教学楼研讨室cgyy前端ubaa-协议移植真实写操作未验收) | 查询快照、内存挑战/核对凭据与持久最小 pending 标记，详见下文。门锁码无快照、仅手动刷新；用途读取失败可用 UBAA 内置列表。后台读成功不能解除保护；最近 20 条不是完整历史，空列表不证明未落单；真实预约/取消和门锁码仍未验收。 |
| 空教室：校区/日期/节次、楼栋与搜索、分页展示 | 预约→空教室 | 学校只读；校园应用空教室系统 | [§6A 空教室](API.md#6a-空教室源码已核对真机待验收) | 查询快照；本机每页 50 条不代表上游分页。失败和无空教室分开；空闲查询不占用教室、不保证现场可用。 |
| 校园通知：列表、摘要、原文链接 | 工作台→校园通知 | 公开只读；学校新闻网 | [§7.3 只读盘点](API.md#73-2026-10-18-教育系统只读数据盘点)、[附录 A 通知来源](API.md#附录-a已验证-url-总表) | 进程快照；原文交外部浏览器。校园通知列表不同于下述 Android 本地提醒；未接入学校通知推送。 |
| 博雅：课程目录、已选、统计、详情（含白名单内嵌图片预览/保存）、多维持久化筛选、本机课表冲突提示与开抢提醒 | 工作台→博雅 | 学校只读；BYKC | [§7.3 教育数据索引](API.md#73-2026-10-18-教育系统只读数据盘点)（详细字段由该节指向 EDUCATION-DATA-MAP） | 三部分独立快照与懒加载；Rust codec 白名单提取 `courseDesc` 内嵌图片（仅允许 `https://`、升级 `bykc.buaa.edu.cn` 与受限内联 `data:image/*`）并清洗 HTML；本机支持按账号持久化状态/类别/校区/签到配置多维筛选、与已加载周课表/已选博雅的严格区间冲突提示及开抢前 5 分钟写入本机待办提醒；未接入选课、退课或博雅签到。 |
| 研究生教务：学籍、执行报告，要求/已获/待考核/缺口、类别/课组与课程筛选详情 | 工作台→研究生教务（学分地图同页，无重复入口） | 学校只读；GSMIS | [§7.4 执行报告](API.md#74-培养方案执行报告结构化类别课组)、[§3.3 排课](API.md#33-课表数据核心) | 学籍和报告独立快照/独立失败；严格执行报告学分地图嵌入同一教务页，旧 ID 仅作兼容别名。未知不补零、分层不累加，待考核不计已获；成绩/考试组合尚未齐，不代替教务认定。 |
| 设置 / 提醒 / 更新：显示阅读、7 组强调色、减少动态效果、账号隐私、通知后台说明、诊断、更新下载 | 工作台页头设置；服务目录→设置 | 本机配置；更新访问 GitHub Releases/门禁清单，非学校系统；不自动预约或签到 | [Android 更新源](API.md#android-镜像更新源2026-10-20)、认证路线见 [§0.3](API.md#03-通用请求约定) | 保存外观、常用入口、提醒开关与已读摘要；Android 作业截止前 48/24 小时及单课提醒为非精确本地通知，依权限和系统调度，不承诺后台常驻/准点。更新支持暂停/续传及哈希/包名/版本/证书校验，安装交系统确认；启动新版轻提示不自动下载，最低版本门禁读取失败放行。不含远程业务代码热更新。 |

### 本机数据的共同边界

2026-11-03 会话对齐：Android 加密快照 v2 保存实际 Direct/WebVPN 路线；旧 Automatic 快照不能确定实际路线，保留密文并等待手动登录，不后台试密码。登录表单、验证码、票据与业务保持同一路线，业务失效先复核 UC。有效 Cookie 恢复不依赖可选密码条目读取成功；读取失败只返回 remembered=false，不删除密码或重新认证。详见 [API §1.8](API.md#18-会话验证登录成功的唯一判据)、[离线对照](_audit/2026-11-03-offline-session-parity-and-agent-review.md) 与[并发生命周期回归](_audit/2026-11-03-session-lifecycle-candidate.md)；合成回归未使用真实账号或学校请求，不等于真实验收。

- Rust 镜像查询使用[进程内快照](../rust/crates/ginkgo_upstream/src/services/cache.rs)，通用 TTL 为 300 秒、每个缓存最多 32 个键；刷新失败可带旧值与错误，不延长原成功时间。不要将 Apple 的磁盘缓存/保留天数直接套用于 Android，也不要把它当跨重启离线数据库。
- [个人待办存储](../rust/crates/ginkgo_core/src/tasks_store.rs)、[课程范围](../flutter/lib/shared/course_visibility.dart)、[提醒已读/开关](../flutter/lib/shared/reminders.dart)、[常用入口](../flutter/lib/workspace/workspace_shortcut_preferences.dart)与按账号隔离的本机扩展存储（[LocalFeatureFileStore](../flutter/lib/infrastructure/local_feature_file_store.dart)：博雅筛选、成绩试算预设、自建课程与仅存 SHA-256 摘要的出分基线，后者登出即清）是独立本机数据。账号摘要只用于隔离命名，**不是加密**；不能将个人数据或 CGYY 保护标记当普通查询缓存随意清除。
- 不落盘密码明文、明文 Cookie、业务 token、验证码答案或原始学校响应；Android 当前允许独立 Keystore 密文会话快照，范围和撤销规则见 [隐私说明](PRIVACY.md)。错误、旧缓存、已确认空结果、部分成功分开显示；有缓存不代表权限或会话仍有效。

工作台、作业列表和详情在可见时按北京时间更新截止提示，回到前台时重新核对。倒计时本身不发起学校查询。

云盘和云打印的删除保护会在发送前写入本机。重启后若提示待核实，请刷新原目录或待打印队列。只有刷新后条目仍可见时，才允许再次确认。刷新不会自动重发删除，存储不可用时操作不会发出。

## 3. 本地应用接口分层

[contracts.dart](../flutter/lib/application/contracts.dart)只导出 DTO；[application/mirror_service.dart](../flutter/lib/application/mirror_service.dart)定义 Session / Academic / CheckIn / LibrarySeating / LibraryCatalog / Shuttle / Bykc / Graduate / Notice / Cgyy / LocalTask 等独立 gateway；[learning.dart](../flutter/lib/application/learning.dart) 独立定义课程/公告/资料/测验只读能力，`LearningRead<T>` 携带旧快照与失败元数据。页面只消费本地投影，不解析学校原始响应或读取 token。[NativeMirrorService](../flutter/lib/infrastructure/native_mirror_service.dart)负责 FRB 调用，Rust core 编排、upstream 适配学校协议。

CGYY 写能力单列为 `CgyyBookingGateway.executeCgyy(Map<String, Object?>)`，不因具备 `CgyyGateway.cgyy(...)` 的只读能力就自动获得写权限。只读接口的 `kind` 为 `venues` / `day` / `orders` / `order` / `lockCode`，与下列命令的 `action` 不混用；`order` 的 `siteId` 传订单 ID，订单详情和门锁码不走查询快照。

R-19 迁移后桥接全部返回类型化 DTO：只读命令返回 `CgyyLoadResponse`（五个 `kind` 各占一个可空形状字段，互斥），写命令返回 `CgyyActionResultResponse`。**返回类型不代表调用没有副作用**；`executeCgyy` 同样可能写学校系统。学校响应到 DTO 的净化投影在 Rust 端完成，Dart `infrastructure/cgyy_decode.dart` 只做 DTO → 呈现模型投影；错误通过 DTO 的 `failure` 字段表达，不能只按 `state` 处理错误。参见 [bridge DTO 与命令入口](../rust/crates/ginkgo_flutter_bridge/src/api/live/cgyy.rs) 与 [Dart 解码](../flutter/lib/infrastructure/cgyy_decode.dart)。

## 4. CGYY 本地 JSON 契约

以下为当前源码契约，不是另起一套学校端点。依据为领域 [cgyy_booking.rs](../rust/crates/ginkgo_domain/src/features/cgyy_booking.rs)、[cgyy.rs](../rust/crates/ginkgo_domain/src/features/cgyy.rs)、core [命令编排](../rust/crates/ginkgo_core/src/application/cgyy.rs)、upstream [写流程](../rust/crates/ginkgo_upstream/src/services/cgyy_booking_service/mod.rs)。

### 4.1 信封与账号绑定

每次传入一个 JSON 对象。`action` 为下表字符串；动作参数保持 **snake_case**。Rust 的 `rename_all = "camelCase"` 作用于枚举动作名，不会把 `challenge_id` 等字段变成 camelCase。

```json
{
  "action": "status",
  "storage_root": "/absolute/application-support",
  "expected_account": "sy2501001"
}
```

上例账号与目录均为合成占位，调用端不能照抄路径。

- `storage_root`：正常 Android gateway 每次注入 `getApplicationSupportDirectory().path`。core 仅对 `options` / `review` 允许省略；其他动作，**包括 `status` 与 `acknowledge`**，必须提供绝对路径。字段存在时必须为非空字符串；不存在与 `null` 不等价。
- `expected_account`：正常 gateway 必须绑定非空发起账号并注入每次调用；core 兼容入口可省略，但存在时须为非空字符串。它只是前置条件，**真实归属始终由 Rust 已认证会话派生**，不能用调用者账号指定存储归属。绑定不匹配在文件/端口操作前返回会话失效；业务过程中另复核账号与身份代次，拒绝旧页面迟到回调作用于新账号。
- FFI 对整次命令持全局写门禁，service 另做 single-flight；文件同步锁不跨 `await`。直接并发调用 core 的消费者也需要自己的整流程串行门禁，不能认为 marker 已提供跨进程事务。

### 4.2 动作与参数

下表参数均在信封顶层，唯 `prepare.booking` 为嵌套对象。正常 gateway 仍统一附带上述两个信封字段。

| `action` | 业务参数 | 本地结果与副作用 |
| --- | --- | --- |
| `status` | 无 | `ready` / `uncertain`；查询本机/内存保护状态，不发送学校预约。磁盘标记存在或损坏时优先返回 `uncertain`，不因状态端口失败而忽略磁盘保护。 |
| `options` | `site_id: i64`、`date: string` | `options` + 可选项；读当日空档和用途，即使保护中也可读取，不清 marker。 |
| `prepare` | `booking: BookingRequest`（见下） | 复核空档后创建学校草稿并取人工拼图，返回 `challenge`；**不是纯只读预览**。core 先持久写 marker，再调用业务端口；已有标记时不新开流程。 |
| `submit` | `challenge_id: string`、`x: i32` | 消费一次性挑战，人工验证后再复核空档，单次提交并回查；可能 `accepted` / `rejected` / `notSubmitted` / `uncertain` 或桥接失败。 |
| `cancel` | `order_id: i64` | 强读订单与资格后单次取消并回查；可能 `accepted` / `notSubmitted` / `uncertain` 或失败。core 在派发业务端口前先建 marker；保护中不继续写。 |
| `review` | 无 | 绕过快照强读最近 20 条，返回 `reviewRequired` 与 `review`；只生成一次性核对凭据，不解除保护。 |
| `acknowledge` | `review_id: string` | 用户展示核对并明确确认后解除本机保护；外部最终返回 `ready`。本文简称 ack，但**实际 action 不是 `ack`**；它不发送学校预约/取消，也不重发上次请求。 |

`BookingRequest` 所有字段均必填，没有省略默认值：

| 字段 | JSON 类型 / 当前约束 |
| --- | --- |
| `site_id`、`space_id`、`purpose_type` | 整数（Rust `i64`），均大于 0；来源为当前可选项，不自造 ID。 |
| `date` | 字符串，`yyyy-MM-dd`，须为合法日期。 |
| `time_ids` | 整数数组，1–12 个正整数、不能重复；同一空间的已确认可用时段，实际空档仍由 Rust 重读复核。 |
| `phone` | 字符串，11 位 ASCII 数字；不能按 JSON 数字传递。 |
| `joiner_num` | 整数，1–100；这是本地格式门禁，不表示场地容量或学校保证接纳。 |
| `theme`、`activity_content`、`joiners` | 字符串，去空白后非空，各自 UTF-8 字节长度不超过 8000。 |
| `philosophy`、`off_school` | JSON 布尔值；不传字符串 `"0"` / `"1"`。 |

### 4.3 结果字段与状态语义

命令 `payload` 解码为 `CgyyActionResult`：必有 `state: string`、`message: string`；`options`、`challenge`、`review` 无值时**省略**，不输出 `null`。

- `options = { choices: [{ space_id, space_name, time_id, time }], purposes: [{ id, name }] }`。ID 为整数，名称/时间为字符串。
- `challenge = { id, background, jigsaw }`：三个字符串，图像为 Base64；`id` 是本地随机不透明 ID。学校 token、预约 token、验证码 token/密钥和选择串留在 Rust 内存，不跨 FFI、不进入 marker。
- `review = { id, orders }`：`id` 是本地随机核对凭据；订单项必有 `id: i64`、`place/date/time/status: string`、`can_cancel: bool`，`order_status` / `check_status` 为可选整数，缺失时省略。审批码和资格属 live 投影；共享解析 v1 的历史五字段契约（`id/place/date/time/status`）不因此扩写。

| `state` | 必须保留的含义 |
| --- | --- |
| `ready` | 本机保护已就绪，不保证所选空档仍空闲，也不是学校预约成功。 |
| `options` / `challenge` | 已取得选择项 / 人工验证挑战，不代表预约已成立。 |
| `accepted` | 预约已查回相同订单 ID，或取消已查回目标订单取消状态；预约仍须查看审批，不能称“审批通过”。 |
| `rejected` | 当前写流程仅在明确拼图 `success=false` 时表示未提交预约；不能把通用 `BusinessRejected` 错误都转为该状态解锁。 |
| `notSubmitted` | 空档变化未提交，或取消资格不满足而未发取消请求。core 还兼容清理 `not_submitted`，但当前 service 输出为 `notSubmitted`。 |
| `uncertain` | 结果待核实；暂停新写入，仅回查，不自动重试。网络/认证/未知业务码/结构错误都不能证明未生效。 |
| `reviewRequired` | 本次强读已完成，等待用户在核对页展示并确认；不是已解锁。 |
| `reviewed` | service 内部确认成功状态；core 清 marker 后将其转换为对外 `ready`，不作为正常 UI 最终返回值。 |

未知 `state` 或桥接失败必须保守处理，不推断成功/可重试，不自行删除 marker。

### 4.4 TTL、持久保护与回查

1. **挑战一次性且仅在内存**：`submit` 在任何异步请求前取走挑战上下文。ID 必须相同，年龄超过 120 秒即拒绝（源码条件 `elapsed > 120s`），`x` 必须在 0–310；账号/身份代次必须仍匹配。失败或重复回调不能复用该挑战，重启后不能恢复挑战。此 TTL 是本地门禁，不承诺学校验证码寿命。
2. **核对凭据一次性、严格小于 120 秒**：每次 `review` 先废弃旧凭据，强读成功才签发新 ID，绑定账号与身份代次；`acknowledge` 要求 `elapsed < 120s` 且 ID 相同，成功即消费。页面拒绝 stale/失败/无 payload 的核对结果；必须展示本次订单、用户勾选并二次确认。普通订单读取、后台读取或缓存回退均不能替代此流程。
3. **最小 marker 无自动过期时间**：[PendingStore](../rust/crates/ginkgo_core/src/cgyy_pending_store.rs)文件为 `storage_root/cgyy-pending-<SHA-1(account 原始字节的小写十六进制)>.json`，内容严格只有 `版本 + 布尔值`：

   ```json
   {"version":1,"pending":true}
   ```

   不保存账号明文、订单 ID、日期、手机号、表单、图片或任何 token。采用新建排他、flush/sync；Unix 创建权限 `0600`。账号摘要不等于加密。读取限普通文件且不超过 256 字节、拒绝未知字段；格式错误、不可读、非普通文件都视为锁定，不能覆盖或绕过写入。
4. `prepare` / `cancel` 在业务端口前创建 marker；`submit` 可沿用合法现存标记，但损坏标记阻止提交，且仍需有效内存挑战。`challenge`、`uncertain`、错误或未知状态均保留 marker，退出/重新登录/重启不能自动消除。core 只在明确终态 `accepted` / `rejected` / `notSubmitted`（兼容 `not_submitted`）后清理，或校验 `acknowledge` 成功后清理；清理失败不能报告已就绪。有效核对确认也可尝试清理损坏的普通 marker，不能在校验前删除。
5. `review` 仅覆盖最近 20 条，尚无完整历史分页/门锁码；找不到目标须到学校页面核实，**空列表不是未提交证明**。确认仅解除本机保护，不改变学校订单，也不自动补交。
6. 取消前重新核对目标：已知 `order_status` 为 1 或 3、`check_status` 在 0–6、开始时间可解析且当前时间严格早于开始前 4 小时，才继续发送；未知值保守禁用。UI 的 `can_cancel` 只是提示，最终以 Rust 强读资格与提交后回查为准。

## 5. 维护方法

功能变化时同步更新本页的入口、读写边界、本机数据与限制，并核对 gateway、domain DTO、core 编排及 UI 消费者；不把未来计划写成现有功能。上游事实变化仍先在 API.md 补证据与修订，再更新本页链接；涉及写操作继续保持用户确认、单次发送、结果回查与未知结果保护。

本文仅据本机仓库源码整理，未访问学校网络、未发送真实写请求、未做真实账号验收，发布事实单列于版本发布记录。源码/合成验证与设备/真实业务证据分别查阅现有实施与审计记录，不在这里复制验收结论。
