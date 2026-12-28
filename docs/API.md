# BUAA Assistant - 接口文档（直连验证版）

## 当前约束与证据等级（2026-11-02）

本文是学校 HTTP 协议唯一事实源；学校事实、客户端恢复策略和一次运行结果必须分开。早期 ✅ 表示当时已核对的上游实现/样本，不表示今天所有账号和路线已验收。历史行号优先按固定 UBAA 提交和函数回查，不能以“源码这么写”证明学校接受了请求。Android 当前修复未完成真实登录/验证码全链验收；发布受 [强制验收契约](ANDROID-RELEASE-CONTRACT.md) 阻断。

| 不变量 | 强制约束 | 可执行证据入口 |
| --- | --- | --- |
| AUTH-01 | CAS 跳转、Cookie 存在或 HTTP 200 不单独证明身份；成功必须经过 UC 身份确认且匹配输入账号。新登录/冷恢复不以目录失败构造成功身份；CAS 提交链最终的明确错误不得被后续 UC 身份验证覆盖，UC 导航不套用 CAS 错误解析 | `auth/tests.rs`、`services/tests/session.rs` |
| AUTH-02 | 用户路线偏好、实际路线、学校身份、网关身份和业务 token 分开；取得 CAS 表单后固定认证路线；自动模式的安全业务 GET 仅在目标 WebVPN UC 验证同一账号后提交路线迁移，失败保留原身份且不额外自动提交密码；密码 POST 不由传输层重放；显式路线失败不能冒充切换成功 | `auth/session.rs`、`services/tests/session_protocol.rs`、`services/tests/automatic_route.rs`；合成请求转录，真实路线仍未验收 |
| AUTH-03 | 验证码绑定账号/认证代次/路线/ID/execution；答错使用学校新表单，旧答案失效。过期或刷新失败可显式 GET 恢复；未知提交不重发 | `session_service/gateway.rs`、`services/tests/session_protocol.rs`；合成回归不代表真实验证码验收 |
| AUTH-04 | 未选记住不持久化密码；Android Cookie 仅进独立 Keystore 密文；24 小时固定期限不因恢复/轮换延长；退出和新登录撤销旧身份。登录前设置路线与已登录工作区验证后换线是不同操作：后者不因探测失败删除原身份，不混用双路线的 Cookie。 | `services/tests/session.rs`、`auth/session.rs`；设备证据待补 |
| AUTH-05 | 学校与网关恢复分别冷却；明确凭据拒绝及需人工处理的认证提示 30 分钟、传输/服务暂时错误 60 秒；网关挑战即使过期也阻止后台重新认证 | `session_service/gateway.rs`、`services/tests/session.rs` |
| AUTH-06 | 公开读取不携带/导入认证 Cookie 或认证头，不改变账号实际路线；当前 Android 始终匿名直连 | `services/tests/campus.rs`、公开适配器回归 |
| DATA-01 | 成功空覆盖旧快照；失败保留旧成功时间，不延长 TTL；账号/查询变化拒绝迟到响应 | 各域 services 与 Flutter 状态机回归 |
| WRITE-01 | 写操作本人明确确认，单次提交后回查；超时/不明不自动重发；本机待办不等于学校已提交 | 各写服务回归；真实写入须本人验收 |
| WRITE-02 | 业务 token/session 拒绝先按本模块恢复；不把任何模块错误都升级为全局退出；签到不同未完成目标 ID 不任意合并代签 | library/checkin 服务回归 |

[协议锁](protocol-contracts.json) 绑定这些规则、源码/文档摘要及回归位置，门禁拒绝未同步漂移。刷新锁只确认审查范围，不提升学校证据等级。FFI-01/UI-01/PREF-01/READ-01 等本地契约在 [功能与协议索引](FEATURES-AND-PROTOCOLS.md) 定义，不冒充学校接口。

> **修订说明（2026-10-13）**：本版重写了旧版接口文档。旧版混杂了三类不可靠内容：
> (1) 把 UBAA 中转服务器的 `/api/v1/*` 路由当成了北航上游直连接口——本项目仅直连，这些接口全部不可用；
> (2) 若干端点（byxt `courseTable.do`、byxt `grade.do`、`opac/api.php`、`uc/api/uc/userinfo`）在任何已知实现中都不存在；
> (3) 部分字段名与真实响应不符。
> 本版所有 ✅ 标记的内容均从 UBAA（BUAASubnet/BBAA）仓库的**在用代码**逐条核对重写，行号引用以该仓库为准。
> **仓库名说明（2026-10-14）**：GitHub 实际仓库为 `BUAASubnet/UBAA`，本仓库文档沿用的「BBAA」是它的简称，二者为同一仓库；行号以 2026-10-13 核对的 main 分支为准，上游演进可能造成偏移（否定性断言尤其脆弱，见 §0.0 第 18 条）。

### 0.0 修订对照记录（旧版 → 本版）

| # | 条目 | 旧版内容 | 本版内容 | 证据 |
|---|------|----------|----------|------|
| 125 | §6D 阳光统计首次查询 | 恢复 UC 账号后直接访问 OAuth，实测返回模块需授权 | 查询前复用 §6A 已有校园应用激活 GET，不查空教室，不重发密码，不额外重试。共享网络和认证逻辑未改 | [2026-12-23 macOS 本人只读与回归](_audit/2026-12-23-exercise-and-notices.md) |
| 124 | §6D 阳光打卡与 TD、校园通知 | 阳光打卡仅有静态研究，校园通知只取新闻网 | 按官网统计字段接入只读查询，个人数据未验。新增教务部、研究生院、学生中心及体育部公开列表，逐来源缓存与重试 | [2026-12-23 公开页面、脚本与 Android 验证](_audit/2026-12-23-exercise-and-notices.md) |
| 123 | §6L 北航云盘实网一期零冻结接入与 `ondup=1` 契约修正（工作树） | 仅停留在领域规则与 Flutter `DemoBhpan` 仿真阶段，误将冲突拒绝写作 `ondup=2`，并假设所有单文件上传均需解冻 `PUT` | 依据 `bhpan.buaa.edu.cn` 官方 Web 前端包（`main.2582f47f.chunk.js`）与 `BUAASubnet/UBAA` 交叉实证，在零改动 `docs/network-freeze.json` 下完成北航云盘一期全栈实网接入（`codecs/bhpan.rs`、`adapters/bhpan_http.rs`、`services/bhpan_service.rs`、`api/live/bhpan.rs`、`native_bhpan.dart`）：隔离 Direct CAS → AnyShare OAuth2、匿名收件分享 `Set-Cookie: link_token:<id>` 提取、分页 `sub_objects`、全盘搜索、秒传 `predupload`/`dupload`、官方 Web 单文件 `osbeginupload(reqmethod:"POST")` + 裸 `multipart/form-data` + `osendupload` 及裸对象 `osdownload`（≤ 100 MiB）；同步修正同名冲突拒绝参数为 `ondup=1`（`ondup=2` 为自动改名）；>100 MiB 分片 `PUT`、流式盘读写与我的分享改删留作二期（需显式窄范围传输解冻） | 2026-12-18 `bhpan.buaa.edu.cn` 公开前端脚本取证与匿名 OAuth2/分享探测、`BUAASubnet/UBAA` 与 `fontlos/buaa-api` 对照、`fixtures/bhpan/` 契约样例、`bhpan_http`/`bhpan_service`/`native_bhpan` 全栈离线回归；真实校园账号读写待真机验收 |
| 122 | §6K 图书馆云打印与 §6L 北航云盘（工作树） | 仅保留历史官网链接候选，未记录云打印与云盘实网探测证据 | 新增 §6K 图书馆云打印（`print.lib.buaa.edu.cn` 隔离 Cookie 读写，零冻结文件改动）与 §6L 北航云盘（`bhpan.buaa.edu.cn` AnyShare `7.0.6.3` 2026-12-18 匿名探测实况、已部署/404 微服务清单与第一阶段合成领域/UI 契约；实网传输层 `PUT`/`DELETE`/流式扩展待显式解冻授权） | 2026-12-17/18 匿名实网探测、`BUAASubnet/UBAA` 对照、`cloud_print` 全栈合成回归与 `bhpan` 领域/核心/仿真 UI 回归；真实账号读写均待真机验收 |
| 121 | §5.2 / §5.6 图书馆桌贴二维码短链与 `index/subscribe` 座位 ID 字段（工作树） | 未记录桌贴二维码短链及 `index/subscribe` 的 `space`/`area_id` 字段 | 记录公开桌贴短链 `GET /reserve/s/<code>` 返回 `302 Location: /h5/#/booking?area_id=...&seat_id=...&t=...&m=...`，并从 `AppointmentItem` 静态取证 `index/subscribe` 携带 `space`（座位 ID）与 `area_id`；Ginkgo 仅白名单只读解析短链后复用 `Space/map`（含 `data.area.name`）/`Space/seat`/`index/subscribe` 核对并二次确认预约或状态操作，不自动调用 `/v4/space/qr_scan` | 2026-12-11 匿名 302 取证、`booking.*.js` / `AppointmentItem.*.js` 静态检查与 `library_qr.rs`、`library_http.rs`、`library_service.rs` 合成回归；实机扫码与真实写入仍待验收 |
| 120 | §6H / §6I / §6J 模块化只读扩展（工作树） | 缺财务收入协议；网费仅留入口候选；评教候选误记旧 `buaapj` | 新增 §6H 网上财务学生收入只读查询（`icw` → `chaxun.icw`）、§6I 门户指标与网费流量只读查询（`it.buaa` + `zfw.buaa`）、§6J 课程评教完成状态只读查询（`spoc.buaa.edu.cn/pjxt`）；全部采用窄端口隔离，不接资金或评教提交写操作 | `Auto-BUAA-icw`、`fontlos/buaa-api` 交叉核对及 `finance_http.rs`、`network_account_http.rs`、`evaluation_http.rs` 合成回归；真实账号仍待验收 |
| 119 | §7.2 iClass 二维码实测路径保护与旧写端点停用说明 | 未注明无 `/eschool` 扫码基准路径已真机验证及旧写提交停用 | 明确锁定 `http://iclass.buaa.edu.cn:8081/app/course/stu_scan_sign.action` 为维护者真机扫码实测可用格式，禁止凭外部参考库追加 `/eschool`；注明直接 POST `stu_scan_sign` 已停用（上游直接提交改走 `8181` `stu_auto_sign`），本端仅保留二维码展示与只读回查 | 2026-11-23 维护者真机扫码确认与多源对照 |
| 118 | §7.2 iClass 签到码接口与状态回查 | 客户端保存历史写端点说明 | 记录 `GET /app/common/get_timestamp.action` 时间戳字段、签到码参数格式与课程列表 `signStatus` 只读回查语义 | `checkin_http.rs`、`checkin_service.rs` 合成测试与 [本轮记录](_audit/2026-11-23-session-scroll-and-health-repair.md) |
| 117 | 冷恢复存储故障与后台提醒边界 | 会话读取/解密失败可能被当作无记录，冷恢复错误进入登录页；提醒仅前台发现新事项 | 存储错误保留为可重试故障；Android 独立后台命令使用同一路线 Cookie 副本并经 UC 验证，密码端口为空，不改前台持久会话；失败组保留计划。CAS、验证码、HTTP 与 Cookie 规则不变 | 用户明确授权的最小冻结例外；`session_restore_storage.rs` 旧实现红灯、`background_session` 严格单次 UC GET 转录；[本轮审计](_audit/2026-11-03-background-reminders-and-recovery.md)。客户端策略，不是新增学校接口或实网验收 |
| 116 | 继续移除自定认证控制流 | 初始 3xx 额外消费 Location；CAS 提交链终态非 200 直接返回服务异常；UC 导航提前按 CAS 错误查询中止；Cookie 按路径长度重排 | 初始 3xx 直接激活 UC；提交链先消费跳转、确认一次到期提示，再检查最终错误/401/参考表单标记，其他状态继续 UC；UC 导航不解析 CAS 错误查询；Cookie 按插入/轮换次序发送。撤销提交响应自动转新验证码挑战的自定分支 | 固定 UBAA `e8a397fc` 的 `login`、`followRedirectsAndCheckError`、`activateUcLogin`、`PersistentLocalCookieStorage`；[源码对照](_audit/2026-11-03-webvpn-captcha-source-comparison.md)。保留有界 HTTPS 导航、Cookie 安全作用域和 UC 身份匹配；未更改原独立捕获或伪造真实结果 |
| 115 | 用户指定统一按 UBAA 认证主链实现 | 验证码直接复用旧页提交，密码 POST 跟随页面 action，到期确认保留 action/query，UC 落地页非 200 直接中止 | 验证码作答前同路线 GET `/login`，优先保留传入 execution；密码固定 POST `/login`；到期确认使用当前请求 URL 去 query；UC 导航完成后查询 status，不以落地页状态/正文替代身份。撤销临时 Safari 回退，保持参考的 `ktor-client`/Keep-Alive | 固定 UBAA `e8a397fc` 的 `LocalAuthServiceBackend.login`、`followRedirectsAndCheckError`、`activateUcLogin`；[源码对照](_audit/2026-11-03-webvpn-captcha-source-comparison.md)。仅源码修订，测试未运行，独立捕获与验收状态未改；安全差异单列，不宣称引擎或全部行为逐字一致 |
| 114 | UC 激活导航与 CAS 错误解析的职责 | `21f2957e` 将 UC 激活 HTTP 200 正文套用 CAS 错误解析器，非空模板提示也会阻止后续身份验证 | 撤销该额外正文失败条件；后续按修订 115 对齐 UBAA，仍须 status 的有效身份且账号匹配，不将落地页当认证证据 | Beta.3 `32b6a1d6`、冻结 Swift `CasClient.activateUc`、固定 UBAA `e8a397fc` 的 `activateUcLogin` 均无该正文条件；[源码对照](_audit/2026-11-03-webvpn-captcha-source-comparison.md)。对应测试只修改源码、未运行；没有现场响应证明本次触发 |
| 113 | BYKC 明文信封兼容边界 | Rust 假定所有 200 响应均为 AES/Base64 密文，固定参考所接受的明文 JSON 信封返回 ChangedResponse | 保留密文解密，同时接受合法明文对象或 JSON 字符串包装的对象；仍严格验证 status 与 data，业务拒绝不当成功，结构不完整不当空结果；不重试请求 | 固定 UBAA `LocalBykcApi.kt::doCallApiRaw` 对解密失败保留 encodedPayload，再由 decodeData 校验；原 Bykc backend 合成响应及 `accepts_reference_plaintext_envelopes_without_hiding_failures` 修复前真实失败、修复后通过。[本轮复核](_audit/2026-11-03-beta-regression-coverage.md)。不是本轮实网取证或掉线归因 |
| 114 | BYKC `courseDesc` 富文本与内嵌图片 | 镜像直接透传 `courseDesc` 原文，含 HTML 与内嵌 `<img>` 群二维码/海报无法展示 | Rust codec `sanitize_course_desc` 按白名单提取 `https://`、规范化 `/...`、`http://bykc.buaa.edu.cn/` 升级及受限内联 `data:image/*;base64` 至 `summary_images`（拒绝 `javascript:` 与非白名单协议），并清洗 HTML 为可读纯文本；纯文本输入保持不变 | `rust/crates/ginkgo_upstream/src/codecs/bykc.rs` `course_desc_tests` 与既有 `fixtures/bykc/catalog-normal-v1.json` 回归（2026-12-03）；不新增上游请求 |
| 112 | 扩展完整认证、成绩与空教室实际请求对照 | 认证只比阶段；成绩/空教室未比较原 Ktor 工厂追加的头；手动重定向丢失协商头 | 固定参考实际捕获认证方法/URL/头/表单/Cookie，补 CAS/UC JSON Accept 与表单 UTF-8 字符集、成绩完整 Accept/字符集、空教室 UA/Accept；安全 GET 跳转只保留 User-Agent/Accept/Accept-Language，不转发认证与来源头。空教室 WebVPN 绝对回调仍保持当前认证路线；不复制参考成功后的额外直连密码事务 | UBAA `e8a397fc` 原工厂、LocalGradeApi、LocalClassroomApi 的实际合成请求；[覆盖复核](_audit/2026-11-03-beta-regression-coverage.md)。原八业务场景未改预期，新增独立 Kotlin golden；参考全测试存在五项时钟相关失败，未改称通过；不证明学校接受或真实故障根因 |
| 111 | 网络引擎、Cookie 与自动选路继续收敛 | 请求模型对齐未覆盖实际引擎默认头；Domain 不匹配退为主机 Cookie；Max-Age 从请求发出时计时；登录固定直连后业务不可达不能复用已有效的网关会话 | 对齐固定 UBAA Android OkHttp 在 JVM 本机执行的默认头和超时配置；拒绝不匹配 Domain，响应到达后计算 Max-Age；自动模式先在隔离 Cookie 副本验证目标 UC 同一账号，再迁移实际路线并保存。目标未认证不补交密码；切换后重建 iClass 业务认证，不跨路线重放旧 sessionId/loginName；保留更严格的 Cookie 路径边界 | 原客户端工厂 + 原 Cookie 存储 + CIO/Android OkHttp 两种实际引擎，本机 socket 差分；Cookie 过期与 Domain 修复前实际失败；[本轮证据](_audit/2026-11-03-network-transport-and-routing.md)。属于客户端行为与参考执行结果，不冒充学校现场原因或全协议一致 |
| 110 | 可选密码存储不阻断有效 Cookie 恢复 | UC 已验证同一账号后，读取可选密码条目失败仍使整个 restore 返回 CredentialStore，登录页无法使用有效会话 | Cookie 与密码继续独立：有效 Cookie 恢复不依赖可选密码读取；读取失败只使 remembered=false，不删除密码、不额外登录。同进程已验证身份的暂时 UC 故障沿用既有策略 | `session_protocol_valid_cookies_do_not_depend_on_optional_password_storage` 修复前实际失败、修复后直连/WebVPN 三类恢复分支通过；[完整生命周期记录](_audit/2026-11-03-session-lifecycle-candidate.md)。属于客户端故障隔离，不改变学校协议，不证明设备发生过存储故障 |
| 109 | UBAA 实际 Ktor 请求离线差分 | 静态复制模块头时未包含 ContentNegotiation 追加的 JSON Accept；签到使用另一 Accept；WebVPN 对空路径 Origin/Referer 补尾斜杠 | 固定 UBAA 源码、原依赖版本与 MockEngine 实际执行：本科探测/签到 Accept 为 application/json；本科 AJAX 与图书馆保留 Ktor 追加的 application/json；WebVPN 保留空路径与显式 / 的区别。六个合成读取场景修正前后请求均归档 | UBAA `e8a397fc` 的 `buildLocalUpstreamClient`、`applyScheduleHeaders`、`LocalSigninApi`、`applyHeaders`、`LocalWebVpnSupport.toWebVpnUrl`；[执行审计](_audit/2026-11-03-ubaa-executable-reference.md) 及 JSON 请求证据。只证明所列 MockEngine/HttpRequest 模型字段一致，不是学校当前接受、真实设备或全协议等价证据 |
| 108 | 离线对照表单、图书馆头及 UC 分类 | 普通表单遗漏有值普通输入；验证码带额外隐藏字段；图书馆 CAS GET 缺参考请求头；任意异常 UC 业务码触发会话失效 | 普通表单字段与验证码八字段按固定 UBAA 对照；图书馆 CAS GET 使用参考公共头；客户端仅将已观察的 `10600` 且 data null 分类为失效，其他未知响应不触发密码恢复 | 固定 UBAA `e8a397fc` 的 `LocalCasParser`、`LocalLibBookApi`；[离线审计](_audit/2026-11-03-offline-session-parity-and-agent-review.md)；§1.4、§1.8、§5.1。合成测试和客户端策略不证明学校当前响应或完整等价 |
| 107 | Beta.3 / UBAA 静态会话对齐 | CAS 链遇服务目标提前结束；自动偏好替代实际路线持久化；业务过期可直接提交密码；本科探测失败阻断 GSMIS | 恢复完整有界跳转；表单、验证码、会话快照绑定实际路线；学校与网关恢复先复核 UC；本科路径失败仍读真实 GSMIS 课表。仅明确 UC 会话失效才保留 Beta.3 的单次恢复；旧自动路线快照要求人工登录 | Beta.3 `32b6a1d6`；UBAA `e8a397fc` 的 `followRedirectsAndCheckError`、`ConnectionRuntime`、`resolveLocalBusinessAuthenticationFailure`、`withScheduleAccess`；[静态对齐记录](_audit/2026-11-03-static-session-alignment.md)。本轮未运行测试、构建、应用或任何学校请求，不证明故障已消失 |
| 106 | 就业公开月历匿名结构复核 | §6G 的实网字段证据主要来自 2026-10-28 | 2026-11-03 对 2026-11 月历匿名读取返回 HTTP 200、`state=1`、23 条记录；本次观察到的条目字段均为字符串。仅补当次结构证据，不扩大状态含义、分页或权限断言 | [i 北航研究中的公开查询](_audit/2026-11-03-ibh-static-protocol-research.md)；响应摘要及字段类型保留，未保存记录值，不修改适配器行为 |
| 105 | 空教室激活失败与策略拒绝 | 激活响应被忽略，仍查询业务；策略禁止可能被当会话过期 | 激活/查询均先判访问策略、登录页及非成功 HTTP；失败不继续业务查询，策略拒绝不冒充会话过期触发学校恢复 | §6A 既有端点不变；`classroom_http` 两项旧实现失败回归；[本轮复核](_audit/2026-11-03-protocol-and-release-review.md)。客户端失败策略修正，非真实登录/写入验收 |
| 104 | CAS 明确错误区域的完整读取 | 仅识别 div/span，首个空节点遮蔽后面的非空提示；p.errors 可被忽略并继续 UC | 与固定 UBAA 的 findLoginError 对照补 p.errors，并在已知错误/提示节点中跳过空占位。明确拒绝仍先于 UC 身份验证 | UBAA `155e8b56` `LocalConnectionAuth.kt::findLoginError`；`auth/cas.rs`、`auth/tests.rs` 两项旧实现失败回归；不证明本次真实 401 的具体提示或根因 |
| 103 | Android 凭据提交 401 的可作答挑战 | 401 在解析新验证码前直接结束，用户无法继续作答 | 仅凭据 POST 的 401、无错误原因或明确验证码提示，且同时有新 execution/验证码时返回新挑战；校验 CAS action，不自动重发。策略/凭据及其他明确拒绝保持错误 | 本次经 WebVPN 实测见 401＋CAS 表单/验证码/非空提示；具体提示未保留，不能宣称该补丁修复本次实网拒绝；`auth/tests.rs` 合成回归；[阶段诊断](_audit/2026-11-02-webvpn-live-acceptance.md) |
| 102 | 认证错误重定向与 UC 激活 | 只检查已请求的当前 URL；提交后跳向非登录目标时提前结束 CAS 链，UC 激活也可忽略错误查询继续验证 | HTTPS/已证实的安全 GET 目标解析后，先检查非空 exception.message 再跟随或判定服务跳转；UC 激活复用此跳转规则。重复参数取首个非空原因、只解码一次；空参数不误伤正常 ticket。原先附加的 UC HTTP 200 正文 CAS 解析已按修订 114 撤销 | §1.6 既有 LCA:670-673 规则与 `auth/redirect.rs`、`auth/tests.rs` 合成回归；不证明之前实网失败包含该参数；修订 114 尚未执行回归 |
| 101 | Android 密码到期确认的目标上下文 | 固定 POST 无查询参数的 LOGIN_URL，忽略提示页 action 并丢弃原 service 上下文 | 提示页声明 action 时解析其相对/绝对目标，并沿用 CAS HTTPS origin/默认端口/无 userinfo 校验；缺少或空 action 保留当前登录地址。只发一次确认且只携带新 execution 和 ignoreAndContinue，不重发密码；确认后新验证码保留新表单 | §1.5 的既有确认事件与客户端表单策略；`auth/expiry_tests.rs` 直连/WebVPN、重复参数、非法目标、重复提示、传输失败、新验证码合成回归；真实到期页面尚未验收 |
| 100 | Android 认证失败的证据与凭据保护 | 登录表单重显、GET/跳转 401 统一提示密码错误，恢复可误删保存凭据；不明认证提示一分钟后可能后台再试密码 | 原因不明的表单或凭据 POST 401 返回需人工处理提示，不判密码错误；GET/跳转/过期确认 401 归入口/服务问题。仅明确凭据拒绝文案保留凭据错误分类；有新验证码先返回新挑战。需人工处理提示也采用长冷却，未知失败不删除保存凭据或发布身份 | §1.6 的 UBAA 历史推断与当前客户端策略分列；`auth/tests.rs`、`services/tests/session.rs`、`session_service/gateway.rs` 合成回归；不证明上次实网失败原因，不新增学校端点/字段 |
| 99 | 协议/本地契约与发布证据约束 | 文档可与实现漂移，本地门禁/旧视觉记录容易被外推为当前可发布 | 以 AUTH/DATA/WRITE 和 FFI/UI 不变量区分学校事实与客户端行为；协议锁绑定源码、文档与回归。下一次 Android 发包前按候选绑定的真实使用证据验收，缺项拒绝签名发布流程 | `scripts/check-contracts.py` 及 10 项反向/正向回归；[发布契约](ANDROID-RELEASE-CONTRACT.md)；本项不改变学校端点/字段/成功码 |
| 98 | Android 验证码过期与刷新失败恢复 | 登录/网关挑战满五分钟后连刷新也被拒绝；刷新网络失败后页面丢失挑战 ID | 旧答案仍不可提交，但同账号、同代次、匹配旧 ID 的显式刷新可只发登录页 GET 取得新 execution；刷新失败保留不可作答的旧上下文供再次 GET，不自动重新提交密码或答案 | `session_source.rs::login_challenge`、`gateway.rs::read_gateway_challenge` 与过期/503 合成回归；当前学校真实挑战未验收 |
| 97 | Android 加密会话期限与恢复证明 | 快照重写刷新时间；UC 暂不可用时直接发布缓存身份；无保存密码也返回 remembered=true | 保持同一认证生命周期最初时间，Cookie 轮换和冷启动不延长 24 小时上限；冷启动 UC 校验失败保留密文但不发布身份；remembered 仅反映密码是否存在，不代表 Cookie 快照 | `PersistedSession`、`Identity::persisted_started_at_ms`、`SessionSource::restore` 与固定期限/503/不保存密码回归；Keystore 设备验收仍待完成 |
| 96 | Android 路线操作与登录退避 | 启动忽略 setRoute 的失败值；设置页将 signedOut+failure 当成功；登录拒绝退避被回退删除 | 先检查类型化 failure，失败不开始恢复、不保存新路线、不触发退出；设置事务结束才解除忙状态；连续明确密码拒绝从第 3 次起暂停 60/120/300 秒，网络错误与验证码挑战不计入；学校与网关各自对明确凭据拒绝冷却 30 分钟、暂时错误 60 秒，过期网关挑战继续阻止后台重新认证，等待显式刷新 | `main.dart::restore`、`SettingsPage::_changeRoute`、`LoginRetryPause` 与 widget 回归；均为客户端规则，不新增学校成功码 |
| 95 | §0.3 网关会话使用当次登录凭据（工作树） | `ensure_webvpn_session` 只从平台保险库取密码；用户未勾选“记住密码”时，校外被网关拦下的模块（签到、图书馆）直接返回会话失效，重试无效 | 登录成功时把本次使用的凭据仅保留在内存中，网关需要自建 CAS 会话时优先使用本次已验证的内存凭据、没有则读取用户选择保存的保险库凭据；退出登录、切换账号或登录失败即清除，从不落盘。端点、字段、成功码与写流程均未变化 | 2026-10-29 实测记录（开启“记住密码”时签到可自愈，关闭时全 App 不可用）[记录](_audit/2026-10-29-live-account-acceptance.md)；`services/tests/library.rs::the_gateway_is_opened_with_the_sign_in_password_when_nothing_is_stored` 合成回归 |
| 91 | §1.3 验证码 `type` 不参与可作答判断（工作树） | 客户端把 `config.captcha.type` 当作白名单，只有值为 `local` 才允许取图与作答；`local` 仅见于本仓库合成 fixture，无真实页面证据，其他取值一律返回“验证方式暂不支持”，连验证码图片都不下载 | `type` 只是标签：同一 `/captcha?captchaId=` 图片端点与同一对文本字段（`captcha`、`captchaResponse`）适用于所有取值，协议不按 `type` 分支。客户端改为：拿到 challenge 就取图，只有取到的内容不是图片（`ChangedResponse`）才判为不可作答；type 仅作诊断信息保留 | [§1.3](#13-验证码旧版文档缺失本节补全) 的 LCA:629-636、935-948、484-493 三条既有证据本身不含 type 分支；`cas::text_captcha_supported` 与 `login_challenge` 合成回归（任意 type 可作答、非 `local` 类型答案确实以双字段提交） |
| 90 | 图书馆公开页 TLS 补链作用域（工作树） | 只有 `space.lib.buaa.edu.cn` 使用随仓库附带的 GlobalSign 中间证书，`lib.buaa.edu.cn` 公开统计仍因缺链被归为网络不可达 | 两个同属 `*.lib.buaa.edu.cn` 且均只下发叶子证书的主机共用同一按主机作用域的中间证书；其他主机仍使用默认信任库，不降低 TLS 校验、不改变 Cookie 规则 | `openssl s_client` 缺链证据；`reqwest_transport` 主机白名单回归与真实公开统计复验 |
| 89 | 自动 WebVPN 回退、恢复隔离与匿名公开读取（工作树） | 未保存密码的会话在直连失败后仍切入无法认证的 WebVPN；匿名公开读取在 Automatic 下也会错误回退网关；网关认证失败还会通过共享冷却阻断其他直连模块 | 恢复原协议的有界自动回退：安全 GET 直连失败后允许一次 WebVPN 重试，未保存凭据时只报告需要重新认证，不扩大权限。学校直连与 WebVPN 的恢复失败分别冷却，验证码不再跨两类会话传播。网关被学校拒绝凭据或要求验证后不再自动重复提交密码：同一会话内后续恢复直接返回该失败，30 分钟内不再自动尝试，用户重新登录或显式切换路线可立即解除；避免连续密码提交触发学校风控，同时不会把网关永久锁死。网络中断、请求超时、网关 5xx 与响应结构变化属于传输类失败，只保留 60 秒冷却并在下次读取时重试，不会让图书馆、签到等模块长时间不可用。匿名公开读取始终直连且不携带/接收 Cookie，不使用网关。端点、TLS 和写操作不变 | `Session` 匿名路由、未记住密码回退、学校/网关独立冷却、网关失败不自动重试合成回归；2026-11-01 授权真实只读对照与接口耗时页证据 |
| 88 | §7.1 模块级认证失败与全局会话失效的分离（工作树） | SPOC 拒绝自己的 token、返回自身登录页或信封 401/403 一律按全局会话失效处理，页面提示“学校会话已失效，请重新登录”，并触发一次全局静默重登 | 判定分层：CAS 登录页仍属全局会话失效；模块自己的拒绝（401/403、非 CAS 的 HTML、SPOC 信封 401/403）归为模块级认证要求，不触发全局静默重登，界面提示该服务需要重新验证身份且其他功能不受影响。端点、参数与成功码均未变化 | [无障碍与认证范围记录](_audit/2026-10-30-accessibility-and-auth-scope.md#f1模块级认证反弹与全局会话失效的分离)；`auth::cas::module_refusal` 与 upstream 合成回归；学校跳转链仍需真实凭据取证 |
| 87 | 匿名公开读取与就业活动协议（工作树） | 部分公开只读适配器复用已登录会话的 Cookie 容器；就业月历协议只在修订摘要中出现 | 已迁移的 Android 公开只读适配器不发送、不接收 Cookie / Authorization / Proxy-Authorization，也不改变学校会话路线；就业月历的 URL、参数、字段、结构变化与证据边界完整登记于 §6G | [匿名公开入口复核](_audit/2026-10-28-student-services-public.md)；`Session::send_anonymous` 合成回归与公开适配器回归；未使用真实账号 |
| 86 | 工作台呈现与异步边界（工作树） | 聚合时间线重复信息；目录视觉重构破坏原 iOS 分组；服务替换可写入旧响应；CGYY fsync 阻塞 worker | 删除时间线，考试有内容才显示；恢复原 iOS 目录与二级搜索；服务替换丢弃迟到响应；CGYY 与待办阻塞写进入 `spawn_blocking` | [最终交互规则](UI-DESIGN.md#最终交互规则2026-10-28)；考试/目录/服务替换 widget 回归、bridge 与 CGYY 合成写回归 |
| 85 | §7.2 签到重复场次展示（工作树） | 同场次不同上游 ID 全部拆成独立行，已签到记录重复 | 仅未签到目标保留独立操作入口；已签到等无需操作的同场次记录折叠为一行，冲突仍待确认 | 本文件 §7.2；Rust 同 ID、不同 ID 未签到和四条已签到合成回归 |
| 84 | §1.9 Android 显式退出（工作树） | 退出等待上游登出 GET；工作区回调丢失；偏好写入阻塞登录页 | 退出改为本地身份/Cookie/快照/凭据清理，不再等待学校往返；补传工作区回调，先返回登录页再完成偏好写入。学校 SSO 服务端注销不作承诺 | 本文件 §1.9；Rust 零上游请求与 Flutter 完整退出 UI 回归 |
| 83 | §6F 学术文化公开列表（工作树，只读） | 数据源清单只有入口与字段候选 | 2026-10-28 匿名复核列表结构、活动字段、相对详情与倒序分页；工作树接入当次总页数计算、缓存、失败旧快照和合成回归。真实设备与原文对照仍待完成 | [公开入口复核](_audit/2026-10-28-student-services-public.md)；本文件 §6F |
| 82 | 就业活动公开日历（工作树，只读） | 候选接口仅留历史数据源清单 | 2026-10-28 匿名只读请求返回 HTTP 200、JSON `state=1` 和活动数组；工作树已接入 month 查询、缓存、失败旧快照和合成回归。`status` 语义、限流和真实非空设备验收仍待完成 | [公开入口复核](_audit/2026-10-28-student-services-public.md)；不推断 `status` 语义 |
| 81 | 安全加固与模块化接口 | 依赖存在可升级公告；个人待办默认文件权限偏宽；通用账号代次逻辑耦合 CGYY；主页 CSP 不完整 | `tokio` / `rustls-webpki` / `webpki-roots` 升级，个人待办 Unix 0600，账号所有者归回 session，主页补 `frame-ancestors` 与 Trusted Types；无学校端点、参数或成功码变化。`rsa` 的 RUSTSEC-2023-0071 无修复版本，保留并单列风险评估 | [安全加固记录](_audit/2026-10-28-security-hardening.md)；`cargo audit`、文件权限测试、CGYY/借阅/校园卡回归和完整基线 |
| 80 | §6E 校园卡余额（工作树，只读） | 只有入口候选和充值禁止范围，真实端点/认证待取证 | 航财通 `GET /api/campus_cards` → `GET /api/campus_card/balance?stuNo=...`；`channel=BUAASSO` 跳学校 SSO，业务 `type=401` 按会话失效；金额默认遮挡、仅内存、无银行卡/资金写操作。真实 App 回跳与余额一致性仍待验收 | [E1–E6 协议证据](_audit/2026-10-28-campus-card-balance.md)；官方前端、匿名 302/业务失败、用户脱敏结构确认与合成 fixture |
| 79 | §6.2 / §6C 用户日常入口 | 借阅官网落在通用桌面首页；校车外链直达 indexPage，CAS 引导路径未核对 | 借阅官网改为 `/mspace/reader/lendList`；HTTP 校车根址本次 302 到 CASLogin，HTTPS CASLogin 再跳学校 CAS，外链改走该入口；HTTP service 回程及应用内会话仍未验 | [借阅移动页复核](_audit/2026-10-26-library-loans-auth-followup.md#用户日常移动端入口复核)、[校车根址补充](_audit/2026-10-26-shuttle-auth-followup.md#用户准确入口补充根地址会进入-cas)；匿名 GET/静态代码、外链回归，不含真实认证 |
| 78 | §6.2 / §6C / §7.1 提交接续 | 借阅循环阶段不明、校车入口无授权、文本/URL/小组证据不完整 | 匿名 rosetta 可跳 SSO；办事大厅校车服务仍给旧 HTTP 根址；SPOC newup/newup1 共用组件，字段已定位但身份/后端处理/回查仍缺验；客户端上传显式失败不得因文件 ID 转为成功 | [借阅复核](_audit/2026-10-26-library-loans-auth-followup.md)、[校车入口](_audit/2026-10-26-shuttle-auth-followup.md)、[提交核对与回归](_audit/2026-10-26-spoc-submission-protocol-followup.md)；无真实登录或写入 |
| 77 | §6C 校车认证证据边界 | 一次 CAS 负结果被写成“确认不可接入” | 仅能确认当前认证入口未接通，不能排除存在独立授权入口；静态原文与智慧校车入口分开，不把静态容量当余票 | [本轮核对](_audit/2026-10-26-module-integration.md)：公开入口仍明确要求认证，未执行购票；Alpha.8 演示空态单独复现 |
| 76 | §6.2 本人借阅读取（工作树） | 只有不支持说明入口，App 读者认证入口缺证据 | 匿名公开 search_confs 确认 rosetta CAS 入口；独立只读模块接入受限跳转、当前账号查询和有界分页；非空/多页/认证失效仍待实网验收 | [接续记录](_audit/2026-10-26-library-loans-integration.md) E1–E4，官方 JS/hash 与公开配置；未使用真实凭据，无学校写操作 |
| 75 | §7.1.4 SPOC 学习只读协议（当前公开前端静态证据） | 新增候选缺公告/测验栏目上下文、资料下载照搬 GET，时间与得分字段未有依据 | 学生栏目树 GET 带 `sflx=2`；唯一公告/测验子节点 ID 分别用于 `sslmid`/`id`；资料权限 GET 与实际下载 POST 分开；公告不标读，测验不开始/提交，缺字段保留未知 | [公开前端研究](_audit/2026-10-26-spoc-learning-static-research.md)（bundle/chunk SHA-256、模块与调用链）；真实只读结果另行记录，不以静态/合成证明实网完整性 |
| 74 | §6C 校车客户端范围（当前源码，不是新增实网验收） | Android 仅公开页面外链 | `e149f90` 已接入应用内公开 HTML 时刻表投影，并保留官方来源入口；班次/运行时间/计划可乘人数分方向展示，不是实时余票 | 既有 §6C 官方公开页面来源；`adapters/shuttle_http.rs`、`codecs/shuttle.rs`、`shuttle_page.dart`；本轮只做合成回归，未执行学校查询或购票；该项目已随 Android Alpha.8 公开，实网余票仍未接入 |
| 68 | §6 目录与本人借阅 | 旧域404被泛化为没有参考／不能进入里程碑 | 新站space.lib的公开search/hot1/new/books/holdings匿名code0；holdings是内嵌JSON字符串；本人loans仅成功空态，非空／资格仍待验 | [2026-10-23审计](_audit/2026-10-23-ibuaa-protocol-research.md) §5，原站JS hash与响应类型投影 |
| 73 | §6 公开查书目与馆藏（已接入只读，实机验证） | 只有空间预约；图书目录／馆藏无客户端 | 匿名只读检索与馆藏复本接入：POST `/opac/search`（page1/size20、`all` 词项、`idx.opac`）、GET `/opac/bibs/{bibId}/holdings`；`data.holdings` 的 JSON 字符串在 Rust 内二次解码并有大小／深度／条数上限；`code===0` 才算成功，非零码报业务拒绝而不是空列表；本人借阅／续借／预约仍不接入 | 本文件 §6.1；`codecs/library_books.rs`、`adapters/library_books_http.rs`、`services/library_books_service.rs` 与合成回归；该主机证书链不完整（缺 GlobalSign R3 中间证书），以**按主机作用域**方式补链（其他主机与全局信任库不受影响、可回滚），实机检索与馆藏均已通过；**真实字段完整性、状态码语义仍未验收** |
| 72 | §6B CGYY 协议对齐（合成回归） | mine 固定 page1/size20；草稿 `weekStartDate` 直接用预约当天；草稿响应丢弃；验证码坐标只接受 ≤310 的整数；回查仅比对 id | 官方静态证据落地为**有界分页**（首请求 page0/size5，最多 4 页，短页／重复 id／totalElements 即停）、`weekStartDate` 取 day 响应的 `reservationDateList[0]`（缺失则省略该字段）、保留草稿 `tradeNo`、坐标按 `310*x/width` 归一且保留小数、回查需 id＋预约日期（＋有值 tradeNo）同时匹配；验证后额外 day 若轮换 token 则在任何 POST 前终止 | 官方前端静态证据 [§6B.1](#6b1-2026-10-23-官方前端静态修订未执行写)；`cgyy_http::read_orders`/`week_start`/`protocol_point` 与写流程合成回归；**真实学校写操作仍未验收** |
| 69 | §6B CGYY官方前端 | mine page1、weekStartDate/JSON/captcha字段未有官方链对照 | 官方移动首page0、day首项日期、info响应传递、分支显式null、repCode与330→310坐标均静态定位；未改实现／未写 | 同审计§7，CM/CR/CO/CV源身份与偏移；服务端生命周期仍未知 |
| 70 | §6C 校车 | 仅公开时刻表，余票协议无线索 | 官方站ShiftsSearch构造及保留座位／摆渡分支已定位，用户查询页12班与差异余票；完整单次网络形状／身份资格未验 | 同审计§6；REA页面AX，未购票／退款 |
| 71 | §6D 阳光打卡 | 未区分新增入口读写 | 记录查询静态已见，get包装可转POST；追加体育/艺术字段、先上传后clockin、公开开关与详情回查静态证据；下一阶段明确手动提交，点赞／打卡／上传本轮未调用，不归入全局只读刷新 | 同审计§8；YM1172/YH7abe/YS73d6/YA4c28/YD2860；不是成功接口样本 |
| 67 | 镜像 CGYY 只读会话恢复 | 核对/选项页遇过期业务token后一直复用，不能页内重试恢复 | 强读GET的401在账号/身份代次校验下最多renew一次；仅影响读取，预约草稿、验证码验证、提交和取消POST仍不重放。无新增端点/参数/成功码 | §6B、修订53既有GET恢复规则；`cgyy_booking_service.rs`与合成token过期测试；[Alpha.7记录](_audit/2026-10-23-android-alpha7-release.md) |
| 66 | 镜像 CGYY 写入闭环 | 仅进程内待核实布尔值；核对动作后台拉取即解锁，审批信息不完整 | 沿用 §6B 端点和成功码；写异常（含 HTTP 200 业务码 500）不视作确定未提交。账号级最小落盘标记先于请求、重启保留；强读最近 20 条展示后，凭账号/身份代次绑定、120 秒内一次性核对 ID 解除。保留读解析 v1 分类/五字段契约，live 额外投影订单/审批状态和保守取消资格；受理/查回不称审批成功 | `CgyyModels.swift:131–195` 既有映射；`cgyy_booking_service.rs`、core `application/cgyy.rs`、`cgyy_pending_store.rs` 合成 HTTP/临时文件测试；[本轮记录](_audit/2026-10-22-android-cgyy-write-flow.md)。无新增上游端点或真实写入验收 |
| 65 | 镜像 CGYY 与提醒 | CGYY 仅查询；镜像无定时提醒 | 沿用 §6B 的直连、签名、草稿 / 验证 / 提交 / 取消；镜像采用手动拼图，不自动识别；POST 单次、回查和不确定保护。课前十分钟门禁及截止前 48 / 24 小时提醒是本地产品规则，不是新增上游协议 | `CgyyClient.swift:141–274` / UBAA 既有取证；`cgyy_booking_service.rs` / 合成 HTTP 回归；[Alpha.6 记录](archive/mirror/MIRROR-ALPHA6.md)，真实写入未执行 |
| 64 | SPOC 课程归属 | 直接取首个账号角色，通用课程上下文未区分学生与助教 | 优先名称明确的学生账号角色，综合 `/kc/queryYhSflx?kcid=...`（课程中心主判定：`"1"`/`"6"` 教师、`"3"` 助教、`"2"` 学生）、`/kc/queryXskcListPage` + `/kc/queryZjkcListPage` 以及 `/jxkj/queryKclb` `juese`（`"1"` 教师、`"2"` 助教、`"3"` 学生）；未知或归属读取失败保留原作业，页面可查看非学生课程，不按名称删除 | [E1/E2 静态代码取证](_audit/2026-10-21-spoc-course-roles.md) 及 2026-11-26 SPOC SPA (`app.95f42076.js` / `chunk-80ae8e26` / `chunk-8631a358` / `chunk-0fca28e0`) 静态核验；iClass 归属仍待验收 |
| — | 镜像证据文档归档 | 验收记录位于 docs 根目录 | 将链接更新至 archive/mirror；不修改端点、请求、字段或成功码规则 | [历史索引](archive/mirror/README.md)，2026-10-21 |
| 63 | Apple UC 激活跳转兼容 | 已知 HTTP SSO GET 跳转仍被合并报为缺 Location | Swift 与 Rust 对齐：仅精确 sso.buaa.edu.cn /login 的 HTTP GET 跳转提升 HTTPS，保留原查询编码；未知不安全目标单独报错，密码 POST、TLS、Cookie 策略不变。无账号复查仍见同一跳转，不由此判断账号或 IP 限制 | [诊断追加](_audit/2026-10-21-auth-redirect-incident.md#再次报告与无账号复查)；CasClientTests 合成先红后绿；真实完整登录仍待用户复验 |
| 62 | UC 激活 HTTP SSO 跳转 | 假定认证跳转均为 HTTPS；桌面将不安全 scheme 同样报成缺 Location | 2026-10-21 真实单次登录及无账号 GET 均观察 UC 激活 302 到 http SSO /login；桌面 HTTPS guard 拒绝，镜像跟随 HTTP 后 UC status=10600。仅精确已知 CAS GET 地址提升 HTTPS，保留编码、Secure Cookie 和 TLS；不能据此归因早前 SPOC 500 或账号限制，修复后真实登录待验收 | [诊断记录](_audit/2026-10-21-auth-redirect-incident.md)；CasClient.swift::redirectURL；Rust auth/uc.rs / Cookie::matches |
| — | 镜像SPOC正文 | 对象/数组正文被按缺失展示 | zynr沿用原生String?契约，类型漂移拒绝并保留旧详情；缺失/null仍允许元数据与提交状态显示 | `SpocHomeworkClient.swift:42,216–233`；2份漂移契约、HTTP编码及应用缓存回归 |
| — | 镜像 2026-10-21 实网与详情类型 | 部分只读模块待真实账号；正文类型异常被当成缺正文 | Android 授权账号只读检查覆盖已接入模块及详情/历史/分段；空成绩、空已选/当前预约/订单保留空态。SPOC 正文对象/数组报结构错误并保留缓存；合法空正文不冒充请求失败 | [本轮验收](archive/mirror/MIRROR-ACCEPTANCE-2026-10-21.md)；`SpocHomeworkClient.swift`、UBAA `LocalSpocAssignmentDetailRaw.zynr` 可空字符串；2 份类型漂移合成 fixture 和先红后绿缓存回归 |
| — | 镜像研究生展示 | 课程与报告元数据共用文字行 | 明确课程标记及可选学分/学期，未知完成值不删除课程，缺学分不伪造0；无新端点 | `GraduateAcademicClient.swift:220–265`；合成领域与契约验证，真实验收仍单列 |
| — | 镜像博雅学习记录 | 仅课程目录 | 已选记录与累计完成统计分别读取/缓存，按北京时间学期范围查询已选；缺范围保留未知，统计零要求不伪造成欠缺 | `BykcClient.swift:38–63,212–251`、`BykcSemesterPolicy.swift`；EDUCATION-DATA-MAP §2.3 既有协议；本次镜像实网⚠️待验收 |
| — | 镜像图书馆历史 | 镜像仅当前预约 | 接入member/seat只读分页，type=1、page、limit=40；token恢复一次、按页快照；分页矛盾/漂移报错 | `LibraryClient.swift:392–453`；UBAA e8a397f `LocalLibBookApi.kt:247–258`；合成契约，⚠️历史实网待登录 |
| — | 镜像签到历史 | iclass只提供当天入口 | 同一get_stu_course_sched只读GET接受所选上海日期dateStr；镜像按日期隔离五分钟缓存、失败保留、快速切换丢弃旧请求 | `CheckInClient.swift:92–94,225–230,667`；UBAA `LocalSigninApi.kt:88`仅佐证参数名，不佐证历史日期真实返回；历史实网⚠️待本机登录 |
| 镜像会话勘误 | WebVPN头/图书馆登录 | 请求URL映射而Origin/Referer未映射；并发CAS；有网关Cookie即跳过认证 | 对齐Apple路由头映射；图书馆异步登录锁与锁内检查；显式网关挑战不能被预登录Cookie跳过；认证失败保留快照 | `Core/Network/UpstreamRoute.swift:93–99`；UBAA e8a397f `LocalLibBookApi.kt:187,305–332,365–371`；Android授权只读复验成功，未放宽TLS |
| 镜像时间勘误 | GSMIS时间方案 | 仅外层JCFADM | skjcList条目的JCFADM优先，外层兼容；再按DM匹配 | UBAA e8a397f `GsmisSchedule.kt:35–39,74`；`ScheduleParser.swift:117–121,306–312`；合成回归与Android时间字段完整性检查 |
| 镜像 CGYY | 教学楼场馆只读 | 镜像未迁移 | 公开场馆/直连SSO/签名/时段/最近20条订单迁移；host公开7个site可读，账号链路⚠️待完成 | §6B、修订53；CgyyClient.swift / CgyySigner.swift；不含写接口 |
| 镜像通知 | 公开通知列表 | 镜像未迁移 | 按现有HTML字段迁移最新5条/摘要外链；Rust host公开5条可读，Android实网/外链⚠️待完成 | §7.3五条既有证据；CampusNoticesClient.swift |
| 镜像研究生 | 学籍/执行报告 | 尚未迁移 | 按code=1与zxbg层级迁移；学籍白名单；报告失败回退课程池 | §7.4；`GraduateAcademicClient.swift`；真实镜像验收⚠️待完成 |
| 镜像 BYKC | 博雅课程目录 | 镜像仅纯过滤规则 | 迁移CAS/加密/配置/课程分页，只读，真实验收⚠️待完成 | `BykcClient.swift`；`EDUCATION-DATA-MAP.md` §2既有实测 |
| 镜像 2026-10-20 | SPOC 真实只读迁移 | 镜像仅合成列表 | 按既有协议接通认证、上下文、列表与详情；真实验收待本机登录 | §7.1 2026-10-18 实测；`SpocHomeworkClient.swift`；合成契约不替代上游证据 |
| 1 | GSMIS 课表请求体 | `ZC=10&XNXQDM=2025-2026-1&XH=<学号>&XQDM=1` | `ZC=&XNXQDM=<学期码>&XH=&XQDM=`（仅学期码有值） | `GraduateScheduleUpstream.kt:50-55` |
| 2 | GSMIS 学期码格式 | `2025-2026-1` | `\d{4}[123]`（如 `20251`），代码强校验 | `GsmisSchedule.kt:16` |
| 3 | GSMIS 用户探测 | `getUserInfo.do` | 删除（全仓库无此请求，身份判定由 byxt §2.1 完成） | 全仓 grep |
| 4 | 本科课表端点 | `GET courseTable.do?xnxqdm=` | `POST student/getMyScheduleDetail.do`，表单 `termCode/type=week/week` | `LocalScheduleApi.kt:106-121` |
| 5 | 本科学期列表字段 | `XNXQDM/XNXQMC/DQZC` | `itemCode/itemName/selected/itemIndex` | `Schedule.kt:13-19` |
| 6 | 成绩端点 | byxt `grade.do`（JSON） | buaascore GET+POST 同址，POST 表单 `xq/year`，响应 JSON `e/m/d` | `LocalGradeApi.kt:33-79`、`Grade.kt:57-73` |
| 7 | 成绩数据源 A | byxt 大写拼音 DTO | 该 DTO（`cxwdcj`/WID/KCM）为死代码，唯一在用源是 buaascore | `GradeService.kt:119` |
| 8 | 图书馆借阅 | `opac/api.php?url=loan`（当作可用） | 降级为 ⚠️ 待验证探索项 | 全仓无 borrow/loan 实现 |
| 9 | 第 6-15 节九大系统 | UBAA `/api/v1/*` 中转路由 | 全部移除并说明（§7），直连需另行逆向 | `BBAA/docs/tech/server-routes.md` |
| 10 | SSO 验证码 | 未记载 | 补全（§1.3：检测正则、图片端点、`captcha`+`captchaResponse` 双字段同值） | `LocalConnectionAuth.kt:832-834,629-636,935-948` |
| 11 | SSO 密码过期页 | 未记载 | 补全（§1.5：`_eventId=ignoreAndContinue`，仅跳过一次） | `LocalConnectionAuth.kt:894-907` |
| 12 | 图书馆鉴权头 | `Authorization: Bearer <JWT>`（想当然的标准格式） | `Authorization: bearer<token>`（小写、无空格） | `LocalLibBookApi.kt:275` |
| 13 | 研究生课表数据格式 | HTML 表格 | JSON（`jgList/rwList/jcfaList`，成功码 `"1"`） | `GsmisSchedule.kt:24-37` |
| 14 | **保留** | GSMIS 基址 `gsapp/sys/wdkbapp`、buaascore URL、图书馆 CAS 入口与 v4 端点、`ZZWBKJ_ZHIHUAWEI` 加密方案、CAS 表单流 | 原样保留，仅补齐细节 | 各对应文件 |
| 15 | SSO 登录表单字段 | `rememberMe=false`（硬编码） | 实测无此字段；改为「页面隐藏字段全量回传」通用策略 | 2026-10-13 登录页实测（§1.2 注记） |
| 16 | 图书馆加密密钥示例 | `"20261013" + "31016020"` | `"20261013" + "31016202"`（`20261013` 的逐字符反转，此前示例为笔误） | 反转逐字符核算；与 DEEP-ARCHITECTURE-REVIEW.md §3.4 一致（2026-10-14 勘误） |
| 17 | §1.2 注记 Swift 编码建议 | 「`URLComponents.queryItems` 默认行为即正确」 | queryItems **不**把 `+` 编成 `%2B`（`+` 是 RFC 3986 query 合法字符，原样保留；表单解码端当空格）——须组好 query 后对 `percentEncodedQuery` 再做 `+`→`%2B` 替换，或对值预编码 | Swift 行为实测 + RFC 3986（2026-10-14 勘误，原说法是错的） |
| 18 | §1.8 注记 userinfo 端点 | 「UBAA 代码中不存在调用（只有 status 与 login）」 | 上游 2026-10-14 HEAD 已新增调用（`LocalConnectionAuth.kt:765` `LocalUserServiceBackend.getUserInfo()`，直连链路在用）——否定性断言须注明核对日期 | GitHub main 分支复核（2026-10-14） |
| 19 | §3.1 注记 getUserInfo.do | 「UBAA 代码中无此请求」 | 限定为「**客户端直连链路**无此请求」；服务端 `ByxtService.kt:34` 预热逻辑会请求它 | 同上 |
| 20 | §3.3 学期起点反推引用 | 「GSU:42-68」 | `GsmisSchedule.kt:42-68`（GSU 的 42-68 行是请求构造，系文件误标） | GitHub 仓库复核（2026-10-14） |
| 21 | §5.3 Swift 实现注意 | 「kCCModeCBC 需手动处理填充」 | `CCCrypt` 直接开 `kCCOptionPKCS7Padding`（与上游手动 PKCS7+NoPadding 产出等价密文），无需手写填充 | CCCrypt 官方文档（2026-10-14） |
| 22 | §7.1 本项目作业 provider 状态 | Judge 已接入、SPOC 待实现 | 两个直连 provider 已接入；CUA 实测 SPOC 返回作业列表。当前希冀请求受 ATS `-1022` 阻断，SPOC 完整性和 Judge 仍待分别验收 | 本项目运行态与脱敏日志（2026-10-15） |
| 23 | §7.2 iclass 签到状态预研 | 仅 BBAA 代码参考 | 通过授权账号在 WebVPN 浏览器会话内观察只读 app 登录与当天课程查询：HTTP 200、业务状态 0，共 2 条记录，字段及 signStatus 取值已脱敏记录；原生直连跳转仍待验证 | 2026-10-15 浏览器只读观察；未保存原始响应 |
| 24 | §7.2 本项目签到状态实现 | 尚无客户端 | 新增只读状态客户端、按学号隔离的内存 session、业务拒绝时刷新并重试幂等 GET、阶段化脱敏日志、失败保留旧数据、今天页状态卡片、约 30 秒检查、状态变化提示与用户授权的系统通知；真实系统通知投递未验收 | `Features/CheckIn/*`、`TodayView.swift`、`MainView.swift`（2026-10-15） |
| 25 | §7.2 iclass 网络路线 | 只读状态查询仅直连 | 默认直连；遇到 TLS 握手失败时，按 UBAA 固定向量编码回退至北航 WebVPN。固定编码和模拟请求链有回归测试；2026-10-15 CUA 初次运行收到网关 HTTP 200 但未提取 loginName，2026-10-16 显式重建后 CAS 验证通过并读取到当天空课程状态；没有执行签到写入 | `WebVPNRouter.swift`、`CheckInClientTests.swift` 与脱敏运行日志（2026-10-16） |
| 26 | §7.2 iclass 手动签到 | 本项目未实现写操作 | 按 BBAA `LocalSigninApi.kt` 移植服务器时间、表单提交及 `stuSignStatus=1` 判定；新增独立侧栏入口、逐课程人工二次确认、提交后立即 GET 回查；代码级 mock 覆盖通过。**未对真实账号发送签到写请求**，上游参数/成功语义仍待人工真实往返验收；不自动重发 | `CheckInClient.swift`、`CheckInSummaryView.swift`、`MainView.swift`、`CheckInClientTests.swift`（2026-10-15） |
| 27 | §7.1 SPOC 作业时间 | Swift 未读取发布时间，截止解析不支持毫秒时区 | 对齐 BBAA `zykssj`（发布/开放）与 `zyjzsj`（截止）字段；时间解析增加带毫秒时区 ISO-8601 与本地日期格式。CUA 运行态中截止时间已恢复显示；新增解析与字段解码回归测试 | `SpocHomeworkClient.swift`、`HomeworkModels.swift`、`SpocHomeworkClientTests.swift`（2026-10-15） |
| 28 | §7.1 SPOC 作业详情与提交能力边界 | 本项目仅有摘要列表；提交路径未知 | 按 BBAA 原实现补齐只读详情：正文、教师、作业分值、发布/截止时间、提交状态/时间；接口契约仅暴露列表和详情。CUA 实测详情读取成功并显示教师、分值与日期；抽样作业正文为空，上游详情页明确提示查看原站点。未在原版 LocalSpocApi/SpocApiBackend 中发现作业上传/提交方法，故不臆造写接口，需以本人正常网页操作的脱敏 HAR 继续取证 | `BBAA/shared/.../api/feature/SpocApi.kt:11-15`、`LocalSpocApi.kt:34-38,202-220`、`LocalSpocSupport.kt:188-209`；本项目 `HomeworkViewModel.swift`、`HomeworkView.swift` 及只读 CUA 运行态（2026-10-16） |
| 29 | §2.6 考试安排实现状态 | 接口已记录，客户端未实现 | 新增本科考试安排查询、字段解析与课表内入口；研究生入口隐藏；mock 覆盖数字/字符串字段、排序、空列表和业务错误。尚待真实本科账号验收 | `ScheduleClient.swift`、`ScheduleParser.swift`、`ExamScheduleSection.swift` 与 `ScheduleParserTests.swift`（2026-10-16） |
| 30 | §7.1 希冀作业详情数据 | 客户端只提取截止时间和粗略提交提示 | 对齐 BBAA 详情页解析，读取开始/截止时间、满分、得分、题目级状态/分数及整体进度；多课程 mock 验证切课后详情归属与 query 参数；未触发写操作 | `JudgeHomeworkClient.swift`、`LocalJudgeApi.kt:268-280,743-822` 与 `JudgeHomeworkClientTests.swift`（2026-10-16） |
| 31 | §7.1 SPOC 提交/附件静态线索 | 仅知 BBAA 读接口，推定上游写协议未知 | 当前 SPOC SPA 静态 bundle 含 `POST /kczy/submitKcz2`（`application/x-www-form-urlencoded`）、`GET /kczy/queryFjList` 的 API 包装定义，以及编辑器通用上传路由。进一步静态检查未找到两个作业包装函数的页面调用：`submitKcz2` 与 `queryFjList` 只见定义、未见模块内调用，也不在该模块导出映射中。具体作业页面调用关系、字段、文件绑定与成功回查仍未确认；不发请求、不实现写入 | `https://spoc.buaa.edu.cn/spocnew/js/app.cf9bd4cf.js`（2026-10-16 公开静态资源，只读检查） |
| 32 | §7.1 SPOC 学期上下文 | 桌面端只保留作业项，查询后丢弃学期名称/代码 | 保留当前学期 `dqxq`（名称）与 `mrxq`（查询代码）到统一作业快照和本地缓存，并在页面显示。该上下文来自列表所用的当前学期查询，不单独用于推断学期是否完整 | BBAA `LocalSpocApi.kt:40-42,75-78`、`Spoc.kt:13-19`；本项目 `SpocHomeworkClient.swift` 与 `HomeworkModels.swift`（2026-10-16） |
| 33 | §7.1 SPOC 作业课程上下文 | 列表只解析课程 ID 用于课程名关联，随后丢弃 | 将列表记录 `sskcid` 保存为统一作业项可选 `courseID`，并纳入缓存；旧缓存缺该字段可继续解码。仅保留上游已返回的标识，不推断其为提交接口必需参数 | BBAA `LocalSpocApi.kt:50-62`、`Spoc.kt:21-34`；本项目 `SpocHomeworkClient.swift`、`HomeworkModels.swift` 及兼容性测试（2026-10-16） |
| 34 | §7.2 WebVPN 临时会话恢复 | 网关页返回后只能手动重启 App/重新登录 | 明确 WebVPN 会话仍只保存在进程内；iclass 回退识别到网关登录页时将会话状态标为不可用。仅在 Keychain 已有用户选择保存的凭据时显示显式重建按钮；无已存凭据不发认证请求，提示用户重新登录。无协议变更、不持久化 Cookie | `AppState.swift`、`CheckInViewModel.swift`、`CheckInSummaryView.swift`、`MainView.swift` 与回归测试（2026-10-16） |
| 35 | §7.1 SPOC 未知提交状态 | 列表将未识别 `tjzt` 映射为“待确认”后丢弃原值 | 保持 `UNKNOWN` 状态语义，同时将非空原始 `tjzt` 作为可选 `statusDetail` 缓存；卡片及详情展示限长来源状态，旧缓存无此字段仍可解码 | BBAA `LocalSpocSupport.kt:80-99`；本项目 `SpocHomeworkClient.swift`、`HomeworkModels.swift` 与测试（2026-10-16） |
| 36 | §7.2 iclass 当天课程空结果 | 所有非 `0` `STATUS` 都清除 iclass session 并重试，导致 `STATUS=2` 被显示为会话拒绝 | 仅在当天课程查询端点把字符串或整数 `STATUS=2` 映射为空课程快照，不刷新 session；其他业务状态仍按拒绝处理。UBAA 本身未区分状态码 `2`，此映射依据公开 iclass 用户脚本的解析注释，并与 2026-10-16 本机只读请求观察到的 `STATUS=2` 相符；不是官方协议确认 | `LocalSigninApi.kt:93-103`；[公开用户脚本解析](https://greasyfork.org/zh-CN/scripts/553469-%E4%B8%8D%E6%99%BA%E6%85%A7%E6%95%99%E5%AE%A4/code)；本机脱敏日志与 `CheckInClientTests.swift`（2026-10-16） |
| 37 | §7.2 签到重复响应与并发读取 | ViewModel 可被多个入口同时刷新，解析器也保留重复课程 ID | 在 ViewModel 层跳过并发刷新；课程列表按上游 `id` 去重。同 ID 记录的课程信息或状态冲突时标为待确认，不允许误触发签到。此为客户端健壮性处理，不代表上游保证 ID 唯一 | 本项目 `CheckInViewModel.swift`、`CheckInClient.swift` 与合成响应回归测试（2026-10-16） |
| 38 | §5.5 官网图书馆实时空间数据 | 只有预约端可用/总座位，没有在馆人数 | 官网公开只读页面返回学院路、沙河校区在馆人数；另有沙河特色阅览室人数与座位/研讨间/寄存柜余量。客户端按字段语义分别解析并以独立无 Cookie 会话读取；本机按校区/日期/小时保存聚合样本 | 官网公开页 `/engine2/buaa/more/1082575?websiteId=113745&pageId=208561&wfwfid=16662`（2026-10-16 无认证 GET）；`LibraryPublicStats.swift`、`LibraryPublicStatsParserTests.swift`、CUA 无障碍树运行态 |
| 39 | §5.2 图书馆预约状态与取消 | 文档只列预约记录字段，未说明终态不可取消 | 保留 `status/status_name`；状态码 `6/8`、文案含“取消/结束/已完成/过期/失效”或记录结束时间已过时隐藏取消动作，历史记录仍只读显示。预约列表按上游页码读取，客户端每页请求 40 条 | BBAA `LibBook.kt:104-119`、`LibBookBookingStatusTest.kt:8-39`；当前项目 `LibraryClient.swift` 与回归测试（2026-10-16） |
| 40 | §3.3 研究生周次推算 | 任一教学班缺少排课行或 SCSKRQ 解析失败即判定“上游结构变化” | 对齐 UBAA `parseGsmisSchedule`：无法参与推算的教学班跳过，仅当所有任务都无法推算、或有效任务给出的开学日期不一致/不是周一时才报结构变化 | 2026-10-16 本机脱敏诊断（37 个排课行、9 个教学班中 3 个不可推算）与修复后真实刷新成功（第 6 周）；BBAA `GsmisSchedule.kt:24-70`；`ScheduleParserTests.swift` |
| 41 | §7.1 希冀 CAS 激活 | `service=http%3A%2F%2Fjudge.buaa.edu.cn%2F` | 改为 `service=https%3A%2F%2Fjudge.buaa.edu.cn%2F`。明文 http 跳转会被 ATS 以 `-1022` 拒绝；https 已验证可完成 CAS 激活并读取后续页面 | 本项目真实运行日志（修复后 `-1022` 消失）与 `JudgeHomeworkClientTests.swift` 回归（2026-10-16） |
| 42 | §7.1 希冀来源启用范围 | 客户端始终同步 Judge 与 SPOC 两来源 | Judge 来源暂时下线（`HomeworkSource.enabled = [.spoc]`）：真实课程列表结构与客户端预期不一致，且当前账号无该来源作业。代码、协议研究与测试保留，待真实页面脱敏样本后重新启用；这是产品取舍，不是上游协议变更 | 本项目 `HomeworkClient.swift`、`HomeworkView.swift`、`HomeworkViewModelTests.swift` 与 [RELEASE-NOTES.md](RELEASE-NOTES.md)（2026-10-16） |
| 43 | §1.6 CAS 登录 4xx 错误消费 | 非 401 的 4xx 直接显示为“认证服务暂时不可用”，丢弃页面错误信息 | 对 4xx 响应先尝试解析 `errorDiv` / `.errors` / `tip-text`；HTTP 483 无错误正文时提示学校认证服务拒绝本次登录；日志只记录状态与脱敏域信息。2026-10-18 模拟器真实账号尝试观察到 CAS POST 302，但 `uc.buaa.edu.cn` 对 `/`、`/api/login`、`/api/uc/status` 均返回 HTTP 483「访问策略禁止」，因此未能完成 UC 会话判据，不能据此判定账号密码错误或会话有效 | 模拟器真实账号尝试与未认证 UC GET（仅记录脱敏状态/可见错误文本）；`CasClientTests.test_login_withHTTP483_usesServerErrorMessage` |
| 44 | §0.3 / §1.7 全局 WebVPN 路线 | 主认证与主要业务请求固定直连；WebVPN 仅用于签到专用会话 | 新增自动/直连/WebVPN 路线。WebVPN 模式与 UBAA 一样将北航 URL 包装到 `d.buaa.edu.cn`，直连遇到 UC 483 时自动切换并重试；登录表单必须沿用页面 `action`，否则会丢失网关 service 上下文。真实账号已在 iPhone 17 Pro Simulator 完成 WebVPN CAS 登录，`uc/status` 返回 `code == 0 + data`。后续修复 `routedData` 重编码 POST body 后，WebVPN 下研究生课表读取 20 个学期、30 周、7 门课程；SPOC 读取 13 项作业；成绩、空教室、图书馆座位、校园通知和 iclass 只读查询也已实测。传输层必须原样转发请求 body，并让同一个 URLSession Cookie 会话完成 SPA→CAS→回调→业务 POST。 | `UpstreamRoute.swift`、`SpocHomeworkClient.swift`、`ScheduleClient.swift`、`AuthViewModel.swift`、`CasClient.swift`、`docs/ACCEPTANCE.md`（2026-10-18） |
| 45 | §5.2 §5.6 图书馆当前预约 | 只有 `member/seat` 历史分页，无法区分当前座位/研讨室/研修座位 | 新增 `index/subscribe` 读取当前记录，解析 `type` 与 `flag_in/flag_out/flag_leave/oksign`；历史列表继续只读。只有上游明确给出动作提示时才显示签到/暂离/完全离开/取消按钮 | H5 公开静态资源 `index.1780450282721.js`、`AppointmentItem.1780450282721.js`（2026-10-19 只读检查）；本项目 `LibraryClient.swift`、`LibraryView.swift`、`IOSLibraryView.swift` 与 `LibraryBookingLifecycleTests.swift` |
| 46 | §5.6 座位签到/临时离开/完全离开 | 只有预约与取消 | 前端静态取证 `space/signin`、`space/leave`、`space/checkout`：明文 `{id, points}`，按当天日期加密为 `aesjson`；`points` 可为空对象。客户端实现二次确认、空定位提交、提交后回查、不自动重试；**未对真实账号发送写请求**，成功语义与暂离时限仍待人工验收 | H5 `AppointmentItem.1780450282721.js`（2026-10-19 只读检查）；本项目 `LibraryClient.swift`、`LibraryView.swift` 与 `LibraryBookingLifecycleTests.swift` |
| 47 | §5.7 研讨室预约 | 只读空档；写接口已定位但字段未补全 | 前端静态取证 `seminar/members`、`seminar/confirm`、`seminar/submit` 请求体与 `earlierPeriods` 分支；客户端实现参与人解析、提交前空档复核、二次确认、不自动重试。`type_id == 5 && earlierPeriods == 3` 与要求附件的空间不提交。**未发送真实预约写请求**，成功语义/名额竞争/取消回查待验收。CGYY 教学楼系统含滑块验证码，按项目红线不接入 | H5 `apply.1780450282721.js`、`space.17804502827215.js`（2026-10-19 只读检查）；本项目 `SeminarModels.swift`、`SeminarViewModel.swift`、`SeminarView.swift`、`IOSSeminarView.swift` 与 `LibraryBookingLifecycleTests.swift` |
| 48 | §6B 教学楼研讨室（CGYY） | 只有图书馆 `v4/seminar/*`，且未接入 CGYY | 移植 UBAA 的 CGYY 登录、MD5 签名、场馆/时段/订单/门锁密码接口与滑块验证码图像匹配；按用户明确要求启用自动识别，写操作前仍需用户确认，失败不自动重发。**未完成真实预约/取消/门锁密码往返** | UBAA `LocalCgyyApi.kt`、`LocalCgyyCaptchaSupport.kt`、`LocalCgyySigner.kt`、`docs/features/cgyy.md`；本项目 `CgyyClient.swift`、`CgyyCaptchaSolver.swift`、`CgyyViewModel.swift`、`CgyyClientTests.swift`（2026-10-19） |
| 49 | §7.4 培养方案进度 | 把课程池全部学分相加，显示 114 学分和 0%，误以为每门课都必修；类别最低分只有网页可见 | 方案头部 `totalCredits` 是最低总学分（当前账号 32）；课程列表是课程池（合计 114）。新增 `zxbg/loadXspyfazxbgInfo.do` 读取执行报告：`zxbg` 返回 9 个类别及 `dxzList` 课组，带 `yqxf/yhxf/dkhxf`；页面显示“思想政治理论课 3、基础及专业理论核心课 9、综合素养课 5、培养环节 1”等要求及课组“数学课 3、当代科技 1”等。接口成功码为 `1`（不是 0），已单独处理；失败时回退总学分/课程池 | 2026-10-19 Edge 页面源码与 `wdpyfazxbg` 模块 `wdpyfazxbgBS.js`、`zxbgBuilder.js` 只读核对；真实账号执行报告接口返回；本项目 `GraduateAcademicClient.swift`、`GraduateProgress.swift`、`GraduateProgressTests.swift` |
| 50 | §7.4 研究生综合服务平台入口 | 只读取学籍/成绩/方案/课表，未盘点其他学生服务 | 平台首页可见：学籍管理、课程学习、培养环节、培养项目、学位管理、教育管理、学生活动、服务指南、教务系统；常用应用含我的培养方案执行报告、我的培养方案、我的成绩、我的日程、周课表、专业实践申请、教室借用申请、学生名单、政策文件。当前只读接入培养方案执行报告/成绩/学籍/课表；专业实践申请、教室借用申请、开题/中期/答辩等写工作流未取证，不接入 | 2026-10-19 平台首页只读 DOM 与 `yjsemaphome` 静态模块；不发送任何申请/借用写请求 |
| 51 | 培养方案执行报告语义 | 将 `XQLHKCXF` 标为论文环节，并以 `yxxf` 回退认定学分 | 更正为校企课程要求，补 `yhxqlhkcxf`；方案认定学分仅取 `yhpyfaxf`。要求与已获缺失时不推算缺口；严格验证执行报告成功码与层级结构 | [取证记录](protocol-evidence/GRADUATE-EXECUTION.md) E1–E6；`GraduateRequirementsTests`、`GraduateAcademicClientTests` |
| 52 | 图书馆与研讨室产品范围 | 历史取证中的图书馆 seminar 被当成产品预约能力 | 按维护者确认，图书馆仅提供座位预约（维护者已验证可行）；研讨室仅指教学楼 CGYY。图书馆 seminar 提交方法直接拒绝，保留历史解析材料不代表可用功能 | 2026-10-19 本轮维护者明确说明；`LibraryClient.submitSeminarBooking` |
| 53 | CGYY 路由与写入结果 | CGYY 跟随全局 WebVPN 路由；公开场馆可读但 SSO/业务会话失败 | CGYY 的 SSO Cookie 和全部业务请求固定直连，忽略全局 WebVPN 选择（与 UBAA 当前实现一致）；401 后仅 GET 可重新登录并重查，预约/取消写入不重发，未知结果进入待核实。当前轮未发送预约/取消请求 | [UBAA `LocalCgyyApi.kt`](https://github.com/BUAASubnet/UBAA/blob/main/shared/src/commonMain/kotlin/cn/edu/ubaa/api/local/LocalCgyyApi.kt)、[UBAA CGYY 文档](https://github.com/BUAASubnet/UBAA/blob/main/docs/features/cgyy.md)；本项目 `CgyyClient.swift` |
| 54 | §5.5 Rust/Flutter公共统计 | 镜像未迁移 | 独立Cookie会话读取两校区人数/阅览室及资源余量，五分钟进程缓存，缺指标null，失败保留；不包含Apple端60天历史趋势 | `LibraryPublicStats.swift`、`LibraryPublicStatsParserTests.swift`、Rust四份合成契约与应用测试；2026-10-20 host正式Session/reqwest公开GET解析2校区 |
| 55 | §5.5 公开会话路线 | 复制学校Session已回退的有效路线 | 改为复制用户原始自动/直连/WebVPN偏好；不继承其他业务的自动回退状态，仍隔离Cookie | Android真实只读发现私有业务切网关后公开页失败；Session::activate_automatic_webvpn_fallback源码；应用回归覆盖自动偏好+已回退私有会话；修复后Android无账号真实GET解析2校区 |
| 56 | 镜像会话/只读刷新边界 | bridge读取与清理可能并发；认证恢复失败直接返回 | 不改变上游端点/参数/成功码；bridge并行读与身份/缓存变更互斥，恢复失败保留已有快照，显式退出清理保存账号 | Rust lifecycle/route logout/expired snapshot合成回归；macOS ScheduleViewModel/GradeViewModel generation与失败保留行为 |
| 57 | Android 更新 | macOS Releases 仅含 DMG/ZIP | 沿用官方 GitHub Releases GET，Android 使用独立 android-v 语义版本和 arm64 APK 资产；Cookie 隔离、正式/预发布渠道分离，无学校写操作 | Core/Update/UpdateChecker.swift；2026-10-20 公开 API 仅见 macOS 包；新增合成 updates.android 契约 |
| 58 | SPOC教师上下文 | 镜像忽略课程skjs | queryKclb现有响应中sskcid→kcid关联skjs，缺值保留None；不新增接口 | SpocHomeworkClient.swift:29,168–180；homework.course_context合成契约与缓存回归 |
| 61 | 图书馆加密范围与镜像状态 | §5.3仅confirm加密、镜像写入未实现 | 更正为预约及§5.6生命周期加密；更新镜像写入与真实验收边界；记录UBAA直连端口差异 | LibraryClient.swift / CheckInClient.swift；LocalSigninApi.kt:263–268；镜像提交9f2a8a0 |
| 60 | 镜像签到/图书馆写入 | 全部关闭 | 依现有源码接通手动签到、座位预约、类型匹配取消与生命周期；不重发、二次确认、提交后回查；真实写入待验收 | §5.3/§5.6/§7.2；CheckInClient.performSignIn、LibraryClient.reserve/perform/cancel；合成测试 |
| 59 | BYKC课程目录详情 | 镜像裁剪时间/人数/校区/简介 | 按BykcClient.course投影现有目录字段，详情无需新请求；签到配置仅布尔存在性 | BykcClient.swift:course；EDUCATION-DATA-MAP §2.3；目录契约/缓存隐私回归 |

## 0. 文档约定

### 0.1 证据分级

| 标记 | 含义 | 使用规则 |
|------|------|----------|
| ✅ 已验证 | UBAA 仓库有在用实现，且经真实账号端到端验收 | 可直接按此实现 |
| ⚠️ 待验证／部分证据 | 可已有官方静态实现或限定只读样本，但缺完整行为／权限／写入验收；不一律等于推测 | 逐断言写明静态、历史、受控读取及未知；**缺失行为须先取证**，不能把样本覆盖外推成已验收 |
| —— 中转 | UBAA 中转服务器路由 | 本项目（仅直连）不可用，本文档不展开 |

### 0.2 脱敏声明

本文档所有示例均使用合成数据：学号一律用 `sy2501001`，姓名用「李文」「张三」等通用占位，Cookie/token 值均为 `xxx` 形式占位。任何真实学号、姓名、Cookie、票据**禁止**写入本仓库（含测试快照与提交历史）。

### 0.3 通用请求约定

- 所有业务请求默认由共享 Cookie 的 `URLSession` 会话发出（Cookie 自动携带与保存）。
- 网络路线支持自动 / 直连 / WebVPN。WebVPN 模式按 UBAA 的 `d.buaa.edu.cn` 编码规则包装所有北航 URL，并隔离直连与网关 Cookie；Apple/Windows 镜像保持进程内会话，Android 工作树的独立加密快照见 §1.8 与隐私说明；不实现 ServerRelay。
- Android 当前选路策略（2026-11-03）：自动模式仅在取得登录表单前允许安全 GET 直连失败后有界选择 WebVPN；取得表单后，密码提交、票据、UC 与后续业务固定使用该实际路线。业务故障不自动换 CookieJar；换路线须走显式会话重置。此为对齐 UBAA 固定连接模式的客户端策略，不是学校重登要求。
- 需要「Ajax 风格」的接口（各节单独注明）统一附加：
  ```http
  Accept: application/json, text/javascript, */*; q=0.01
  X-Requested-With: XMLHttpRequest
  Referer: <对应系统入口页，各节注明>
  ```
- 超时建议：连接 10s / 请求 30s（对齐 UBAA `LocalConnectionAuth.kt:314-317`）。
- **重定向策略**：认证链路上的请求必须用不自动跟随重定向的会话手动逐跳处理（见 §1.6）；业务数据请求可自动跟随。

---

### 0.1 Android 匿名公开读取的会话边界（2026-10-29）

Rust 的 `Session::send_anonymous` 为已迁移的 Android 公开只读适配器创建临时直连会话：不发送 `Cookie`、`Authorization` 或 `Proxy-Authorization`，不接收/保存响应 `Set-Cookie`，且不会修改已登录学校会话的 Cookie 或路由。公开读取在 Automatic 下也不会回退 WebVPN，因为网关主机无法满足公开源的同源 HTTPS 校验。该通道用于就业月历、学术文化、校园通知、校车时刻表、公开书目/馆藏、图书馆人数和 GitHub 更新检查；需要登录的本人数据仍使用各自的认证会话。本条描述当前 Rust/Flutter 工作树，不外推到冻结的 Apple 客户端。协议章节说明各端点和证据，完整跨层签名见 [接口索引](INTERFACE-INDEX.md)。

### 0.2 Android HTTP 适配器的参考边界（2026-11-03）

固定 UBAA `e8a397fcb35a68147eee65a94c66ffb84e2f09fe` 的 Android `ApiClient.android.kt::getDefaultEngine` 使用 OkHttp，JVM 使用 CIO。先前通过原 `buildLocalUpstreamClient` 与原 `PersistentLocalCookieStorage` 在 JVM 上执行两种真实引擎的本机 HTTP 请求：Android OkHttp 默认发送 `User-Agent: ktor-client`、`Accept-Encoding: gzip` 和 `Connection: Keep-Alive`；CIO 的压缩/连接头不同。这是引擎默认值的证据，不是学校协议要求。当前按用户指定统一参考 UBAA，保持这组默认值，模块显式 User-Agent 仍优先；临时 Safari 回退已撤销，未修改原捕获或放宽比较策略。保留原工厂的连接/请求/读取超时 10/30/30 秒；禁用 reqwest 隐式重试，取消读取会终止其 HTTP 任务。

CookieJar 拒绝请求主机不匹配的 Domain；Max-Age 从响应到达计算，网络等待不预先消耗有效期；调用方提供的任意大小写 Cookie 头都移除后按会话注入。发送顺序按固定 UBAA 的插入顺序，替换的同名/域/路径 Cookie 排到新插入位置，不按路径长度重排。UBAA 固定版本的 Cookie 路径采用前缀匹配，会把 `/cookies` 的 Cookie 发到 `/cookies-other`；Rust 保留路径段边界与 host-only 隔离，不复制宽松作用域。证据见[网络对照](_audit/2026-11-03-network-transport-and-routing.md)。本机 HTTP 不覆盖 Android 系统 TLS、Keystore/JNI 或真实学校响应。

2026-11-03 Beta.8 发布后源码复核：Beta.3 与 Beta.8 的 reqwest 功能和依赖锁相同，均未启用 `http2`。此前为追齐 OkHttp 增加 HTTP/2 的猜测性工作树修改已撤回，不能用未变化的依赖配置解释本次回归。当前按修订 114/115 对齐 UBAA 的认证主链；按用户要求不执行测试、构建或学校请求，未验证、未发布，尚未锁定现场唯一触发点。原 UBAA 捕获不改；新验证码顺序、固定目标、到期确认和 UC 落地页策略通过测试源码显式记录，不用历史结果代替当前结果。先前 HTTP/1.1 loopback 和无验证码 WebVPN 对照不能覆盖该现场，详见[源码对照及证据缺口](_audit/2026-11-03-webvpn-captcha-source-comparison.md)。

## 1. 统一认证（SSO + UC）✅

对照实现：`BBAA/shared/src/commonMain/kotlin/cn/edu/ubaa/api/local/LocalConnectionAuth.kt`（988 行，下称 LCA）。

### 1.1 流程总览

```
┌────────────┐
│ 1. GET /login │──3xx──→ 已有会话 ──→ 4. 激活 UC ──→ 5. 验证会话 ──→ 完成
│ (禁自动重定向) │
└─────┬──────┘
      └──200──→ 解析登录页：execution / 验证码 / 提示文字
                    │
              2. (如需) 拉取验证码图片
                    │
              3. POST /login 提交表单（隐藏字段全量回传）
                    │
              3.5 (如遇) 密码过期跳过页 → POST ignoreAndContinue
                    │
              3.6 手动跟随重定向 + 错误检测
                    │
              4. 激活 UC ──→ 5. 验证会话 ──→ 完成
```

要点：**不需要手动管理 TGT/ST**。CAS 票据流转完全由 Cookie（`CASTGC` 等）+ 重定向链自动完成，客户端唯一要做的是持有 Cookie 并手动跟随重定向。仅图书馆（§5）需要手动从 URL 中提取票据。

### 1.2 获取登录页

```http
GET https://sso.buaa.edu.cn/login
```

- 使用**不跟随重定向**的请求（Swift: `URLSession` 配置 delegate 拦截重定向，或逐跳手动请求）。
- 响应 3xx → 已存在有效会话（Cookie 中已有 CASTGC），直接跳到 §1.7 激活 UC。
- 响应 200 → HTML 登录页，解析以下三样：

| 目标 | 提取方式 | 对照 |
|------|----------|------|
| `execution` 令牌 | 正则 `<input[^>]*name=["']execution["'][^>]*value=["']([^"']+)["']` | LCA:824-828 |
| 验证码配置 | 正则 `config\.captcha\s*=\s*\{\s*type:\s*['"]([^'"]+)['"],\s*id:\s*['"]([^'"]+)['"]` | LCA:832-834 |
| 预登录提示 | `div.tip-text` 内容（如「账号已锁定」），有则直接报错终止 | LCA:836-841 |

> **2026-10-13 实测记录**（无认证 GET，7195B）：`execution` 字段存在，值为 **JWT 三段结构**，含 `+` 与 `/` 字符——**表单提交时必须正确 percent-encode**。**注意（2026-10-14 更正）**：Swift 的 `URLComponents.queryItems` **不会**把 `+` 编码为 `%2B`——`+` 是 RFC 3986 的 query 合法字符，会被原样保留，而 x-www-form-urlencoded 解码端把字面 `+` 当空格。正确做法：组好 query 后对 `percentEncodedQuery` 再 `replacingOccurrences(of: "+", with: "%2B")`，或对值预编码；纯手工拼接同样必错（原注记称 queryItems「默认行为即正确」，是错的，见 §0.0 第 17 条）。默认页**无** `config.captcha`（验证码仅风控触发，与 §1.3 一致）；表单 input 实测共 6 个：`username/password/submit/type/execution/_eventId`，**没有 `rememberMe`**（旧版文档硬编码 `rememberMe=false` 无依据，见 §0.0 表第 15 条）。CasPageParser 三条正则与实测页面匹配。

### 1.3 验证码（旧版文档缺失，本节补全）

> Android 工作树：网关独立验证码经 `load_gateway_challenge` / `resume_gateway_login` 接入设置页。读取不主动触发密码登录；刷新要求当前挑战 ID，作答单次提交并验证账号/代次/ID。没有待处理挑战不等于网关已认证。2026-11-03 按修订 116 撤销“提交响应自动转新挑战”的自定分支；失败消耗原挑战，不自动重发密码。学校协议仍使用本节既有图片和表单链路，未新增验证码端点。

北航 SSO 在风控触发时要求验证码。**这是登录模块的硬需求，不是可选项。**

1. **检测**：登录页 HTML 中出现 `config.captcha = { type: '...', id: '...' }` 即需要验证码（§1.2 正则）。
2. **获取图片**：
   ```http
   GET https://sso.buaa.edu.cn/captcha?captchaId=<id>
   ```
   返回 JPEG 二进制，客户端转 Base64 内嵌展示（LCA:629-636）。
3. **提交**：登录表单中 `captcha` 与 `captchaResponse` **两个字段都填同一个用户输入值**（LCA:935-948）。只填一个会失败。
4. 若已检测到需要验证码但用户未输入，直接返回「需要验证码验证」错误并附上图片，不发起登录请求（LCA:484-493）。
5. **`type` 只是标签，不参与判断。** 所有取值共用第 2、3 步的图片端点与两个文本字段，参考实现也从不按 `type` 分支。客户端不得把 `type` 当作白名单：只有取到的内容不是图片时，才判定该挑战无法用文本作答。真实页面出现过的 `type` 取值尚无脱敏记录，`local` 仅见于本仓库合成 fixture，不能当作唯一合法值。

Android 当前源码（2026-11-03，用户指定按固定 UBAA 对齐）：取得答案后，先在原路线与 CookieJar 下重新 GET `/login`，再提交一次密码。`execution` 优先使用随答案传入的原值，新 GET 返回的 execution 不覆盖它；传入值为空时才使用新页令牌。新 GET 的响应 Cookie 必须先导入该会话。若 GET 返回已有会话跳转，不再提交密码，也不消费该 Location，直接激活并验证 UC；若 GET 失败，不发送密码。此顺序来自固定 `e8a397fc::LocalAuthServiceBackend.login`，不再沿用 Swift 的“作答直接提交旧页面”策略。无 execution 的 200 页面仍按参考构造空值，不自行增加取页失败条件。

### 1.4 提交登录

```http
POST https://sso.buaa.edu.cn/login
Content-Type: application/x-www-form-urlencoded
```

Android 密码 POST 固定使用这个逻辑 URL，再按当前实际路线包装 WebVPN，与固定 UBAA 的 `post(loginUrl())` 一致；不使用页面 form action 及其中的 service/query，也不会向页面指定的其他主机提交凭据。冻结 Swift 仍保留其原页面 action 策略，本轮不修改。

表单字段（LCA `buildCasLoginParameters`，909-933 行）：

| 字段 | 值 | 说明 |
|------|-----|------|
| `<页面字段>` | 原值回传 | 无验证码时收集隐藏字段、有非空值的其他输入和勾选的 checkbox（无值时为 `on`）；排除按钮及原用户名/密码字段，重复名称保留。验证码场景只发送下述八字段，不附加其他隐藏字段 |
| `username` | 学号 | |
| `password` | 密码 | |
| `execution` | 当前页面 execution | 验证码场景使用取得挑战时的 execution |
| `submit` | `登录` | |
| `_eventId` | `submit` | 无验证码时页面已有则用页面值；验证码场景固定为 `submit` |
| `type` | `username_password` | 无验证码时页面已有则用页面值；验证码场景固定为 `username_password` |
| `captcha` / `captchaResponse` | 用户输入 | 仅验证码场景（§1.3） |

固定 UBAA Kotlin 解析器和 Rust 已按 10 组合成输入离线对照，覆盖上述选择及重复字段；两者对部分 HTML 实体等解析细节仍有差异，不能将样本一致扩展为任意页面完全等价。

### 1.5 密码过期跳过页（容易遗漏的分支）

提交后可能落在「密码过期 / 账号存在安全风险」提示页，页面特征：含 `continueForm`、`ignoreAndContinue` 字样或「密码过期」文案（LCA:894-899）。处理：重新提取该页 `execution`，POST：

```http
POST <当前请求 URL，移除 query>
execution=<新execution>&_eventId=ignoreAndContinue
```

（LCA:903-907）。此跳过只做一次，再次遇到同样页面视为登录失败。

Android 当前源码（2026-11-03）：按固定 UBAA `stripQuery(currentResponse.call.request.url)`，使用提示页所在的当前请求 URL 并移除 query，不读取 form action；原先“保留 action/service/query”的自定策略已撤销。目标仍须通过 CAS HTTPS origin、默认端口、无 URL userinfo 校验；不对 POST 做 HTTP→HTTPS 自动升级。确认正文仍只有新 `execution` 与 `_eventId=ignoreAndContinue`，不附用户名、密码、旧验证码，传输失败不自动重放。到期标记的英文匹配与参考一样忽略大小写；确认后的响应回到 §1.6 的同一错误流程，不自动转为新挑战。

### 1.6 手动跟随重定向与错误检测

提交登录后，用不跟随重定向的会话**逐跳** GET `Location`（相对路径按当前 URL 拼接，LCA:688-704）。每跳结束检查最终响应：

2026-11-03 静态对齐恢复 Beta.3 与固定 UBAA `e8a397fc` 的完整跳转：即使目标已离开 CAS，也继续消费服务票据，最多十跳；不把收到服务跳转当作链路完成。整个事务固定使用获取表单时的路线，不靠中途换直连/WebVPN 处理失败。历史修订 92 的“遇服务目标提前结束”不再是当前策略；本次没有实网结果支持或否定其当时观察。

| 特征 | 判定 | 对照 |
|------|------|------|
| 最终 URL 含 `exception.message=` | 其后内容即上游错误消息 | LCA:670-673 |
| HTTP 401，或页面重新出现 `execution` 输入框 | UBAA 历史实现将其推断为账号或密码错误；这是参考实现的分类，不证明学校明确拒绝密码，Android 当前策略见下文 | LCA:674-681 |
| `div#errorDiv`、`.errors`、`tip-text` 有内容 | 其文本即错误消息 | LCA:843-869 |

**Android 当前提交链（2026-11-03，修订 116）**：

- 与固定 UBAA 一样，先消费全部 Location；3xx 缺 Location 则结束跳转阶段，不新增结构错误。随后优先处理一次密码到期确认，再检查最终 URL 错误、非空错误区域、HTTP 401 和参考的字面 `input name="execution"` 标记。
- 不再仅因终态 204、403、483、5xx 等状态提前中止。没有明确错误时继续 UC 激活与 status，未获有效身份仍失败，不凭这些状态构造登录成功。
- 401 或有明确错误的验证码响应按提交失败返回，不自动转换为新的预加载挑战，也不重发密码。下一次登录仍从 GET 登录页开始。
- 失败的 UI 类型保留保守映射：明确凭据文案才是 `InvalidCredentials`，明确访问策略是 `AccessPolicyDenied`，其余为 `PreLoginTip`；无明确原因不删除保存密码。学校/网关后台冷却与不自动重发保持不变。

先前真实请求停于 POST 401 的证据仍保留于[验收记录](_audit/2026-11-02-webvpn-live-acceptance.md)，不因此声称本次现场响应已知。

错误区域读取须支持 UBAA 已识别的 `div#errorDiv`、`div.errors`、`p.errors`、`span.errors` 和 `div.tip-text`。同一类别有多个节点时跳过空占位，使用首个非空文本；只扫描已知错误区域，不把普通页面段落当作错误。`p.errors` 的明确拒绝不能因未命中解析而继续 UC 并发布身份。证据为固定 UBAA `155e8b56` 的 `findLoginError` 与本地合成先红后绿回归；不声称所有上游 DOM 已覆盖。

CAS 的 `exception.message` 判断按 UBAA 放到提交跳转链结束后、到期确认之后；不再提前拒绝尚未请求的目标。最终明确错误仍返回 `PreLoginTip`，不继续 UC。UC 激活属于导航，不扫描 CAS 的错误查询或正文，身份交给独立 status；初始 GET 的 3xx Location 也不作 CAS 提交错误解释。HTTPS 导航与已取证的精确 CAS HTTP→HTTPS GET 升级不变，其他明文目标仍拒绝；查询文本仍只解码一次且重复项取首个非空值，作为保留的净化策略，不宣称错误文本逐字一致。

### 1.7 激活 UC 会话

登录链走完后，必须访问一次 UC 激活地址，否则 `uc/status` 不认会话：

```http
GET https://uc.buaa.edu.cn/api/login?target=https%3A%2F%2Fuc.buaa.edu.cn%2F%23%2Fuser%2Flogin
```

（LCA:753-756）

Android 当前源码按 UBAA `activateUcLogin` 只完成此导航和重定向，不要求最终落地页 HTTP 200，也不扫描其 HTML 或 CAS 错误查询；无 Location 的 3xx 作为导航终态。随后必须执行 §1.8。传输错误、有界跳转超限和不安全目标仍失败。UC status 的非 200、未知响应、无效身份和账号不符不能被导航结果覆盖。

### 1.8 会话验证（登录成功的唯一判据）

> Android 工作树策略（2026-11-03）：UC 成功身份须匹配账号，网络错误或结构漂移不构造登录成功。自动选路止于表单获取，后续固定实际路线，密码 POST 不由传输层重放。独立 Keystore AES-GCM 快照 v2 保存实际直连/WebVPN 路线及隔离的两份 CookieJar，与 Flutter 保存的用户偏好分开；不保存验证码答案或业务 token，24 小时固定期限不因 Cookie 更新/恢复延长。旧 v1 的显式直连/WebVPN 快照仍可读；旧 automatic 记录未记实际路线，保留密文并返回未登录，等待用户手动登录，不猜路线或自动试密码。可用快照恢复先按实际路线向 UC 确认身份；暂时错误保留密文但不发布缓存身份。没有可用快照时最多尝试一个已保存账号，不轮流提交多个账号的密码。同进程恢复仍先用内存凭据、再用可选保存密码，学校/网关分别冷却，共用认证互斥；待作答挑战阻止后台再次提交。Windows/macOS 镜像仍为进程内 Cookie。静态对齐后补做了[离线合成回归](_audit/2026-11-03-offline-session-parity-and-agent-review.md)，未使用真实凭据或发学校请求。

可选密码读取失败不否定已由 UC 验证的 Cookie 身份；`remembered` 此时返回 false，表示未确认有可用保存密码，不删除原条目或再提交密码。该规则只隔离密码条目故障，不绕过 UC 校验，也不把无法读取的 Cookie 快照视作有效。完整客户端合成回归在同一会话并发读取非空课表/考试、签到课程和图书馆场馆，保留模块 Cookie，创建新客户端冷恢复后再次读取；另注入单模块 503/网络中断，检查其他模块与身份不受影响。证据和设备边界见[生命周期记录](_audit/2026-11-03-session-lifecycle-candidate.md)。


```http
GET https://uc.buaa.edu.cn/api/uc/status
Accept: application/json, text/javascript, */*; q=0.01
X-Requested-With: XMLHttpRequest
```

响应：

```json
{
  "code": 0,
  "data": { "username": "sy2501001", "name": "李文", "schoolid": "sy2501001" }
}
```

判定规则（LCA:333-366）：

- `code == 0`（**Int 比较**）且 `data != null` → 有效，`data.schoolid`/`data.name` 即用户信息；
- UBAA 参考实现：非 200 且非 5xx、非 JSON 正文、`code != 0` 或 `data == null` 判为无效；5xx 单独归为暂时错误。不能将“非 200”概括为学校已确认退出。
- 当前 Rust/Flutter 的保守分类：483/策略页为访问策略拒绝，其他非 200 为暂不可用；仅 `code=10600` 且 `data=null` 返回 SessionExpired，未知业务码、不完整身份和结构漂移归为 ChangedResponse，不自动试密码。这是基于既有失效观察的客户端策略，不宣称其他码必然有效。冷启动这些错误均不发布身份；暂时故障不删除密文快照。证据：`auth/uc.rs::validate_session/parse_uc_status`；UBAA 固定对照 `e8a397fc` 的 `validateLocalConnectionSession`；[历史 10600 观察](_audit/2026-10-21-auth-redirect-incident.md)。
- **5xx 是暂时性错误，不得清除本地会话**（上游抖动会误杀登录态）。判定无效后先别急着清 Cookie：UBAA 的做法是「业务系统报未登录 → 复核 `uc/status` → 复核确认无效才清」（LCA:369-384），建议照抄这个两步确认。

> ⚠️ `uc.buaa.edu.cn/api/uc/userinfo` 端点：**2026-10-13 核对时** UBAA 代码中无调用（只有 `status` 与 `login`）；**2026-10-14 复核发现上游已新增**（`LocalConnectionAuth.kt:765` 的 `LocalUserServiceBackend.getUserInfo()`，直连链路在用）——否定性断言对上游演进脆弱，本条已被证伪（§0.0 第 18 条）。旧版文档所载响应结构仍未取证，如需用户详情（院系/邮箱），先抓包确认再实现。

2026-11-03 自动业务选路补充（客户端策略）：Automatic 登录后若直连安全业务 GET 网络不可达或被访问策略拒绝，先在隔离的 WebVPN Cookie 副本上 GET 本节 UC 状态。只有返回同一账号且账号代次/路线仍有效时，才提交 Cookie 与实际路线，清理旧路线业务 token 并保存快照；并发失败合流一次目标校验。旧路线迟到响应不能导入 Cookie，失败结果按 60 秒冷却。目标未认证、账号不符或暂时错误均保留原学校身份；该入口不读取密码、不启动 CAS 登录，目标尚无有效会话时需要用户选择 WebVPN 后手动登录。SSO/UC 本身、携带服务票据的 GET 和所有 POST 都不由该入口迁移或重放；显式 Direct/WebVPN 不自动换路。这不同于 Beta.3 先改共享路线的行为，也不是 UBAA 显式模式的逐字复制。

### 1.9 登出

```http
GET https://sso.buaa.edu.cn/logout
```

无论成败，清空本地会话与 Cookie（LCA:613-622）。

> Android 工作树修订（2026-10-28）：显式退出是本地操作，不再等待该上游 GET。客户端清除身份、Cookie、业务快照和已保存密码后立即返回登录页；根页面补传退出回调，偏好文件写入在页面切换后收尾。此变化不修改学校端点，也不表示学校 SSO 会话已在服务端注销。

### 1.10 业务系统「未登录」通用判定模式

所有业务系统共用这套判定（课表/成绩/图书馆各自的实现里都有一份）：

```
未登录 ⇐ HTTP 401
      ‖ 最终落在 sso.buaa.edu.cn（URL 判断）
      ‖ 响应是 HTML 且含 input[name=execution] 或「统一身份认证」字样
```

触发后走 §1.8 的复核流程再决定是否清会话、要求重新登录。

2026-11-03 Rust 静态对齐：学校恢复入口先读取同路线 UC；身份仍有效返回模块认证错误，网络/5xx/结构漂移直接保留原错误，均不提交密码。只有 UC 明确返回会话失效，才沿用 Beta.3 的一次恢复与原冷却；这部分是保留的客户端策略，UBAA 的 `resolveLocalBusinessAuthenticationFailure` 本身不提交密码。网关恢复同样先复核其 UC，有效时复用会话；直连业务不得借该入口切换全局 WebVPN。该变化不修改各业务 token 的既有单次重建，也不扩大写请求重试。

---

## 2. 课表 — 本科生（BYXT）✅

基址 `https://byxt.buaa.edu.cn`，认证 = 共享 Cookie 会话（登录后首次访问会经 CAS 302 自动建立 JSESSIONID，无需手动处理票据）。
对照实现：`BBAA/shared/src/commonMain/kotlin/cn/edu/ubaa/api/local/LocalScheduleApi.kt`（下称 LSA）。

### 2.1 门户探测与身份判定

```http
GET https://byxt.buaa.edu.cn/jwapp/sys/homeapp/api/home/currentUser.do
```

响应分类（LSA:337-394），**这一步同时完成登录探测和本科生/研究生判定**：

| 响应特征 | 判定 | 后续 |
|----------|------|------|
| 401 / 落在 SSO / HTML 含 execution | 未登录 | 走 §1.10 |
| 200，body JSON，最终 URL 含 `/jwapp/sys/byrhmhsy/` | 研究生账号落在研究生门户 | 改走 §3 GSMIS |
| 200，body 以 `{` 或 `[` 开头 | 本科生就绪 | 继续 §2.2 |
| 200，body 是 HTML（其他情况） | 上游不可用 | 报业务错误 |

Android 课表选源补充（2026-11-03，UBAA `e8a397fc::withScheduleAccess` 静态对照）：本科探测或本科课表查询失败后，仍直接读取 §3 的真实 GSMIS 学期/课表，不把探测失败解释为没有课程。GSMIS 课表成功后按账号与认证代次记住该来源；退出、切换账号/路线或学校重新认证清除该记忆。失败不缓存为研究生成功，旧代次不写回。此为客户端数据源选择策略，非新增端点或账号身份断言。

### 2.2 学期列表

```http
GET https://byxt.buaa.edu.cn/jwapp/sys/homeapp/api/home/student/schoolCalendars.do
```

Ajax 头 + `Referer: https://byxt.buaa.edu.cn/jwapp/sys/homeapp/index.html`（LSA:206-213）。

2026-11-03 固定 UBAA `e8a397fc` 的 Ktor/MockEngine 实际执行：§2.1 探测携带 `Accept: application/json`；`applyScheduleHeaders` 与原客户端 ContentNegotiation 组合后，学期查询的完整 Accept 为 `application/json, text/javascript, */*; q=0.01, application/json`。Rust 对齐该已执行请求形态；不是学校要求重复 JSON 条目的实网证据，见[请求差分](_audit/2026-11-03-ubaa-executable-reference.md)。

2026-11-23 空周课表兜底：学期与周列表有数据而周课表 `arrangedList` 为空时，按 `buaa-api` 的 AAS 登录页（`sso.buaa.edu.cn/login?service=…byxt…/jwapp/sys/homeapp/index.do?contextPath=/jwapp`）经现有会话访问一次，落点须含 `/jwapp/sys/homeapp/index.do`，随后仅重复同一周课表读取一次；真正的空周仍为空。学期列表为空返回 `schedule_terms_empty`，周列表为空返回 `schedule_weeks_empty`，不再冒充“无课”。该兜底只来自参考实现与离线合成回归，未经真实账号证实；不调用确认课表类写接口。

响应（`code` 是**字符串** `"0"`，LSA:227-228）：

```json
{
  "code": "0",
  "msg": null,
  "datas": [
    { "itemCode": "2025-2026-1", "itemName": "2025-2026学年第1学期", "selected": true, "itemIndex": 1 }
  ]
}
```

> 旧版文档写此接口返回 `XNXQDM/XNXQMC/DQZC`——**不正确**，真实字段为 `itemCode/itemName/selected/itemIndex`（`BBAA/.../dto/Schedule.kt:13-19`）。`DQZC`（当前周次）不存在于此接口，周次信息走 §2.3。

### 2.3 周次列表

```http
GET https://byxt.buaa.edu.cn/jwapp/sys/homeapp/api/home/getTermWeeks.do?termCode=<itemCode>
```

响应 `datas: [Week]`，`Week` 字段：`startDate, endDate, term, curWeek, serialNumber, name`。当前周 = `curWeek == true` 的项。

### 2.4 周课表（核心）

```http
POST https://byxt.buaa.edu.cn/jwapp/sys/homeapp/api/home/student/getMyScheduleDetail.do
Content-Type: application/x-www-form-urlencoded

termCode=2025-2026-1&type=week&week=10
```

> 旧版文档的 `courseTable.do?xnxqdm=` **不存在**。真实端点是 `getMyScheduleDetail.do`，POST 表单，参数名 `termCode/type/week`（LSA:106-121）。

响应 `datas` 为 `WeeklySchedule`：

```json
{
  "code": "0",
  "datas": {
    "arrangedList": [{
      "courseCode": "CS101",
      "courseName": "算法设计与分析",
      "courseSerialNo": "01",
      "credit": 4.0,
      "beginTime": "08:00",
      "endTime": "09:35",
      "beginSection": 1,
      "endSection": 2,
      "placeName": "新主楼A101",
      "weeksAndTeachers": "1-16周 张三",
      "teachingTarget": null,
      "color": "#4A90D9",
      "dayOfWeek": 1
    }],
    "code": "sy2501001",
    "name": "2025-2026学年第1学期",
    "sectionTimes": [{ "section": 1, "start": "08:00", "end": "08:45" }]
  }
}
```

字段注意：

- `datas.code` 本科接口返回的是**学号**而非学期码（研究生适配才填学期码，见 `Schedule.kt` 的 `WeeklySchedule` 注释）——不要拿它当学期标识，也是 PII，展示层注意裁剪；
- `dayOfWeek` 是 1-7 整数；节次由 `beginSection/endSection` 给出（闭区间）；`beginTime/endTime` 为 `HH:mm`；
- `credit` 在 DTO 中按 `String?` 接收（上游数字/字符串不定，宽松解析）；
- `weeksAndTeachers` 是展示用文本，**周次规则以选周查询为准**（逐周拉取或自行解析）。

### 2.5 今日课表

```http
GET https://byxt.buaa.edu.cn/jwapp/sys/homeapp/api/home/teachingSchedule/detail.do?rq=2026-10-13&lxdm=student
```

`rq` 为 `yyyy-MM-dd`，`lxdm` 固定 `student`。响应 `datas: [ { bizName, place, time, shortName } ]`（LSA:131-140）。

### 2.6 考试安排

```http
GET https://byxt.buaa.edu.cn/jwapp/sys/homeapp/api/home/student/exams.do?termCode=<itemCode>
```

注意 Referer 与其他接口不同，多一级 `/home/`：`https://byxt.buaa.edu.cn/jwapp/sys/homeapp/home/index.html`（LSA:215-222）。
响应 `datas: [Exam]`，字段：`courseName, courseNo, examTimeDescription, examDate, startTime, endTime, examPlace, examSeatNo, week, examStatus, examType, taskId`。
**研究生账号访问直接 403**（错误码 `unsupported_portal`，LSA:144-148），客户端要按身份隐藏入口。

---

## 3. 课表 — 研究生（GSMIS）✅

基址 `https://gsmis.buaa.edu.cn/gsapp/sys/wdkbapp`（旧版文档注明的「非旧版 /pyxx/kb/」正确）。
对照实现：`BBAA/shared/src/commonMain/kotlin/cn/edu/ubaa/api/feature/GraduateScheduleUpstream.kt`（下称 GSU）+ `model/dto/GsmisSchedule.kt`。

> 旧版与 TESTING 旧版均把研究生课表当成 HTML 表格解析——**错误**，GSMIS 课表是纯 JSON。

### 3.1 进入门户（会话探测）

```http
GET https://gsmis.buaa.edu.cn/gsapp/sys/wdkbapp/*default/index.do
```

未登录判定（GSU:120-141）：401；或最终 URL 的 host+path 为 `sso.buaa.edu.cn/login`；或 body 含 `<title>CAS Login</title>` / `name="execution"`。

> 旧版文档的 `yjsemaphome/modules/pubWork/getUserInfo.do`「用户信息探测」：UBAA **客户端直连链路**无此请求，GSMIS 链路只有本节及 §3.2/§3.3 三个请求（且有测试断言不得请求它）；服务端 `ByxtService.kt:34` 的预热逻辑会请求它（2026-10-14 核对，此前「全仓库无此请求」的表述不严谨，见 §0.0 第 19 条）。研究生身份判定由 §2.1 的 byxt 探测完成。

### 3.2 开课学期查询

```http
POST https://gsmis.buaa.edu.cn/gsapp/sys/wdkbapp/modules/xskcb/kfdxnxqcx.do
```

无请求体；Ajax 头 + `Referer: .../wdkbapp/*default/index.do`（GSU:33-41）。

响应（`code` 为字符串 `"0"`，数据在 `datas.kfdxnxqcx`，GSU 模型 `GsmisSchedule.kt:7-22`）：

```json
{
  "code": "0",
  "datas": {
    "kfdxnxqcx": {
      "totalSize": 1,
      "rows": [{ "XNXQDM": "20251", "XNXQDM_DISPLAY": "2025-2026学年第1学期" }]
    }
  }
}
```

注意：GSMIS 的学期码格式是 `\d{4}[123]`（如 `20251`），**与 BYXT 的 `2025-2026-1` 不同**，两套体系不要混用。

### 3.3 课表数据（核心）

```http
POST https://gsmis.buaa.edu.cn/gsapp/sys/wdkbapp/bykb/loadXskbData.do
Content-Type: application/x-www-form-urlencoded

ZC=&XNXQDM=20251&XH=&XQDM=
```

四个参数全部传**空字符串**（除学期码），即返回全学期课表（GSU:44-61）。响应必须是 JSON（body 以 `{` 开头）。

**成功码是字符串 `"1"`**（注意与 §3.2 的 `"0"` 不同，`GsmisSchedule.kt:31`——上游自身不一致，实现时勿抽象成常量）。

响应三个顶层数组：

**`jgList[]` 排课行：**

| 字段 | 含义 | 备注 |
|------|------|------|
| `BJDM` | 教学班代码 | 与 rwList 关联键 |
| `KCDM` / `KCMC` | 课程代码 / 课程名 | |
| `XNXQDM` | 学期码 | 必须等于所查学期（校验点） |
| `XQ` | 星期 1-7 | |
| `KSJCDM` / `JSJCDM` | 起止节次 | 数字 |
| `ZCBH` | 周次位图 | 每字符 `'0'`/`'1'`，下标+1=周次 |
| `JASMC` | 教室名 | |
| `JGJSXM` | 教师姓名 | |
| `JCFADM` | 节次方案代码 | 关联 jcfaList |
| `KSSJ` / `JSSJ` | 起止时间 | 数字 HHmm（如 `800`），由节次方案回填 |

**`rwList[]` 课程任务：** `BJDM`、`XNXQDM/XNXQMC`、`XF`（学分）、`SCSKRQ`（首次上课日期，用于反推学期起点，见下）。

**`jcfaList[].skjcList[]` 节次方案：** `JCFADM`、`DM`（节次号）、`KSSJ/JSSJ`。

**学期起点反推**（`GsmisSchedule.kt:42-68`）：用 `SCSKRQ` 减去最早排课的周偏移，推算开学日期；结果必须唯一且为周一，否则视为上游数据异常。这个算法建议原样移植——它是处理上游不给开学日期的必要补丁。

**2026-10-18 WebVPN 修复记录**：`code == "1"` 且 `jgList/rwList/jcfaList` 均为空数组，表示该学期尚未发布排课，是合法空课表；客户端返回空的周次/课程快照并显示“该学期暂无课表”，不再报“结构无法识别”。真实账号修复后成功读取 30 周、7 门课程。此前 WebVPN 模式下 `routedData` 对表单 body 重新打包，导致 `loadXskbData.do` 返回三个空数组；传输层现原样转发 `URLRequest.httpBody`，由同一个 URLSession 负责 Cookie 与重定向。

---

## 4. 成绩（buaascore）✅

基址 `https://app.buaa.edu.cn/buaascore/wap/default/index`（GET 与 POST 是**同一个 URL**）。
对照实现：`BBAA/shared/src/commonMain/kotlin/cn/edu/ubaa/api/local/LocalGradeApi.kt`（下称 LGA）。

> 旧版文档给出的 byxt `grade.do` JSON 接口**不存在**。UBAA 的 `Grade.kt` 中确有一套 `WID/XNXQDM/KCM/XSZCJ` 大写拼音字段的 DTO，但它是**死代码**（全仓库无引用，`cxwdcj` 结构仅存在于 DTO 文件内）；服务端与本地两条链路（`server/.../grade/GradeService.kt:119`、LGA:117）都只用 buaascore。

### 4.1 会话激活（GET）

```http
GET https://app.buaa.edu.cn/buaascore/wap/default/index
Accept: text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8
```

此请求只为激活上游会话 + 登录探测（判定规则同 §1.10），返回的 HTML **不解析**（LGA:33-34, 109-114）。

2026-11-03 固定参考的实际客户端请求补充：上述为模块设置值，Ktor ContentNegotiation 还会在 Accept 后追加 `, application/json`；查询 POST 同样追加，表单 Content-Type 实际为 `application/x-www-form-urlencoded; charset=UTF-8`。Android 当前实现已按独立捕获值对齐，不据此断言学校拒绝不含这些头的请求。

### 4.2 成绩查询（POST）

```http
POST https://app.buaa.edu.cn/buaascore/wap/default/index
Content-Type: application/x-www-form-urlencoded
Accept: application/json, text/javascript, */*; q=0.01
X-Requested-With: XMLHttpRequest
Referer: https://app.buaa.edu.cn/buaascore/wap/default/index

xq=1&year=2025-2026
```

`termCode` 拆分规则（`Grade.kt:77-85`）：`^(\d{4}-\d{4})-(\d+)$`，如 `2025-2026-1` → `year=2025-2026`、`xq=1`。

> **研究生注意（2026-10-13 查漏发现）**：GSMIS 学期码是 `20251` 形式（§3.2），本接口只接受 `2025-2026-1` 形式，调用前必须归一化：取前 4 位为学年起（`20251` → year `2025-2026`、xq `1`；`20252` → xq `2`）。UBAA 原工程**没有**做这个转换（`GraduateSchedule.terms()` 原样透传 `20251`，`parseBuaaScoreTermCode` 收到即抛错，server 中转 `GradeService.kt:54` 同样如此）——研究生直连查成绩在原工程是不可用的，这是本项目要明确补上的缺口。

> 返回是 **JSON，不是 HTML**（旧版文档写「响应：HTML 页面」，错误）。

### 4.3 响应结构

外层是单字母封装：

```json
{
  "e": 0,
  "m": "",
  "d": {
    "xxx-1": {
      "kcmc": "算法设计与分析",
      "kch": "CS101",
      "xf": 4.0,
      "kccj": 92,
      "fslx": "百分制",
      "kclx": "必修"
    }
  }
}
```

- `e` 是 **Int**，`0` 为成功（与 BYXT 的字符串 `"0"` 又不一样——再次提醒勿统一抽象）；
- `d` 是 `Map<String, BuaaScoreCourse>`（key 为课程标识，无业务含义，遍历即可）；
- **`xf`（学分）与 `kccj`（成绩）类型不稳定**：同一字段有时是数字有时是字符串。Swift 侧建议先以 `JSON` 原始值接收，再 `asText` 转 `Double?`（`Grade.kt:87-98` 的做法）；
- `gradePoint`（绩点）上游**不提供**，客户端自行按成绩制映射（TESTING.md §2.2 的映射表需先与学校公布的等级制核对）。

---

## 5. 图书馆座位（booking.lib v4）✅

基址 `https://booking.lib.buaa.edu.cn`。
对照实现：`BBAA/shared/.../local/LocalLibBookApi.kt`（下称 LLB）、`LocalLibBookCrypto.kt`、`LocalLibBookHttpClient.kt`。

### 5.1 CAS 登录链（与 §1 不同，需要手动提取票据）

1. 用**不跟随重定向**的会话 GET：
   ```http
   GET https://sso.buaa.edu.cn/login?service=https%3A%2F%2Fbooking.lib.buaa.edu.cn%2Fv4%2Flogin%2Fcas
   ```
   固定 UBAA 的 CAS GET 同样携带 §5.2 的公共请求头；当前 Rust 已对齐这些头，WebVPN 路线下 Origin/Referer 使用对应网关地址，见[离线审计](_audit/2026-11-03-offline-session-parity-and-agent-review.md)。
2. 手动逐跳跟随 302（**最多 8 跳**），每跳从「当前请求 URL」和「Location 头」提取 `cas` 参数；正则 `[?&#]cas=([^&#]+)`，**查询串和 fragment（`#cas=...`）都要兼容**（LLB:334-399）。
3. 拿到 cas 令牌后换业务 token：
   ```http
   POST https://booking.lib.buaa.edu.cn/v4/login/user
   Content-Type: application/json

   { "cas": "<cas令牌>" }
   ```
   响应 `data.member.token` 即业务 token；缺失则登录失败（LLB:323-330）。
4. **后续所有业务请求的鉴权头**（LLB:275，逐字符对齐）：
   ```http
   Authorization: bearer<token>
   ```
   小写 `bearer`，**与 token 之间没有空格**。这不是标准 Bearer 方案，用通用 HTTP 库默认行为会拼出 `Bearer <token>` 而鉴权失败。
5. 登录失效判定：响应 `message`/`msg` 含「登录失效」「请重新登录」「未登录」→ 清 token 重新走 CAS，**重试一次**，仍失败才报错（LLB:280-292）。

### 5.2 业务端点（全部 POST JSON）

公共头：`Accept: application/json, text/plain, */*`、`X-Requested-With: XMLHttpRequest`、`Origin/Referer: https://booking.lib.buaa.edu.cn`，外加浏览器 UA（Chrome 桌面版，LLB:415-416）。

2026-11-03 固定 UBAA `e8a397fc` 原客户端构造函数与 MockEngine 的实际执行：ContentNegotiation 会把上述 Accept 追加为 `application/json, text/plain, */*, application/json`；WebVPN 包装无路径的 Origin/Referer 时不补 `/`。当前 Rust 公共头和 URL 编码按此对齐；[合成请求证据](_audit/2026-11-03-ubaa-executable-reference.md)只覆盖所列读取场景，不证明真实学校接受。

| 端点 | 用途 | 请求体关键字段 | 响应关键路径 |
|------|------|----------------|--------------|
| `space/pcTopFor` | 楼馆列表 | `day` | `data.list[]`：`id,name,free_num,total_num,children[]` |
| `space/pick` | 分区列表 | `premisesIds`（**字符串**，单个楼馆 ID）、`categoryIds:[]`、`storeyIds:[]`（可选单元素）、`boutiqueIds:[]`、`date` | `data.area[]`：`id,name,premises_id|premisesId,storey_id|storeyId,free_num,total_num` |
| `Space/map` | 分区详情/时段 | `id` | `data.area.{id,name}`；`data.date.list[].{day|date, times[].{id,start,end}}` |
| `Space/seat` | 座位列表 | `id,day,label_id:[],start_time,end_time,begdate:"",enddate:""` | `data.list[]`：`id,name,no,status,status_name`；`status=="1"` 可用 |
| `space/confirm` | **预约（加密，§5.3）** | `aesjson: <密文>` | `data.bookInfo{...}` |
| `member/seat` | 我的预约 | `type:"1",page,limit` | `data.data[]|data.list[]` + 分页字段 |
| `space/cancel` | 取消预约 | `id` | 看 code/message |

- 历史分页依据 `LibraryClient.swift:392–453`：列表为 `data.data[]` 或 `data.list[]`；页码 `current_page|page`、页长 `per_page|limit`、总数 `total|count`、末页 `last_page|lastPage`、下一页 `has_more|hasNextPage`。若有显式下一页标志，必须与总数/末页相容；缺少结束依据不能把任意短页当作末页。镜像每页40条，按页缓存；历史包含进行中/已结束/已取消记录，不将所有记录标为终态。⚠️ 镜像历史分页尚待真实账号响应核验。
- 响应外层 `{ code: Int, message|msg, data }`，**`code` 为 0 或 1 都算成功**（LLB:293-301）。
- 字段名大量存在 `snake_case`/`camelCase` 双写变体（表中用 `|` 列出），解析层两种都要接受。

> 镜像实现（2026-10-21）：上述只读链路已接入。按用户本轮授权，`space/confirm`、`space/signin`、`space/leave`、`space/checkout` 及类型匹配的取消已贯通 Rust/Flutter；逐次确认、单次提交、未知结果不重发、提交后回查。只读历史与新写入仍待真实账号复验，合成测试不替代上游验收。
>
> 2026-12-11 工作树补充（扫码短链与座位匹配）：实拍水墨屏二维码为 `https://booking.lib.buaa.edu.cn/reserve/s/<code>`，匿名不跟随重定向 `GET` 返回 `302 Location: https://booking.lib.buaa.edu.cn/h5/#/booking?area_id=<区域ID>&seat_id=<座位ID>&t=...&m=...`（参数位于 fragment 中）。公开 H5（`booking.1780450282721.js` / `seat.1780450282721.js`）在加载后直接加密调用 `/v4/space/qr_scan`（可能直接落单），而 `AppointmentItem.1780450282721.js` 显示 `index/subscribe` 记录使用 `space`（对应 `Space/seat` 的 `id`）与 `area_id`。镜像端**不调用**自动落单的 `qr_scan`：Rust 侧仅白名单校验 `<code>` 后发起单次不跟随重定向 GET，解包出 `(area_id, seat_id)` 再并发只读拉取 `Space/map`（含 `data.area.name`）与 `index/subscribe` 及对应时段 `Space/seat`，弹出底部面板经用户显式二次确认后复用既有 `space/confirm` 或 `space/signin`/`leave`/`checkout`/`cancel`；⚠️ 实机扫码与真实写入待验收。

### 5.3 预约请求加密（AES-CBC）

`space/confirm` 的预约明文如下（LLB:242）；签到/暂离/离馆也使用 AES-CBC，但明文与日期规则见 §5.6：

```
明文 JSON：{ "seat_id": ..., "segment": ..., "day": "2026-10-13", "start_time": "", "end_time": "" }
密钥：取 day 中的 8 位数字 + 其反转拼接（"20261013" + "31016202"）= 16 字节
IV：固定 "ZZWBKJ_ZHIHUAWEI"
填充：手动 PKCS7 到 16 字节倍数（算法本身 NoPadding）
算法：AES-CBC-NoPadding → Base64 → 作为 aesjson 字段提交
```

（`LocalLibBookCrypto.kt:12-46`）

**Swift 实现注意**：CryptoKit **不支持 AES-CBC**（只有 GCM/ChaChaPoly）。需用 CommonCrypto 的 `CCCrypt`：AES-CBC 为默认模式（不传 `kCCOptionECBMode` 即 CBC），填充直接开 `kCCOptionPKCS7Padding`——与上游「手动 PKCS7 + NoPadding」产出等价密文，无需手写填充（2026-10-14 放宽，见 §0.0 第 21 条）。ARCHITECTURE.md §2 的「仅 CryptoKit」口径已按此修订。

### 5.4 TLS 证书链问题（macOS 风险点）

`booking.lib.buaa.edu.cn` 呈现的证书链不被 JVM/Android 信任，UBAA 在这两个平台对该域名做了**仅限图书馆客户端**的放宽信任（`LocalLibBookHttpClient.kt` 注释 + jvm/android actual）。**iOS/macOS（Darwin 引擎）没有做任何放宽**——可能系统信任该链，也可能同样失败。macOS 首次联调时把这一项列为必测项；若失败，处理方案与安全代价需单独评估（不建议静默全站放宽）。

### 5.5 官网实时空间数据（公开只读）

北航图书馆公开网站的“空间实时数据”组件链接到一个无需图书馆登录的 HTML 页面：

```http
GET https://lib.buaa.edu.cn/engine2/buaa/more/1082575?websiteId=113745&pageId=208561&wfwfid=16662
```

官网主页面通过空间数据组件（应用 ID `1082607`）展示该入口。详情页按 `t_xylxq`、`t_shxq` 分隔学院路与沙河数据，列表中 `图书馆 N 人` 是当前在馆人数；沙河还列出特色阅览室 B1/B2 人数。`预约座位`、`研讨间`、`寄存柜` 的“空闲/总计”字段表示资源余量，不是实时人数或占用率。页面没有公开逐层、逐楼的完整人数分布。

客户端通过不共享校园 Cookie 的 ephemeral `URLSession` 发起 GET，只保存解析后的数字，不保存网页正文。图书馆页面打开时读取并每 30 分钟更新；本机以“校区 + 日期 + 小时”为键保留最近 60 天、最多 4,000 条人数样本，同一小时的重复刷新会替换旧值。趋势按小时汇总；时段估算取最近 60 天内同星期、同小时的样本均值，至少有 3 个历史日才显示。它是本机历史均值，不是官网预测，也不能推断官网没有提供的楼层人数。

Rust/Flutter 镜像当前使用 `send_anonymous` 临时直连通道，不继承用户路线偏好或已回退路线，不发送认证头/Cookie、不导入响应 Cookie（见 §0.3）；五分钟进程查询快照，用户刷新失败保留旧结果。2026-10-20 host公开GET解析两校区通过，只记录状态/条数；镜像未迁移上述60天本地历史与趋势。

### 5.6 当前预约与座位状态操作（前端静态取证，写入未验收）⚠️

2026-10-19 对 `booking.lib.buaa.edu.cn` 的 H5 前端公开静态资源做了只读检查：主包 `/h5/assets/index.1780450282721.js` 及懒加载 chunk `AppointmentItem.1780450282721.js`、`apply.1780450282721.js`、`space.17804502827215.js`。以下端点、请求体与字段来自前端实际调用的 API 包装和页面动作逻辑；**没有使用真实账号发送签到、暂离或离馆请求**，成功语义、次数限制、定位要求和失败提示仍需人工往返验收。

| 端点 | 用途 | 请求体 | 关键说明 |
|------|------|--------|----------|
| `index/subscribe` | 当前进行中的预约 | `{}` | `data[]`；`type` 1=座位、2=研讨室、3/4=研修座位。只有当前记录带动作提示字段 |
| `space/signin` | 签到入座 / 暂离后返回 | 加密体 `aesjson`；明文 `{id, points}` | `id` 为预约记录 ID |
| `space/leave` | **临时离开** | 加密体 `aesjson`；明文 `{id, points}` | 保留座位；学校可能限制暂离时长，超时释放 |
| `space/checkout` | **完全离开** | 加密体 `aesjson`；明文 `{id, points}` | 结束本次座位使用，不可撤销 |
| `space/cancel` | 取消座位预约 | `{id}` | `type == 1` |
| `space/studyCancel` | 取消研修座位预约 | `{id}` | `type == 3/4` |
| `seminar/cancel` | 取消研讨室预约 | `{id}` | `type == 2` |

加密与 §5.3 相同，但密钥日期取**请求当天**：上游 `HY("encrypt", data)` 使用 `new Date()` 的 `YYYYMMDD` 加其反转；`space/confirm` 使用预约日。`points` 在前端是 `{lat, lng, time}`；浏览器定位不可用时提交 `{}`。客户端不申请系统定位权限，统一提交空 `points`，由学校接口决定是否接受。

当前记录的动作提示字段（均按 0/1 解析，历史 `member/seat` 不保证返回）：

| 字段 | 含义 |
|------|------|
| `flag_in` | 可签到入座 |
| `flag_out` | 可临时离开 |
| `flag_leave` | 当前处于临时离开，可返回入座 |
| `oksign` | 可取消预约 |

客户端行为：只在上游明确给出动作提示时展示按钮；临时离开与完全离开都需二次确认；提交后刷新 `index/subscribe`，结果不明确时只提示“待核实”，**不自动重发**。

### 5.7 研讨室预约写路径（前端静态取证，写入未验收）⚠️

`seminar/list`、`seminar/seminar`、`seminar/sift`、`seminar/siftdate` 的只读链路见 [EDUCATION-DATA-MAP.md](EDUCATION-DATA-MAP.md) §3。写入链路的请求体由 H5 `apply.1780450282721.js` 与 `space.17804502827215.js` 的 API 包装补全：

| 端点 | 用途 | 请求体 |
|------|------|--------|
| `seminar/members` | 解析参与人学号 | `{area_id, member_id, begin_time: "yyyy-MM-dd HH:mm", finish_time: "yyyy-MM-dd HH:mm"}`；返回成员对象（含 `id`） |
| `seminar/confirm` | 普通预约确认 | 见下；`earlierPeriods == 0` 时上游页面调用 |
| `seminar/submit` | 分段/提前时段预约 | 见下；`earlierPeriods != 0` 时上游页面调用 |
| `seminar/cancel` | 取消研讨室预约 | `{id}` |
| `seminar/signin` | 研讨室签到 | 页面包装存在，字段未在本轮展开 |
| `seminar/leave` | 研讨室离馆 | 页面包装存在，字段未在本轮展开 |

提交体（不加密）：

```json
{
  "area_id": "<空间 ID>",
  "start_date": "yyyy-MM-dd",
  "end_date": "yyyy-MM-dd",
  "title": "<申请主题>",
  "title_id": "<readonlyTitle 时的主题 ID，否则空串>",
  "content": "<申请内容>",
  "open": false,
  "team": "<参与人 member id，逗号分隔>",
  "mobile": "<11 位手机号>",
  "time": [{"start_time": "HH:mm", "end_time": "HH:mm"}],
  "file": []
}
```

上游页面在 `type_id == 5 && earlierPeriods == 3` 时还要求 `cate_id`；在 `isMouldShow == 1` 时要求上传附件。这两类空间当前客户端不提交，改为提示到学校原系统完成。

客户端行为：提交前重新读取一次 `seminar/seminar` 并核对空档、最短/最长时长和粒度；用户二次确认后才提交；不自动重试；成功后刷新列表并提示到“图书馆 → 我的预约”核对。**真实预约成功语义、名额竞争、参与人校验、取消回查仍未验收。**

> 产品范围勘误（2026-10-19）：本节是历史协议取证，不是当前功能承诺。图书馆仅提供座位预约；研讨室入口使用教学楼 CGYY（§6B）。图书馆 seminar 提交已停用。

---

## 6. 图书目录、馆藏与本人借阅（2026-10-23 部分只读验证）⚠️

新证据：[i 北航协议研究审计](_audit/2026-10-23-ibuaa-protocol-research.md) §4–5。历史 2026-10-13 对 `lib.buaa.edu.cn/opac/*` 的 404 仅对当时域名／路径成立，不否定现站 `https://space.lib.buaa.edu.cn`。BBAA 的 `LibBook` 是空间选座，不是这里的借阅实现。

### 6.1 共同契约与公开读取

同源基址 `/meta-local`；官方 LS/e650、74b9 与 LC/aacb 严格以**数值 `code===0`** 解 `data`；HTTP200 本身不够。前端使用运行态语言／CSRF头，报告不保存值。以下是官方脚本与本轮匿名 curl 的交集，不表示已接入本项目。

> **2026-10-23 实机发现与处置：`space.lib.buaa.edu.cn` 证书链不完整**。该主机只下发叶子证书 `CN=*.lib.buaa.edu.cn`，缺少中间证书 `GlobalSign GCC R3 DV TLS CA 2020`（`openssl s_client` 返回 `Verify return code: 21`）。macOS／浏览器靠系统验证器的 AIA 补链才能成功，rustls 不做 AIA，因此本项目直连曾报 `serviceUnavailable`。
>
> 处置：**不放宽全局 TLS、不改系统信任库、不绕 WebVPN**，改为**按主机作用域**加载该中间证书——`rust/certs/globalsign_gcc_r3_dv_tls_ca_2020.pem`（来自叶子证书 AIA 地址，`CN=GlobalSign GCC R3 DV TLS CA 2020`，签发者 GlobalSign Root CA - R3，`CA:TRUE, pathlen:0`，2029-03-18 到期）只加到 `space.lib.buaa.edu.cn` 专用 client；其他主机仍用默认信任库。回滚＝删除该文件与 `reqwest_transport.rs` 中的常量即可。2026-10-23 实机复验：检索返回真实 9 条结果、馆藏返回真实复本与“可借”状态。
>
> **2026-11-01 补充**：公开统计主机 `lib.buaa.edu.cn` 实测同样只下发同一叶子证书并缺少同一中间证书。该主机现在与 `space.lib.buaa.edu.cn` 共用上述按主机作用域的补链 client；白名单外的相似域名和其他学校主机不能使用该证书。

> **2026-10-23 Android 只读接入（search 与 holdings）**：`POST /opac/search` 与 `GET /opac/bibs/{bibId}/holdings` 已进入 Rust 适配层，使用 `Session::send_anonymous` 无 Cookie 通道；请求不带登录态，响应 `Set-Cookie` 不保存，跨重定向也不共享公开 Cookie。`code !== 0` 归为业务拒绝而不是空列表；`data.holdings` 的 JSON 字符串在 Rust 内二次解码，限制 512 KiB／深度 8／500 条。页面只做检索与复本展示，不提供续借、预约、委托或任何写操作，也不读取本人借阅。字段缺失保留空值，`callno` 兼收数组与字符串，馆藏状态只保留学校原文。**真实服务的完整字段、状态码映射与分页边界仍未验收。**

| 方法／路径（接基址） | 参数／形状 | 证据状态 |
| --- | --- | --- |
| POST `/opac/search?coverFirst=false&disable_facet=false` | JSON `page,pageSize,indexName,sortField,sortType,collapseField,queryFieldList,filterFieldList`；普通综合词项 `{logic:0,field:"all",values:[词],operator:"*"}` | 匿名 page1/size2 成功非空，code0；响应 data含 total/actualTotal/offset/limit/dataList/facetList/extraInfo |
| GET `/opac/search/search_confs`、`/opac/search/_suggest` | suggest参数 fieldName/query/size7；配置决定完整字段／排序 | 静态已见，未逐项实测 |
| GET `/opac/bibs/{编码bibId}/holdings?isMobile=0&relateStat=1` | 实测 `data.holdings` 是 JSON 字符串，二次解码复本数组 | 一条公开书目成功非空；状态映射、所有编码分支待验 |
| GET `/opac/commend/hot1?count=2` | data数组，含 bibId/rank/hotValue/title 等 | 匿名code0；统计公式、月份／校区范围未知 |
| GET `/opac/new/books?page=1&pageSize=2` | data.dataList 等；有 onSelfDate、书目／馆藏相关字段 | 匿名code0非空；不是热门榜 |
| GET `/opac/search/extend/{id}?coversOnly=true`；POST `/opac/search/extend3?coversOnly=true` | 批量 body `{isbns:[],bibIds:[]}`，按bibId取imageUrl | 仅静态；图片域名／非空／占位及白名单待验，不猜封面地址 |

默认 SearchParam 为 page1/pageSize20、idx.opac、relevance/desc、collapseField=groupId；列表 UI total 封顶10000而 maxTotal保留原值。实际样本 callno 在检索为数组、hot为字符串，ISBN/bibId/索书号/册条码不可互换。馆藏数组有 callNo/barCode/library/locationName/circStatus/itemStatus/status/itemsAvailable 等；不能凭字段名或数值猜可借状态。

分类榜静态 GET `/opac/commend/{sort}/byclass` 或 `/bysubject`，query dcpCode/page/pageSize；sort枚举 top/top_loans/top_favorites/top_scores，但实际render未呈现排序控件、未见月份／公式。dcpCode有预编码再URLSearchParams路径，不能擅自简化。端点存在≠完整榜单语义已验证。

### 6.2 本人借阅与隐私

**2026-10-26 工作树补充（非发布/非真实账号验收）**：公开配置
`GET /meta-local/opac/search/search_confs` 的 `data.baseConfs` 本次返回
`loginType=1`、`spaceUrl=https://space.lib.buaa.edu.cn:443/meta-local/opac/cas/rosetta`、
`space.cas.pc.target.url=https://space.lib.buaa.edu.cn/space/casBoard`。
官方静态登录逻辑跳到 spaceUrl；CasBoard 再读 Cookie 会话的用户信息。
证据/哈希见 [接续记录](_audit/2026-10-26-library-loans-integration.md) E1–E4。
App 新增借阅读取：用户点击后通过既有账号 session 对固定 rosetta 入口发 GET，
仅跟随 HTTPS 的 space.lib/SSO 默认端口跳转，不提交密码；最终再读 loans，
不请求完整读者资料。选座 token 和匿名目录 jar 不能代替读者认证。
HTTP 401/登录页按认证未完成处理，不清除全 App 登录；
OPAC 非零业务码仍为业务拒绝，不推测具体含义。
每页 100、最多 100 页/512 KiB、分页一致性校验为客户端保护，**不是上游全量规格保证**。
非空字段类型及多页尚无真实样本；本模块仍需人工安全审查和只读验收。

[本日匿名复核](_audit/2026-10-26-library-loans-auth-followup.md)观察 rosetta 首跳为 SSO `/login`，`service` 解码后精确指向带 `:443` 的同一 rosetta；入口本身未自循环。普通 CAS 与 UNION token 分支不能混用。真实账号此前的循环阶段链没有保存，后续匿名 SSO 请求又遇本机 TLS 失败，故未修改认证协议，也未宣布读者会话已打通。

用户补充日常移动页 `https://space.lib.buaa.edu.cn/mspace/reader/lendList` 后，本次匿名读取成功，定位 `mspace.e16ceef9.js` 的受登录保护路由及 `41a1` 借阅组件，仍按 `page/pageSize` 读取同一 `/opac/users/loans`（官网移动页默认 20 条）。公开配置本次未提供 `space.m.space.url` 或独立移动 CAS 目标，移动分支回退既有 `spaceUrl`；没有证据可用移动参数修复此前真实认证循环。App 的官网外链已改到该移动当前借阅页，不改变认证或请求额外个人信息。静态资源摘要与边界见同一复核记录。


官方 LL/02d9 固定 GET `/opac/users/loans?page=1&pageSize=100`，取 data.items；非空才同 query读 `/loan_max_renew_times`，按册条码合并 maxRenewTimes-renewTimes。本轮已登录本人页：loans HTTP200/code0、items=[]；分页键 currentPage/pageSize/total/items/totalPage。GET `/opac/users/loan_info` 同样成功，data为字符串，不是对象。**只验证成功空态，非空个人字段、分页完备性、会话过期未验收。**

非空字段 loanId/bibId/item.barCode/bibAttrs.title/author/callno/loanDate/dueDate/renewTimes/location/loanType/requestStatus/loanStatus 来自静态组件，不是本人的成功非空样本。剩余次数、按钮可见都不是服务端完整续借资格。

只识别未调用：POST `/opac/users/renew`、`/batch_renew`，预约／委托／取消／书架写。通知详情GET也可能写已读，不默认纳入只读刷新。本人记录主动打开、默认内存、离页／登出／切账号清除；读取记录并不授权持久化、到期通知或阅读画像。待办仍只记 MIRROR-TODO，不在本节另建清单。

---

## 6A. 空教室（源码已核对，真机待验收）

依据：2026-10-15 核对 UBAA main 的 `LocalClassroomApi.kt`、`model/dto/Classroom.kt` 与 `ClassroomViewModel.kt`。此分级仅表示源码证据，未宣称本应用真实账号验收完成。

1. GET SSO service：`https://app.buaa.edu.cn/a_buaa/api/cas/index?redirect=https%3A%2F%2Fapp.buaa.edu.cn%2Fsite%2FclassRoomQuery%2Findex&from=wap&login_from=`，SSO 查询包含 `noAutoRedirect=1`。使用共享 Cookie 激活业务会话。
2. GET `https://app.buaa.edu.cn/buaafreeclass/wap/default/search1?xqid=1&floorid=&date=yyyy-MM-dd`。注意路径为 **buaafreeclass**；旧 BACKLOG 少了一个 a。校区 `1=学院路 / 2=沙河 / 3=杭州`。Ajax 头与 Referer `https://app.buaa.edu.cn/site/classRoomQuery/index`。
3. 响应 `{e:0,m:"",d:{list:{楼栋:[{id,floorid,name,kxsds}]}}}`，`kxsds` 为逗号分隔空闲节次。非零 e、HTML 登录页、结构缺失均报错，不当作无空教室。

Android 客户端失败策略（2026-11-03）：空教室的 CAS 激活及业务查询均检查响应，激活失败不继续查询；明确 483/访问策略禁止保留为 AccessPolicyDenied，不当作凭据过期触发恢复。查询字段、端点、成功码不变；合成回归不证明当前账号真实查询成功。

同日原 Ktor 工厂实际捕获补充：空教室激活和查询使用固定参考 `LOCAL_CLASSROOM_USER_AGENT` 的浏览器 UA；激活含 `Accept: application/json`，查询在模块 AJAX Accept 后还追加 `, application/json`。手动安全 GET 跳转保留上述协商头，Cookie 仍由目标所属 jar 注入，Authorization/Origin/Referer 不沿该通用跳转转发。固定 UBAA 的引擎在 WebVPN 激活遇到绝对 Location 时转直连；本项目保持已认证路线，是显式客户端策略差异。

## 6B. 教学楼研讨室（CGYY，前端/UBAA 协议移植，真实写操作未验收）⚠️

基址 `https://cgyy.buaa.edu.cn/venue-zhjs-server/`。协议依据为 UBAA `LocalCgyyApi.kt`、`LocalCgyyCaptchaSupport.kt`、`LocalCgyySigner.kt`、`docs/features/cgyy.md`，并于 2026-10-19 在已登录浏览器中只读打开学校“培养方案管理应用”页面确认了上游网页结构；**尚未用真实账号完成预约、取消或门锁密码的端到端验收**。

1. **登录与路线**：GET `sso/manageLogin`（直连并跟随 SSO 重定向），从直连 Cookie Store 取 `sso_buaa_zhjs_token`；POST `/api/login`，头 `Sso-Token: <cookie>`，返回 `data.token.access_token`。后续请求头 `cgAuthorization: <token>`（原始 token，无 Bearer 前缀）。CGYY 的 SSO 和全部业务端点都固定直连，即使全局上游路线选择 WebVPN 也不包装到网关；与 UBAA 当前 `LocalCgyyApi` 一致。新版本仅做只读验收，未发送真实预约/取消写请求。
2. **签名**：所有请求带 `app-key`、`timestamp`（毫秒）、`sign`。签名原文为：
   ```
   <prefix><path><按 key 排序的 key+value 拼接><timestamp> <prefix>
   ```
   `prefix = c640ca392cd45fb3a55b00a63a86c618`，`app-key = 8fceb735082b5a529312040b58ea780b`；排除 `gmtCreate/gmtModified/creator/modifier/id/_index/_rowKey`；GET 额外加 `nocache=<timestamp>`；MD5 hex。
3. **只读端点**：
   - GET `/api/front/website/venues?page=-1&size=-1&reservationRoleId=3`：校区/场地/空间组。**2026-10-19 无 Cookie 直连实测为公开接口**，不发送 `cgAuthorization` 也返回 `code=200`；页面因此可以先展示场馆，不能因为后面的登录失败把整页判成“未登录”。
   - GET `/api/codes`：活动类型；未带 token 实测 `code=401 没有权限访问此接口`。
   - GET `/api/reservation/day/info?searchDate=yyyy-MM-dd&venueSiteId=N`：`spaceTimeInfo`、`reservationDateSpaceInfo`、可预约日期、`token`；未带 token 同样 401。
   - GET `/api/orders/mine`：我的预约。当前客户端固定 page1/size20 是实现事实；2026-10-23 官方移动端静态首请求明确 page0/size5，见 §6B.1，不把 page1 当学校起始页契约。
   - GET `/api/orders/{orderId}`：单条订单详情，字段与列表订单共用保守投影。
   - GET `/api/orders/lock/code`：门锁密码/二维码、有效期、预约详情；`qrCode`/`dueDate` 与 `orderView` 摘要按 UBAA 当前实现投影。
4. **预约写路径**：
   - POST `/api/reservation/order/info`：`venueSiteId`、`reservationDate`、`weekStartDate`、`reservationOrderJson`（`[{spaceId,timeId,venueSpaceGroupId}]`）、`token`；项目称预约草稿，官方会将响应 tradeNo／详情／计时／isCaptchaCheck 等交给下一步；是否占槽及生命周期未实测。
   - GET `/api/captcha/get?captchaType=blockPuzzle&clientUid=slider-<ts>&ts=<ts>`：返回 `secretKey`、`token`、背景图、拼图 Base64。
   - POST `/api/captcha/check`：`pointJson`（AES-ECB PKCS5 加密的 `{"x":N,"y":5}`）、`token`。
   - POST `/api/reservation/order/submit`：草稿字段 + `captchaVerification`（AES-ECB 加密的 `<captchaToken>---{"x":N,"y":5}`）+ `token`。
   - POST `/api/orders/new/cancel/{orderId}`：取消。
5. **验证码**：UBAA 的做法是灰度边缘匹配求解滑块；本项目已按用户明确要求移植该算法。该行为会改动项目原先“不自动绕过验证码”的红线，使用者需自行承担上游使用条款与风控风险；实现中不保存验证码图片，只在内存中完成一次匹配。

2026-10-22 镜像实现：Rust 沿用本节端点与字段，验证码采用用户手动拖动，AES-ECB 与签名仍由 Rust 完成；学校 token、密钥、预约 token 不跨 FFI。草稿前、手动验证后均复核空档，未知单元格不可提交。提交 / 取消只发送一次；受理不等于成功，须查回匹配订单 / 取消状态。无明确结果时保持写入保护，用户先只读回查并确认已核对。该实现仅有合成与界面证据，不能标记为真实写入验收。

2026-10-22 本轮闭环补充（仅客户端行为，不改变上游协议）：预约/取消前写入本机账号摘要隔离的最小 pending 标记，内容只有版本与布尔值；无 token、表单或手机号，损坏/不可写拒绝继续写。正常入口 native gateway 绑定发起账号作为前置条件，身份仍由 Rust 会话派生。HTTP 错误、未知业务码、解析失败与认证失败都保留核实保护；`BusinessRejected` 只读 v1 分类不得用于证明写入未生效。显式强读的最近 20 条必须展示后再确认，一次性核对凭据绑定账号/身份代次且 120 秒内有效；不能用空列表证明没落单。订单审批码沿用既有 Swift/UBAA 映射，未知状态不推断通过；取消资格必须明确满足状态及开始前 4 小时限制，最终仍强读复核。共享解析 v1 五字段与历史错误契约不变，新增审批与资格只在 live 投影中提供。未增加分页/门锁码或自动验证能力。

2026-10-27 工作树补充：按 UBAA 当前 `LocalCgyyApi` 接入订单详情和门锁码只读查询；学校用途为空或允许降级的读取失败时使用其十项内置用途并明示来源，认证错误不降级。门锁码只保留内存投影、无快照和定时轮询，空密码与读取失败分开。新增合成 `cgyy.order` / `cgyy.lockCode` 契约和页面回归；未复制 UBAA 的预约重试，真实预约、取消及门锁码读取仍未验收。

> 图书馆空间预约系统（`booking.lib.buaa.edu.cn/v4/seminar/*`）是另一套系统，本页不再作为“研讨室”入口；其只读/预约代码保留在 `Features/Library/`，但与教学楼 CGYY 不可混用。

---

### 6B.1 2026-10-23 官方前端静态修订（未执行写）

来源与精确 hash/module/UTF-16偏移见[审计 §7](_audit/2026-10-23-ibuaa-protocol-research.md)。这些断言更新协议证据，**不能宣称故障根因或真实写入已验收**。

> **2026-10-23 Android 实现同步（仅合成回归）**：下列静态差异已在 Rust 侧按“有界、可回滚、不降低保护”的方式落地，Flutter 只改传参形态。真实学校写操作仍未执行。
> - `read_orders`：首请求 `page=0&size=5`（官方移动首请求），最多 4 页，遇短页／重复 id／`totalElements` 即停；返回可见行数而非宣称历史完整。
> - `week_start`：取 day 响应 `reservationDateList[0]`（回退 `ableReservationDateList[0]`，且必须是合法日期）；缺失时**省略** `weekStartDate`，绝不回填预约当天。
> - 草稿响应不再丢弃：保留 `tradeNo` 参与回查比对；草稿自身的 token 不覆盖 day 的 orderToken。
> - 验证码坐标：Flutter 传 `x`（滑块偏移）与 `width`（背景图宽），Rust 计算 `310*x/width`、保留两位小数并夹在 `[0,310]`；不再按原图像素直传。
> - 验证成功后额外 day 若返回**不同的** token，则在任何 POST 前返回 `notSubmitted`（既不盲删复核也不静默换 token）。
> - 提交回查：必须 id＋预约日期（且双方都有 `tradeNo` 时也要一致）才记 `accepted`，否则保持待核实。
> - 未落地（证据不足）：`spaceId/timeId` 是否应为字符串、`repCode`/`success` 双字段冲突处理、`reservationType==-1` 分支、持久 UUID 风格 `clientUid`；`venueSpaceGroupId` 继续显式 `null` 并已有字节级断言。

- 官方 `/mobileOrders` 模块 d119 发 `{page:currentPage-1,size:pageSize}`，初始 currentPage1/size5，非管理员走 `/api/orders/mine`；解 content/totalElements。首请求 page0 有直接静态依据；服务端排序／新单落页／异步可见仍未知，修订须有界翻页而非只换一个数字。
- day响应 `reservationDateList[0]||""`→weekStartDate；不是无条件预约当天，也不能凭名改成周一。day token→orderToken，info成功回调保留响应并覆盖其token为day值。
- info请求的spaceId/timeId来自split、为字符串；group不适用时显式null。最终submit值来自info响应，reservationType==-1分支group同样显式null。因此Rust null不能笼统判错，Swift nil省略也不能天然认定正确；两阶段类型与签名字节须分别验证。
- info响应被消费的字段含 tradeNo/orderDetailList/venueInfoBean/计时/isCaptchaCheck；现两端丢弃响应存在建模缺口，但静态读取不证明服务端必返／必填。验证码成功的这条官方链直接submit，没有额外day；再次day是否轮换token／info是否占槽仍未知，不盲删复核。
- 官方预约滑块 GET `/api/captcha/get` 带 captchaType/clientUid/ts，POST `/api/captcha/check` 带 pointJson/token，均按 `repCode=="0000"` 解 repData。现 success 解析需双字段兼容／冲突证据，不因静态不同就断言真实失败。
- 显示宽330px，协议 `x=310*parseInt(moveBlockLeft)/parseInt(setSize.imgWidth)`、y5，可小数；非天然图片像素。不能只把Rust整数上限从310放宽到1000。挑战secret存在才加密，未读任何实际挑战。
- isCaptchaCheck有条件分支，官方本地clientUid为持久UUID风格；均需成功样本才能调整。官方提交文案与审批分开；本项目强读、单写、未知核实、账号隔离不可降低。

## 6C. 智慧校车（脚本静态＋本人查询页面观察，未购票）⚠️

> **2026-10-23 Android 当前源码**：`e149f90` 已从仅外链扩展为**应用内公开时刻表**，读取既有官方公开页面 `https://www.buaa.edu.cn/info/1065/1762.htm` 并投影其 HTML 表格的双向班次、运行/发车时间和计划可乘人数；不把可乘人数当实时余票。保留官方来源入口，来源地址由 Rust 投影提供，Flutter 只检查通用 HTTPS URI。解析与合成测试不能证明当前官方班次仍有效；临时调整以原页面为准。历史仅外链处置不再是当前入口描述，但未因此发布新包或完成真机验收。动态 `/wechat/ShiftsSearch` 仍不接入：缺完整只读事务及认证入口证据，不代理购票。2026-10-26 工作树新增独立 `liveSource` 元数据，分别指向智慧校车首页与公开时刻表原文，不将原文链接误作余票页。

站点 `https://zhihuixiaoche.buaa.edu.cn/wechat/indexPage`。同页脚本：POST `/wechat/ShiftsSearch`，form字段 up_origin_name/up_terminal_name/shifts_date/act=search，动态CSRF头；按 data.success和list读取。用户查询后页面显示12班及差异余票，**尚未捕获该单次事务的完整网络字段形状，method/body来自脚本，不把UI成功等同完整协议验收**。

> **2026-10-25 授权实测定证（负结果）**：账号所有者提供本人凭据，经既有 CAS 链路登录成功后携会话 Cookie 直连访问——`/wechat/indexPage` 仍返回 100 字节脚本 `alert('未获取到认证信息，请退出后重新进入')`，匿名 `curl` 结果相同；`POST /wechat/ShiftsSearch` 返回 **403**（text/plain，3 字节）。**这只能证明该次普通 CAS 会话未能建立校车认证，不能证明校车永不支持 CAS 或动态余票不可接入**。其会话可能来自独立外部入口，具体授权方式仍待证据。动态余票当前未接通：尚缺可验证认证入口、完整事务与资格契约。2026-10-26 公共入口仍返回认证提示；客户端将静态原文与智慧校车入口分开，不再将二者混称，未绕过认证或购票。凭据仅经环境变量进入一次性探针进程，探针已删除，未入库、未打印、未持久化。

2026-10-26 [官方入口复核](_audit/2026-10-26-shuttle-auth-followup.md)：办事大厅公开 `GET /api/home/all-search?keyword=校车` 返回成功并列出服务 `id=1333`，其 URL 与后勤官网仍指向旧 HTTP 根地址，无附加授权参数；本次该根地址 404，HTTPS `/wechat/indexPage` 仍要求认证。未执行官网点击路径中的最近应用写入，不将公开卡片读取称为完成实际授权链；仍缺官方宿主授权跳转及完整成功只读事务。

**随后按用户给出的准确根址复核**：`http://zhihuixiaoche.buaa.edu.cn/` 返回 302 到 `/wechat/CASLogin`（两种浏览器 UA 观察一致），`https://zhihuixiaoche.buaa.edu.cn/wechat/CASLogin` 返回 302 到学校 SSO `/login`，其中 `service` 为 HTTP 的同一 CASLogin 地址。此前直接 indexPage 跳过了已定位的业务 CAS 引导，不能再称校车只支持未知的“独立认证”；早先 404 不是稳定结论。真实/演示 `liveSource` 已改为 HTTPS CASLogin，由用户主动交给外部浏览器；App 不导入浏览器会话、不改写 service、不跟随携 ticket 的 HTTP 回跳。应用内余票仍缺合法认证回程及完整成功只读事务，未登录或购票。

非摆渡余票先 open_seat_num-student_num-teacher_num，再按type/is_parttime/currentTime/ticket_all_minute/seat_retain_num分支扣保留，负数夹0；摆渡显示“摆渡车”，不显示计算值0。此为当前身份展示算法，匿名可见性、资格、票价、时间单位／时区、所有放票分支未验。时刻表通知发布日和适用日分开，不用计划人数代余票。POST退款、购票、订单、团体票等未调用。详见[审计 §6](_audit/2026-10-23-ibuaa-protocol-research.md)。

## 6D. 阳光打卡与 TD（统计只读）

**2026-12-23 只读接入**。见[官网静态证据、匿名验证与 macOS 本人只读记录](_audit/2026-12-23-exercise-and-notices.md)。macOS 真实账号在校园应用激活后可读取统计。未核对官网逐项显示，未验 Android 真实账号。

- 在本人身份已确认后，先用当前会话执行 §6A 第一步的校园应用激活 GET。复用原请求、跳转和响应检查，跳过第二步教室数据查询。遇登录页按模块需授权停止，激活完成再检查账号代次。

- 使用现有会话访问官网 OAuth 入口 `https://app.buaa.edu.cn/uc/api/oauth/index`。仅接受阳光站首页回调的单个 code，遇登录页停止。在 `https://ygdk.buaa.edu.cn/api/Front/Clockin/` 下 GET `User/campusAppLogin`，uid、token 仅在 Rust 本次查询内使用。
- POST 表单 `Classify/getList` 取唯一体育分类。用 `classify_id` 和同一身份字段 POST `Clockin/getCount`，两项均只读。`code=1` 解包 result 或 result.data，-98 表示模块需登录。账号代次变化丢弃结果。无密码重发、无照片上传、无自动提交。
- 官网以 `term_good_count_show` 展示学期认定，`term_count` 仅为提交次数。认定加上 `td_count` 和 `match_count` 才能给出合计。周展示取 `week_count` 和 `week_num` 的较小值，学期目标仅取返回的 `term_num`。缺失显示未确认，不以扣减前的 `term_good_count` 或提交数替代认定次数。

**手动提交的历史研究**。应用仅提供官方入口，由本人在外部平台办理。完整原站hash与UTF-16偏移见[审计 §8](_audit/2026-10-23-ibuaa-protocol-research.md)；设计见[方案 §12.7](NEXT-STAGE-PLAN-2026-10-23.md)。不把阳光活动打卡与iClass课程签到混同。

- YM/1172：逻辑路径 `getList/getCount/get/clockin` 在 `/Front/Clockin/Clockin/` 下；上传 `/Front/Upload/File/post`。base由部署origin/path再拼api，**最终URL未实网确认**。get包装除登录外转POST并合并身份字段，code==1解包；不是HTTP POST即写。UTP重复合并的线缆编码仍待验证。
- 体育／艺术表单K共同字段 `start_time,end_time,place_type,place,isopen,form_time_fmt,images,classify_id,item_id,item_name`，艺术另 `thought,issync`。分类／子项目动态加载；moment X生成Unix秒字符串，时区、跨天、合法时长和补录政策仍未确认。
- 地点手填，place_type1校内/2校外；已读表单无坐标／定位SDK调用，不能凭整站阴性检索断言没有宿主安全校验，亦无依据现在申请定位权限。
- 至少1最多3张本人出镜图，JPG/JPEG/PNG、每张5MiB；多次FormData字段file上传→file_name数组JSON字符串→K.images，再一次clockin。上传本身为写；部分成功与提交未知要分别保护，不自动重传或删残留。
- 官网isopen默认1公开广场。方案建议新草稿向学校请求 `isopen=0`，上传前确认页醒目告知；这是客户端提议，服务端是否接受／私密是否真实生效必须实测。证据不足时不得把界面标成“已私密／不会公开”，并应阻断真实提交。首期不承诺艺术issync博雅同步（未见可达切换及完整协议）。
- clockin响应静态读取record_id、period_id/term_id、体育week_count/week_num或艺术month_count/month_num。周月超额／非周期提示来自**提交之后**，不是前置拒绝；已记录、有效计数和审核／考勤不可混同。
- YD/2860按record_id查询详情是回查候选，未实测；无ID超时用人工记录核验，不靠模糊列表或空列表自动判断结果。不照搬官网缺业务catch/finally／单飞门禁的行为。
- 下一阶段必须做到上传前本人确认、账号绑定、批次单飞、一次clockin、未知不重发、重认证不重放、失败清理敏感本地临时数据、按ID只读核验。照片处理／EXIF、上传残留权限、服务器幂等、所有字段规则尚未知；真实写须另明确授权。

---


## 6E. 校园卡余额（官方前端与脱敏结构，真实 App 验收中）⚠️

证据索引：[2026-10-28 校园卡余额协议](_audit/2026-10-28-campus-card-balance.md)。仅只读校园卡余额，不接入银行卡、消费明细、充值、挂失、转账或支付密码。

- 统一认证：`GET https://pass.cc-pay.cn/login?backUrl=<官方当前页>&channel=BUAASSO`。匿名观察返回 302 到 `https://sso.buaa.edu.cn/login?service=https%3A%2F%2Fpass.cc-pay.cn%2Flogin`；沿用现有 CAS/Cookie 会话，不复制浏览器 Cookie。
- 校园卡列表：`GET https://pass.cc-pay.cn/api/campus_cards`，官方 model 读取 `response.data.data` 数组，并取首项 `stuNo` 作为余额参数。该标识只在 Rust 进程内使用，不跨 FFI、不写日志。
- 余额：`GET https://pass.cc-pay.cn/api/campus_card/balance?stuNo=<值>`，官方页面读取 `response.data.balance`。金额由 Rust 精确转换为整数分；`unclaimedAmount`、`status` 不进入本客户端投影。
- 失败：匿名 `GET /api/campus_cards` 虽为 HTTP 200，正文是 `success=false,type=401`；`/api/user` 可见 `sub_type=4000011`。业务 `type=401` 按会话失效，不把 HTTP 200 当成功，不伪造 0 余额。
- 证据边界：真实请求/响应头及统一认证方式已确认；所提供 HAR 未含成功响应正文，字段形状来自官方 dashboard 前端。真实 App 回跳、金额与官网一致性仍未验收。

## 6F. 学术文化公开列表（工作树，只读）

证据索引：[2026-10-28 公开入口复核](_audit/2026-10-28-student-services-public.md)。匿名读取，不携带个人凭据，不做全站镜像或后台批量抓取。

- 首页：`GET https://www.buaa.edu.cn/index/xswh1.htm`，只接受 HTTP 200 且最终主机仍为 `www.buaa.edu.cn`。
- 列表字段：`li id="line_u14_*"` 内的 `h4` 为类型、`h3` 为标题；`p.sj` 的隐藏 `span` 是发布日期，其余文字是活动时间，`p.dz` 是地点。发布日期不得当作活动日期或截止日。
- 详情：`../info/1076/<id>.htm` 归一化为 `https://www.buaa.edu.cn/info/1076/<id>.htm`，用户点击后交外部浏览器，不自动读取附件或名单。
- 分页：官网按倒序文件页码排列，逻辑页 `p` 对应“当次总页数 + 1 - p”。后续页先读取首页当次总页数，再请求 `/index/xswh1/<倒序页码>.htm`；不得把某次观察到的 63 页或 `62.htm` 固定为永久规则。
- 失败形态：未匹配到列表项、标题为空或 ID 重复按结构变化处理，不能转换成确认空；成功结果使用 5 分钟进程缓存，失败保留旧快照和原成功时间。真实设备、原文跳转和官网对照仍未验收。
- 隐私边界：请求不携带账号 Cookie 或认证头；响应的 `Set-Cookie` 不写入学校登录会话。该列表无需登录。

## 6G. 就业活动公开月历（工作树，只读）

证据索引：[2026-10-28 公开入口复核](_audit/2026-10-28-student-services-public.md)。只读取公开宣讲会／双选会月历，不接报名、收藏等写操作。

- 请求：`GET https://career.buaa.edu.cn/f/recruitmentFair/ajax_calendar_list?time=YYYY-MM`；`time` 为严格的 `YYYY-MM`，月份范围 `01`–`12`。发送 `Accept: application/json`；使用 HTTPS 官方域名，不使用账号凭据。
- 响应：只接受 HTTP 200、最终主机 `career.buaa.edu.cn`、JSON `state=1` 且 `data` 为数组。`id` 与 `title` 必须是非空字符串且 ID 不重复；其他已观察字段为 `campus`、`field`、`startTime`、`endTime`、`fairTypeName`、`status`、`url`，仅保留字符串值，缺失或非字符串的可选字段投影为空字符串。`field` 投影为地点，根相对路径补成就业网绝对链接。
- 失败语义：JSON 结构错误、`state` 非 1、`data` 类型错误、重复 ID 或必需字段缺失按结构变化处理；失败保留原快照与原成功时间。成功空数组是有效空结果。当前进程缓存 5 分钟。
- 证据边界：2026-10-28 匿名请求观察到 HTTP 200、`state=1` 与 135 条数据；首个 15 秒请求超时并只收到部分正文，随后延长等待才完整返回。样本只证明当次公开读取；不据此推断状态码含义、取消语义、分页、限流或其他日期形态。真实非空设备验收仍待完成。
- 隐私边界：请求不携带账号 Cookie 或认证头；响应的 `Set-Cookie` 不写入学校登录会话。就业日历为匿名公开读取。

2026-11-03 补充匿名结构复核：`time=2026-11` 返回 HTTP 200、`state=1` 和 23 条记录。本次记录的 `id`、`title`、`campus`、`field`、`startTime`、`endTime`、`fairTypeName`、`status`、`url` 均为字符串；另观察到字符串字段 `typeName`、`link`、`type`、`fairType`、`startTimeFormat`、`startTimexs`、`endTimeFormat`、`linkUrl`，尚未确定其业务含义，不据此新增投影或操作。响应 SHA-256 为 `363da96e96fc9c6ed2ac7e54d30497f86db98040dcc3f9b3789f123e9b6bba9e`；只保存结构和摘要，未保存记录值。该类型观察不覆盖其他月份、空值变体、权限或设备，详见 [当次研究](_audit/2026-11-03-ibh-static-protocol-research.md)。

## 6H. 财务收入查询（网上财务综合信息系统，工作树只读，待真机验收）⚠️

参考线索：`CoolwindHF/Auto-BUAA-icw` 协议研究与 WebVPN 网关跳转边界补齐。仅提供助研津贴、助学金、劳务费等本人财务录入记录的按需只读查询，不涉及任何资金写操作、后台常驻轮询或外部通知。

- **门户认证**：`GET https://sso.buaa.edu.cn/login?service=http%3A%2F%2Ficw.buaa.edu.cn%2Fcheckbuaa.aspx`，复用既有 SSO Cookie 会话，不重发密码。手动有界跟随跳转（最多 12 跳），仅允许白名单主机 `sso.buaa.edu.cn`、`icw.buaa.edu.cn`、`chaxun.icw.buaa.edu.cn`；对已知 `icw.buaa.edu.cn` 同路径 HTTP 回调安全升级为 HTTPS，WebVPN 下解包网关相对 `Location` 并识别 `d.buaa.edu.cn/login` 为 `webvpn_login_required`，最终须落于 `https://icw.buaa.edu.cn/Newindex.aspx`。
- **票据跳转与登录**：`GET https://icw.buaa.edu.cn/jump.aspx?sysid=wscx`（禁自动跟随）返回 302 `Location` 至 `https://chaxun.icw.buaa.edu.cn/gxzhcxzhb/login?Userid=...&Cypt=...&Stamp=...`；随后 `POST https://chaxun.icw.buaa.edu.cn/api-zhcx/login`，表单 `username=<Userid>&password=<Cypt>&yzm=yzm&stamp=<Stamp>`，`Referer` 为该跳转地址。响应 `code == 200` 取 `data.token`（一次性查询 JWT，仅存当次请求内存）。
- **分页读取与字段白名单**：`POST https://chaxun.icw.buaa.edu.cn/api-zhcx/getStudentSRCX`，头 `Authorization: Bearer <token>`，JSON `{"userId": "<Userid>", "currentPage": page, "limit": 100}`。响应 `code == 200` 下兼容现行 `data.{mx, total}` 与旧结构 `data.{data, count}`；校验分页总数一致与 `lsh` 无重复，防死循环。金额字段 `je`（应发）、`se`（税额）、`sfje`（实发）在 Rust 内按十进制精确转为整数分；仅白名单投影 `lsh`、`ffxmmc`（发放项目）、`zy`（摘要）、金额三项、`slbfb`/`sl`（税率）、`lrrq`（录入日期）、`nian`、`yue`，**严禁透传证件号、银行卡号等敏感字段**。
- **失败与隐私边界**：`code == 401` 或 HTTP 401 按模块认证要求处理，不清除全局会话；金额默认遮挡、不落盘、不写日志，离页/后台/切账号立即清除内存数据。真实账号与双路线待真机验收。

## 6I. 门户个人指标与网费流量（统一门户与网络自助，工作树只读，待真机验收）⚠️

参考线索：统一信息门户 `it.buaa.edu.cn` 与校园网自助服务 `zfw.buaa.edu.cn` 公开前端与脱敏结构。仅按需只读读取账户余额指标与流量明细，严禁接入充值、缴费或套餐变更写操作。

- **门户引导与指标（`it.buaa.edu.cn`）**：
  1. 探针与引导：先 `GET https://it.buaa.edu.cn/personal/frontend/data/info`（桌面浏览器 `User-Agent`、`X-Requested-With: XMLHttpRequest`、`Referer: https://it.buaa.edu.cn/home/`）；遇 `e == 10013` 或 3xx/401/403/登录页时，走一次 `GET https://it.buaa.edu.cn/manage/common/login/index?redirect=https%3A%2F%2Fit.buaa.edu.cn%2Fhome%2F`（携带 `Referer: https://it.buaa.edu.cn/home/`，不可将 `redirect` 缩为根相对 `/home/` 以免 WebVPN 下落到网关根路径报错），经 `/manage/common/cas_login/30001` 与 SSO 建立门户会话并落于 `/home/` 后复核 `info`（`e == 0`）。
  2. 配置项：`GET https://it.buaa.edu.cn/personal/frontend/data/items?type=personal_data`，成功码 `e == 0`，从 `d.data[]` 提取 `net.netFee`（网费余额）、`book.bookNum`（待还图书）、`mail.unread`（未读校内邮件）、`wangPan.wangPan`（云盘剩余空间）的动态配置 `id`（不跨次缓存）。
  3. 指标详情：`GET https://it.buaa.edu.cn/personal/frontend/data/detail?id=<id>`，`e == 0` 读取 `d.data.value` 与 `unit`。单项指标失败独立保留错误，不丢弃其余成功项。
- **网费流量表（`zfw.buaa.edu.cn`）**：
  1. 优先 `GET https://zfw.buaa.edu.cn/home`（桌面浏览器 `User-Agent`、`Referer: https://zfw.buaa.edu.cn/pay/card`）；遇 3xx/401/403 或登录页时走一次 `GET https://zfw.buaa.edu.cn/sso/cas/index`（`Referer: https://zfw.buaa.edu.cn/home`）→ SSO → `/pay/card` 引导后再读 `/home`（`/pay/card` 仅作认证落点，绝不提交充值表单）。
  2. HTML 解析：按最近祖先 `table` 定位含“已用流量”“免费流量剩余(不含套餐)”“计费流量剩余(不含套餐)”表头（忽略空白与全角括号差异）的流量主表，跳过无 `data-col-seq` 的占位/汇总行，通过表头 `data-col-seq` 匹配各产品行对应列；产品行内嵌套餐子表（含“套餐名称”“统计”表头及 `可用流量：...` 按钮）单独按 1024 进制折算计入免费剩余，隔离套餐子表第 3 列“有效期 `0天`”，防止误判为流量列结构错误。
- **隐私边界**：按需读取、网费金额默认遮挡、不落盘、不写日志，离页/后台/切账号立即清除内存。真实账号待真机验收。

## 6J. 课程评教状态查询（SPOC 评教系统，工作树只读，不接提交，待真机验收）⚠️

参考线索：`fontlos/buaa-api` `tes` 模块协议核对（替代已过期的旧候选 `app.buaa.edu.cn/buaapj`）。**严格限定纯只读状态检查**，不接入问卷题目拉取或 `submitSaveEvaluation` 评教提交写接口（同时规避 API 提交导致网页端按钮失灵的上游缺陷）。

- **CAS 引导**：从业务端 `GET https://spoc.buaa.edu.cn/pjxt/cas` 发起（使 WebVPN 网关自动改写 `service` 参数并写入 `PJXTINCO` Cookie，避免直接请求未包装 `service=` 导致 WebVPN 下验票 500），有界跟随 `sso.buaa.edu.cn` 与 `spoc.buaa.edu.cn` 重定向建立 `/pjxt` 会话；识别网关 `/login` 为 `webvpn_login_required`。若 SSO 已签发 `ticket=` 回调后 `pjxt` 跳往 `/pjxt/authentication/require`（HTTP 500，常见于未纳入本科评教系统的研究生账号），按当前账号无待评教任务返回空列表；签发票据前的网关/上游 5xx 仍报 `ServiceUnavailable`。
- **评教任务读取**：`GET https://spoc.buaa.edu.cn/pjxt/personnelEvaluation/listObtainPersonnelEvaluationTasks?yhdm=<当前登录学号>&pageNum=1&pageSize=10`（纯 JSON GET，不附带无证据的 `X-Requested-With` 头）。响应 `code == "200"`（兼容数值 `0`/`200`）；若当前无任务列表为空，返回确认无待评任务而非报错；存在任务时提取首项任务 `rwid`、任务名称 `rwmc` 与可选学年学期 `rwxnxq`/`xnxq`。
- **问卷与课程完成状态**：
  1. `GET https://spoc.buaa.edu.cn/pjxt/evaluationMethodSix/getQuestionnaireListToTask?rwid=<rwid>`，读取问卷列表（提取各问卷 `wjid` 与问卷名称 `wjmc`）。
  2. 对每个 `wjid` 顺序或有界读取 `GET https://spoc.buaa.edu.cn/pjxt/evaluationMethodSix/getRequiredReviewsData`（有 `rwxnxq` 时优先带 `wjid` 与 `xnxq`，为空或异常时兼容单 `wjid` 查询）。校验 `result` 容器（兼容数组或 `result.list`，拦截外层 `code == 200` 但内嵌 `content.status >= 400` 的异常响应），投影课程名称 `kcmc`、被评人/教师名称 `bpmc`（兼容 `bprm`/`jsxm`）、已评状态 `ypjcs`（已评次数 `>= 1` 为已评、`0` 为未评，兼容 `ypjzt`/`sfyp`，其余保留未知）。
- **边界约束**：仅展示本学期评教任务、总课程数、已评/未评计数与课程明细，并提供官方评教系统链接交系统浏览器完成实际评教；模块 401/403 归为 `ModuleAuthRequired`，不污染全局登录态。真实账号待真机验收。

## 6K. 图书馆云打印（print.lib.buaa.edu.cn，工作树读写，实网写操作待真机验收）⚠️

证据分层：2026-12-17 匿名实网核验 `https://print.lib.buaa.edu.cn` TLS 证书链完整、`client/new/cprintPc/{cprint.html,js/cprint.js,js/printDoc.js,js/printDev.js,js/common.js}` 表单字段与状态位掩码、`POST /api/client/Auth/Check`（匿名返回 `code=4`）及 `GET /api/client/Auth/SSoPage`（匿名返回 `code=0` 及 `/authcenter/toLoginPage` 跳转至 `sso.buaa.edu.cn`）✅；需登录会话后的上传、队列查询、逐页预览、删除与打印点读取对照 `BUAASubnet/UBAA` 参考实现与官方前端脚本，待真机真实账号验收 ⚠️。

- **隔离认证与会话恢复**：
  1. 云打印站使用独立的 `SESSIONID` / `OSESSIONID` Cookie，且与主会话隔离：上游适配器在按账号代次与路线隔离的内存 `Session` 中执行登录与请求（仅从主会话拷贝只读 Cookie 快照参与 `sso.buaa.edu.cn` 换票，绝不把云打印 Cookie 写回主会话，退出登录或清理缓存时同步清空）。
  2. 会话建立顺序：`GET /client/new/cprintPc/cprint.html` 预热 → `POST /api/client/Auth/Check`（空请求体须显式带 `Content-Length: 0`）→ 返回 `code=4` 或未命中当前学号时请求 `GET /api/client/Auth/SSoPage?backurl=<当前路线编码后的 cprint.html>` 取回 `/authcenter/toLoginPage?...` 并有界（≤ 8 跳）跟随重定向；若上游 `doAuth` 回调返回 `http://print.lib.buaa.edu.cn/api/client/Auth/SSOLogin` 明文地址，客户端强制升级为 `https://` 后继续跟随 `Auth/UniEntry`（兼容落回 `cprint.html` 或 `cprint.html?sessionId=...`）并复核 `Auth/Check`（`code == 0` 且 `result.szLogonName` 等于当前学号）。
  3. 业务响应用 `code == 0` 判成功、`code == 4` 或 HTTP 401 判模块会话过期（`ModuleAuthRequired`，不触发全局登出），其余非零 `code` 保留 `cloud_print_code_<code>` 归为 `BusinessRejected`。
- **文档上传（单次非幂等写）**：`POST /api/client/CloudPrint/Upload`（`multipart/form-data`，直连 `Origin: https://print.lib.buaa.edu.cn`，WebVPN 下 `Origin: https://d.buaa.edu.cn`，`Referer` 为 `cprint.html`；`BackURL` 为当前路线编码后的 `printDoc.html?t=<ms>`）。客户端发送与 UBAA 实测对齐的 8 个 multipart 字段：`szPath`（文件字节与白名单后缀，单文件 ≤ 32 MiB）、`dwColor`（`1`=黑白，`2`=彩色）、`dwPaperId`（`-1`=自动，`9`=A4，`8`=A3；图片与 `.txt` 遇自动强制降为 `9`）、`dwDuplex`（`1`=单面，`2`=短边双面，`3`=长边双面）、`dwFrom` / `dwTo`（全部页或图片均为 `0`）、`dwCopies`（`1..=999`）与 `BackURL`。可选本机零依赖将 8-bit RGB/灰度 JPEG（含 EXIF 旋转）封装为单页 PDF 1.4（`/Filter /DCTDecode`）再上传，使照片在队列中可预览。仅 302/303 跳转至同源 `/client/new/cprintPc/printDoc.html` 且唯一 `code=0` 判 `accepted`，非零 `code` 或 HTTP 413 判 `rejected`，其余判 `uncertain`（禁止自动重发，提示刷新队列核实）。
- **待打印队列、逐页预览与删除**：
  1. `GET /api/client/PrintJob/Get?timestamp=<ts>`：读取 `dwJobId`、`szJobName`、`dwCreateDate`（`YYYYMMDD`）、`dwCreateTime`（`HHMMSS`）、`dwCopies` 与 JSON 字符串 `szPaperDetail`（`dwBWPages + dwColorPages` 为总页数）。与上传使用独立桥接锁，队列查询慢响应（实网偶发 ~30s）不阻塞上传。
  2. `GET /api/client/PrintJob/PreviewPage?timestamp=<ts>&dwJobId=<id>&dwCreateTime=<raw>&pageNo=<1..=pages>`：返回 Base64 PNG（校验 `\x89PNG\r\n\x1a\n` 魔数）；原格式图片返回 `code=1` 时向用户提示改用 JPEG 转 PDF 重传。
  3. `POST /api/client/PrintJob/Del`（JSON `{"dwJobId":"<id>","dwOldJobId":"<id>"}`，单次非幂等写）：用户确认后单次提交，`code=0` 判 `accepted`，HTTP 200 非零 `code` 判 `rejected`，其余判 `uncertain`。
- **自助打印点（只读）**：`GET /api/client/Station/GetSrvList`（分组 `dwSN`/`szName`）+ `GET /api/client/Station/GetList`（设备 `dwDevSN` 除以 1000 关联分组，`dwStatus` 按官网 `printDev.js` 十进制位掩码 `20|200|400|800|1000|2000|10000` 判不可用、`2` 判忙碌、`1` 判空闲、`0` 判未开放，`dwTrayPaper1..4` 映射 `9`=A4/`8`=A3，`dwProperty` 位 `1/2/4/8` 映射打印/复印/扫描/彩色）。
- **安全与资金红线**：上传仅将文档入队，不涉及自动扣费（学生需在自助文印机现场刷卡/扫码确认打印计费）；严禁接入 `set_payurl`、充值或支付密码修改接口；文件内容、预览图与打印站 Cookie 仅驻留内存，不落盘不入日志。

## 6L. 北航云盘（bhpan.buaa.edu.cn，AnyShare 7.0.6.3，工作树一期实网读写，实网操作待真机验收）⚠️

证据分层：2026-12-18 匿名实网核验 `https://bhpan.buaa.edu.cn` 部署版本为 AnyShare `7.0.6.3`（构建 `20250526`），`/api/eacp/v1/auth1/login-configs` 返回 `thirdauth.id="BHMoudle"`（CAS 2.0 重定向至 `sso.buaa.edu.cn`）、双因素认证与图形验证码及涉密密级模式均关闭，并从公开 Web 前端包（`main.2582f47f.chunk.js`）与匿名 HTTP 探测实证 OAuth2 首两跳跳转、各微服务可达性以及单文件 `osbeginupload(reqmethod: "POST")` + `multipart/form-data` 上传形态 ✅；需登录会话后的目录读写、全盘搜索、秒传/上传下载与分享另存对照 `BUAASubnet/UBAA` 及 `fontlos/buaa-api` 协议契约，当前工作树已在零改动 `docs/network-freeze.json` 前提下完成一期全栈实网接入（`codecs/bhpan.rs`、`adapters/bhpan_http.rs`、`services/bhpan_service.rs`、`api/live/bhpan.rs`、`native_bhpan.dart`），真实校园账号只读与单次写入仍待真机验收 ⚠️。

- **微服务实网可达矩阵（2026-12-18 匿名探测）**：
  1. 已部署（匿名返回 HTTP 401/400/200）：`efast/v1`（含 `entry-doc-lib`、`owned-doc-lib`、`folders/{id}/sub_objects`、`dir/list`、`quota/user`、`quota/doc-lib/{id}`、`dir/size`、`dir/create`、`dir/rename`、`file/rename`、`dir/move`、`file/move`、`dir/copy`、`file/copy`、`file/delete`、`dir/delete`、`file/getsuggestname`、`file/predupload`、`file/dupload`、`file/osbeginupload`、`file/osendupload`、`file/osinitmultiupload`、`file/osuploadpart`、`file/oscompleteupload`、`file/osdownload`、`entry-item` 等）、`ecosearch/v1/file-search`、`eacp/v1/perm1/check`、`doc-center/favorites/*`、`doc-share/v1/*`、`shared-link/v1/links/{id}`、`open-doc/v1/{file-preview,file-download,file-unarchiver}`、`recommendation/v1/portrait/my-recent-action`、`ecotag`、`metadata`。
  2. 未部署（匿名确认 404 或网关无服务）：`wps-proxy`、`wopi`、`yozowo-proxy`、`docset`、`/webfoxitreader/`、`/onlyoffice/`、`/dav`、`/webdav`；媒体转码接口 `file/playinfo` / `play` / `playthumbnail` 实测挂起超时。
- **路由、认证隔离、写安全与协议边界**：
  1. **直连守卫与隔离认证**：个人文档库、共享文档库、全盘搜索与另存到个人云盘固定仅支持**直连模式**（WebVPN 下在发起任何网络请求前直接返回 `AccessPolicyDenied("bhpan_direct_only")`，绝不自动切线或重发密码）。直连 OAuth2 握手在独立内存 `Session` 内完成（仅对 `sso.buaa.edu.cn` 发送主会话 Direct `CASTGC`，绝不向 `bhpan.buaa.edu.cn` 发送 `CASTGC`，`client.oauth2_token` 与临时 `login_challenge` 不回写主 Cookie 容器）；`bhpan_token` 仅驻 Rust `ModuleTokens` 按 `(generation, route)` 隔离，退出或切换账号即销毁，不落盘不跨 FFI。
  2. **匿名收件分享隔离**：`GET /api/shared-link/v1/links/{id}` → 无密 `GET /link/{id}` 或有密 `POST /link` → 直接从 `Set-Cookie` 原始响应头提取 `link_token:<id>`（因 `CookieJar` 严格遵循 RFC 6265 拒收含冒号名称）→ `GET /api/efast/v1/entry-item` + `POST /api/eacp/v1/perm1/check`（`download`/`create`/`modify` 权限探测，失败默认关闭）。匿名分享链路不依赖个人登录，WebVPN 下亦可打开与浏览；另存个人库时同时携带个人 `Authorization: Bearer` 与分享 `X-AS-Authorization: Bearer <link_token>`。
  3. **目录浏览与全盘搜索**：个人/共享/部门/群组目录优先使用分页 `GET /api/efast/v1/folders/{encoded}/sub_objects?limit=1000[&marker=...]`（上限 10 页，仅 `next_marker` 为空才标 `complete=true`，404/405 兜底 `POST dir/list`）；收件分享目录使用 `POST /api/efast/v1/dir/list` 并诚实标注 `complete=false`。全盘搜索使用 `POST /api/ecosearch/v1/file-search`（`quick_search: true`、`dimension: ["basename"]`、`range: []` 或 `["gns://<folder>*"]`），前端剥离 `<em/>` 高亮标签。
  4. **写操作与一期零冻结传输边界**：名称校验严格拦截空串、首尾空白、`.`/`..`、`\` `/` `:` `*` `?` `"` `<` `>` `|` 及控制字符（≤ 255 字符）；目录创建、重命名、移动、复制与上传默认使用 **`ondup=1`（同名冲突拒绝，不静默覆盖；`ondup=2` 为自动改名）**，并按条目类型严格区分 `dir/{rename,move,copy,delete}` 与 `file/{rename,move,copy,delete}`。上传分流：仅个人文档库先探 `file/predupload`（前 200 KiB MD5）→ 命中则 `file/dupload`（全量 MD5 + 8 位小写十六进制 IEEE CRC32，微秒级 `client_mtime`；若 HTTP 200 响应体漂移直接判 `Uncertain` 不发起二次上传）；未命中或向可上传分享目录上传时，≤ 100 MiB 走官方 Web 前端实证的 **`file/osbeginupload(reqmethod: "POST", usehttps: true)`** → 独立裸 `HttpTransport::send` `POST multipart/form-data`（零学校 Cookie、零 Bearer、禁重定向、严格 HTTPS 与回环/私网/链路本地/ULA/CGNAT/IPv4 映射地址拦截；0 字节空 `authrequest` 跳过对象传输直连 `osendupload`）→ `file/osendupload`。单文件下载（桌面 ≤ 100 MiB，Android SAF 内存保存受 `HomeworkFileSaver.LIMIT` 约束为 ≤ 20 MiB）同样经 `file/osdownload` 校验签名地址并剥离 `Cookie`/`Host`/`Authorization`/`Range` 等禁用头后裸 `GET` 获取。**二期延期项**：> 100 MiB 分片 `PUT`、Android > 20 MiB 与大文件流式落盘读写（突破 30s 传输超时）以及我的分享改删（`PUT`/`DELETE`）仍需后续显式窄范围解冻传输层后实施。

## 7. 本期不接入的系统（中转接口说明）

旧版文档第 6-15 节（博雅 BYKC、SPOC、操场 CGYY、阳光打卡 YGDK、iHome、空闲教室、课程评价、iclass 签到、考试安排中转版）记载的 `/api/v1/*` 路径全部是 **UBAA Ktor 中转服务器的自有路由**（见 `BBAA/docs/tech/server-routes.md`），不是北航上游直连协议。本项目架构为仅直连（ARCHITECTURE.md §9.1.3），这些接口**无法使用**；上述系统若未来要接入，每个都需按 §6 的逆向流程重新取证（其中博雅/操场还涉及上游自定义加密，见 DEEP-ARCHITECTURE-REVIEW.md §3）。此处不再罗列。

### 7.1 BBAA 原版作业实现对照（2026-10-15）

BBAA 原版并非只有一个作业来源，而是同时实现了两套直连上游：

- **希冀 Judge**：`shared/src/commonMain/kotlin/cn/edu/ubaa/api/local/LocalJudgeApi.kt`。先访问 `sso.buaa.edu.cn/login?service=http%3A%2F%2Fjudge.buaa.edu.cn%2F` 激活 Cookie，再访问 `judge.buaa.edu.cn/courselist.jsp?courseID=0`、课程选择页和 `assignment/index.jsp`，解析 HTML 课程、作业和详情。原版列表缓存 TTL 为 5 分钟，详情缓存 TTL 为 2 分钟。

  **2026-10-16 更新**：本项目将 CAS 激活链接改为 `service=https%3A%2F%2Fjudge.buaa.edu.cn%2F`——照抄 `http` 会在 macOS ATS 下以 `-1022` 失败（明文跳转被拒），https 已验证能完成激活与后续读取。真实课程列表结构与客户端预期仍不一致，且当前验收账号没有希冀作业，因此希冀来源在本项目暂时下线（`HomeworkSource.enabled = [.spoc]`），作业页只展示 SPOC；代码、协议研究与测试保留，待真实页面脱敏样本补齐后重新启用。

Judge 作业详情页同时包含开始/截止时间、满分、题目表格、题目提交状态及得分。桌面端现按原版本地客户端解析题目行并显示整体进度和分数；读取详情前重新选择所属课程，避免依赖共享会话中偶然残留的当前课程。Judge 解析仅用于只读信息展示，不暴露作业提交操作。
- **SPOC**：`LocalSpocApi.kt` + `LocalSpocSupport.kt`。通过 `spoc.buaa.edu.cn/spocnewht/cas` 获取 token，再调用 `sys/casLogin` 获取 `RoleCode`；当前学期和课程来自 `inco/ht/queryOne`、`jxkj/queryKclb`，作业分页来自 `inco/ht/queryListByPage`。分页参数使用 AES-CBC（key `inco12345678ocni`，IV `ocni12345678inco`，零填充）后 Base64 编码。

  **2026-10-18 WebVPN 实测契约**：先 GET `/spocnew/` 预热 SPA，再一次性跟随 `/spocnewht/cas` 的完整重定向链（SSO → `/spocnew/cas?token=...&refreshToken=...`）；回调页即使返回 404 也必须访问，以建立后续请求依赖的会话。随后 POST `/spocnewht/sys/casLogin`，body 必须是原始 JSON `{"token":"..."}`，Header 使用 `Token: Inco-<token>`。成功响应为 `code == 200` 且 `content` 是对象；角色可从 `rolecode`、`jsdmList` 或 `role[].jsdm` 解析。不要把 body 解包后重编码，也不要手工覆盖 Cookie；必须让同一个 URLSession Cookie 会话贯穿 SPA、CAS 和业务 POST。按此修复后真实账号读取 13 项 SPOC 作业。

作业页时间字段：分页记录的 `zykssj` 是开始/发布时间、`zyjzsj` 是截止时间。UBAA 对 ISO-8601 毫秒与时区输入做归一化；Swift 客户端现按同类格式解析并在列表中分行展示发布与截止时间。某条记录若上游字段为空或无法解析，仍明确显示“未确认”，不伪造时间。

提交状态字段 `tjzt` 按已知字符串/代码映射为已提交或未提交；原实现对未知非空值保留 `UNKNOWN`，并由 `submissionStatusText` 附上原始文本。Swift 端同步保留可选 `statusDetail`，仅在状态未知时用于卡片/详情的“上游状态”说明，展示最多 48 个字符；该值缺失时仍显示“待确认”，不改变状态判断或筛选。

原版只读详情通过 `GET /spocnewht/kczy/queryKczyInfoByid?id=<assignmentId>` 获取作业正文、时间与分值，通过 `GET /spocnewht/kczy/queryXsSubmitKczyInfo?kczyid=<assignmentId>` 获取提交状态与提交时间；课程查询还提供教师 `skjs`，作业分页项提供课程标识 `sskcid`（BBAA 映射为 DTO `courseId`）。桌面端将该标识作为可选 `courseID` 保存到作业模型与缓存，老缓存缺失时仍可读取；这里只保留已观察字段，不推断任何提交请求参数。BBAA `SpocApiBackend` 接口只定义 `getAssignments()` 与 `getAssignmentDetail()`，`LocalSpocApi` 也只有这两条读路径。当前检查未发现 SPOC 作业上传/提交方法或可引用的上传端点；这只是对当前 BBAA 源码的限定性结论，不代表上游不存在该功能。桌面端详情查询据此按只读实现，上传仍等待正常浏览器操作的脱敏 HAR、字段/附件协议和人工确认。

2026-10-16 只读检查 SPOC 官网当前静态 SPA bundle `js/app.cf9bd4cf.js`，发现前端 API 模块声明 `POST /kczy/submitKcz2`，请求体通过导入依赖的 `stringify` 函数序列化并标注 `application/x-www-form-urlencoded`；同一模块还声明 `GET /kczy/queryFjList`（查询参数）及多个作业列表/详情方法。进一步检查该模块的定义、导出映射与函数引用：`submitKcz2`（局部函数 `E`）和 `queryFjList`（局部函数 `J`）均只见定义、未见模块内调用，也未导出。这是“静态 bundle 含未见调用的路由包装”证据，不能证明当前页面实际使用它们；仍未确认字段、权限角色、附件 ID 绑定、响应成功条件或提交后查询是否权威。bundle 中另出现 TinyMCE 编辑器使用的 `/fileManagerSystem/uploadFullfile`（multipart 字段 `file`）与 `/customFileManagerSystem/editorUploadFile`；前者在编辑器上传 handler 中被调用，二者当前只能标为通用编辑器上传链路，不能据此认定为学生作业附件上传。公开的同名 `.js.map` source map 返回 404，无法借助映射文件还原组件调用关系。BBAA `SpocAssignmentsResponse` 另含学期名称/代码，桌面端本轮开始保留这两个查询上下文字段用于界面提示；该学期信息不能替代来源完整性判断。桌面端继续保持只读，待正常网页操作的脱敏 HAR 或可关联的页面调用证据后再实现。

2026-10-16 CUA 运行态对一个列表作业打开详情，界面成功显示授课教师、提交状态、发布时间、截止时间和作业分值；该条目的正文未由上游返回，界面提示原站点检查。因系统窗口截图捕获当前不可用，本次 UI 证据来自应用无障碍树；这是已打开页面的状态证据，不代表正文字段对所有 SPOC 作业均为空。

`/api/v1/judge/*` 和 `/api/v1/spoc/*` 仍是 BBAA 服务端中转路由，本项目不调用它们。当前 Swift 工程保留 Judge 与 SPOC 两个直连 provider 和统一作业模型；SPOC AES-CBC 有 UBAA 黄金向量回归测试。2026-10-18 在 WebVPN 下按上述 SPA 预热/完整回调/原样 body 规则实测读取 13 项作业；SPOC 全课程完整性与发布字段逐条正确性仍需继续核对。希冀来源暂时下线（见上），当前真实账号请求仍在课程列表阶段报结构无法识别；重新启用 Judge 前必须取得脱敏页面样本并由本人逐项对照详情页提交状态。

### 7.1.1 SPOC 上传与提交补充探查（2026-10-25）

本次授权登录及学生作业详情页面验证了教师附件、文件提交方式、次数和精确时间的可见性；未上传文件、未执行正式提交。当前公开 `app.c5dc702c.js` 的学生路由经 `chunk-5669dd74.6bab02af.js` / `61b4.save()` 调用 `d891.hf`，可关联到 `POST /kczy/submitKcz2` 的 form 包装，修正 §7.1 旧版 bundle 中“只见定义、未见导出/页面调用”的证据边界（旧版历史观察保留）。学生附件使用 `inco-filesystem/fileManagerSystem/uploadFile` 分片及 `mergeFile` 合并，回调文件 ID 绑定 `scwjid`，不能混用编辑器上传接口。此为静态调用链证据，不是实网写入成功契约；完整分片参数、成功条件和写后回查仍未验收。详情与提交内容组件还关联教师附件、允许提交方式、次数、已提交文件及评阅附件。资源摘要、字段、工程缺口与风险边界见 [探查记录](_audit/2026-10-25-spoc-homework-submission-research.md)。本轮不新增产品写入口。


### 7.1.2 Android 作业文件实验适配（2026-10-25）

工作树新增独立 HomeworkSubmissionSource / HomeworkFilesGateway、教师及已提交文件信息、附件下载、实验分片上传与确认提交/回查。SPOC 协议只在 upstream adapter；core/UI 不包含学校 URL、token 或 form 字段。默认关闭真实上传，通过 `experimental-homework-upload` 显式编译启用；小组及非文件作答不支持。实验请求采用 chunkNumber/chunkSize/currentChunkSize/totalSize/identifier/filename/relativePath/totalChunks 与 multipart file，MD5 为 identifier；尾片允许包含余数。上述分片细节与响应处理仍是**待真实验证的适配候选**，不是新的学校实测契约。最终写单次发送，未知只回查；成功判定需文件 ID/提交方式匹配及次数增长。详情仍允许字段缺失，不将空正文解释为没有教师附件。实现、测试层级、重启/孤儿文件限制及开关见 [集成记录](_audit/2026-10-25-spoc-homework-integration.md)。未使用真实作业执行写入。


### 7.1.3 文件模块真实只读修正（2026-10-26）

通过当前 Rust 实现分别执行默认路线与显式 WebVPN：登录、16 项作业列表、两项学生作业详情/附件 workspace 成功；鉴权下载教师附件 43,413 字节与已提交附件 3,200,881 字节，均核对 PDF 文件头。普通只读 `queryKczyInfoByid` 应只传 `id`；错误附加编辑页 `falg=xstj` 在实测返回空 content，已从该读取路径移除并补回归。此结论限于已抽查读取，不据此修改或宣称学生编辑页的权限协议已完成验证。没有调用上传/合并/提交接口，真实写入仍未验收。见 [真实只读记录](_audit/2026-10-26-spoc-live-read-acceptance.md)。

后续[公开静态复核](_audit/2026-10-26-spoc-submission-protocol-followup.md)确认 `newup/newup1` 共用 `61b4` 提交组件，文本/链接使用 `wbsrnr/wzurl`，小组传递 `xztjfs/teamid`（提交映射 `ssxzid`）并有组长 UI 门禁。字段存在不等于当前账号具备小组代表资格，也未验证后端富文本/URL 处理及实际回查，因此仍不开放这些新写方式。客户端上传候选适配另修复矛盾响应：去重或合并若含显式非数值 200 的业务码，必须在读取文件 ID 前拒绝，不能把失败转为上传成功；这是合成回归约束，不宣称学校实网出现过该响应。


### 7.1.4 SPOC 课程学习只读扩展（2026-10-26，静态证据与实测分开）

来源：[当前公开 SPA 调用链研究](_audit/2026-10-26-spoc-learning-static-research.md)。主 bundle 为 `app.c5dc702c.js`，研究记录各 chunk 的 SHA-256、webpack 模块及函数；该来源只证明前端请求构造，不自动证明服务器当前接受、响应非空或覆盖完整。基础鉴权沿用 §7.1 `Token: Inco-…`、`RoleCode` 和业务 `code==200/content`。

| 只读能力 | 请求形状（相对于 `/spocnewht`） | 响应/上下文及证据边界 |
| --- | --- | --- |
| 学生课程 | GET `/kc/queryXskcListPage`，URL query `pageNum/pageSize`；官方 UI 默认 1/100 | PageInfo `list/hasNextPage`，课程 `kcid/kcmc/xnxq`。`jsmc` 作授课教师、学期代码的人类名称尚未证实，缺值不补造。 |
| 学生课程栏目 | GET `/kczxdhl/queryKcdhlList`，URL query `kcid/sflx=2` | 树 `children[]`；学生 UI 父 `lmlxdm=0`→子 `01` 是公告、父 `3`→子 `32` 是测验。子节点 `id` 是下游栏目 ID，不是课程 ID；多候选不能擅自取首个。课程卡片的 `lmid_gg` 是另一条公告快捷来源，不混作测验栏目。 |
| 公告列表 | POST JSON `/kcgg/queryKcggList`，`{sslmid:<公告栏目id>,kcid,sfxs:1}` | UI 读取标题 `bt`；发布态时间 `zhxgsj`，否则 `cjsj`。旧候选 `fssj` 没有本轮证据。 |
| 公告详情 | POST JSON `/kcgg/queryDgKcgg`，`{id}` | 正文 `nr`，附件 `fjlist[].wjid/wjmc`；标题/ID 必有性仍需非空样本。客户端先验证公告属于指定课程列表，不执行官网旁路标读。 |
| 公告附件 | GET `https://spoc.buaa.edu.cn/inco-filesystem/fileManagerSystem/downLoadFile?scjlid=<wjid>` | 只允许已验证公告详情中的附件，不与课程资源下载端点混用。 |
| 课程资料根/目录 | POST `/kcwj/queryListPageXs`（根）或 `/grwj1/queryKcwjListgr`（子目录），参数在 **URL query**：`pageNum,pageSize,pid,mcTab,kcid,lmlxdm,wjlx`（UI 另透传 `pxfs`） | 根 `pid=0`，目录取已列行 `id`；PageInfo `list/hasNextPage`，行 `id/wjmc/sfwjj/sfkxz/wjhzm/czsj`。本客户端仅允许本课程根列表可证的一层目录；页大小、分页上限、重复ID拒绝、从属与下载大小限制为本地策略，不是学校保证。 |
| 单资料下载 | GET `/grwj1/getWjids?ids=<row.id>` 先检查；`flag==1` 方可 **POST** `/grwj1/downLoadFile?id=<row.id>`，JSON `{}`，blob | UI `flag==0` 拒绝。下载前重新核对课程、目录、列表行及下载资格；文件内容不能仅按 JSON/HTML MIME 全拒或全放行，应防错误信封/登录页伪文件。 |
| 测验只读列表 | POST **form** `/csgl/queryCsglXsList`，`kcid,flag=xs,id=<测验栏目id>` | `content.list`；UI 读 `id/csmc/kssj/jzsj/mf`，`mf` 是满分，**不是本人得分**。未确认个人得分字段就保留未知；空列表不证明栏目/课程无测验。 |

**严格排除**：`/kcgg/updYdb`（标读）、`/kc/addKczxFwjl3`（访问记录）、`myTask` 旁路、测验入口/开始/作答/提交，以及上传、删除、同步、发布等。GET 不等于无副作用，不能整体复制网页点击流程。只读客户端不执行上述请求，也不自动在浏览器打开测验页。

工作树以独立 domain 端口 → upstream 协议/缓存 → core → account-bound bridge → Flutter gateway/业务类型传递数据；失败旧快照仍携带 failure/stale，不能当本次新成功。公开包不包含本节工作树扩展；合成回归、真实只读探查与 Android UI/设备验收分别记录。


---


### 7.2 iclass 签到状态与手动提交（写协议尚待真实验收）

候选流程最初来自 BBAA `LocalSigninApi.kt` 与模拟测试。2026-10-15 经用户授权的临时账号，通过北航 WebVPN 浏览器会话对真实服务进行了只读请求观察；没有执行签到提交，未保存原始响应或账号字段。

2026-11-03 固定 UBAA `e8a397fc` 原客户端构造函数与 MockEngine 的实际执行：下列入口、app session 和当天读取均携带 `Accept: application/json`；当前 Rust 读取头已对齐。该项仅为[离线请求对照](_audit/2026-11-03-ubaa-executable-reference.md)，不增加真实账号或写入验收。

- 认证入口：`https://iclass.buaa.edu.cn:8346/?type=jumpMyCenter`。正常 SSO 会话跳转后，最终 URL 查询中含 `loginName`；本项目从重定向 Location/最终 URL 提取，不记录该值。
- app session：GET `https://iclass.buaa.edu.cn:8347/app/user/login.action`，查询参数 `password`（空值）、`phone`（上一步 loginName）、`userLevel=1`、`verificationType=2`、`verificationUrl`（空值）。本次观察到 HTTP 200、`STATUS=0`，响应 `result` 含 `id` 和 `sessionId`；两值仅用于内存请求，不持久化。
- 当天列表：GET `https://iclass.buaa.edu.cn:8347/app/course/get_stu_course_sched.action`，查询参数 `id`、`dateStr=yyyyMMdd`，请求头 `sessionId`。本次观察到 HTTP 200、`STATUS=0`、`total=2`、返回 2 条记录；字段名包括 `id`、`courseName`、`classBeginTime`、`classEndTime`、`signStatus` 等。脱敏观察到 `signStatus` 值 `0` 和 `1`；BBAA DTO 将其解释为未签到/已签到。
- 源码差异复核（2026-10-21）：当前 UBAA `LocalSigninApi.kt:263–268` 的签到辅助函数在直连采用 HTTP 8081（提交带 `/eschool/`），WebVPN采用 HTTPS 8347（提交不带该前缀）。Ginkgo macOS与Rust镜像沿用HTTPS 8347；尚无本轮直连写入实测，不宣称两条路线完全等价，也不自动降级到明文HTTP。
- 历史日期查询沿用同一 GET 与 `dateStr=yyyyMMdd`，依据当前 `CheckInClient.loadOnDate(account:date:)`（92–94行）与225–230行；返回字段/状态解析不变。镜像限制日期不晚于学校今天；同日期快照复用、跨日期隔离；无课程/未签到不推断缺勤。⚠️ 本次历史日期尚未真实账号验证，不能用先前当天响应替代。
- 此次真实请求经官方 WebVPN 网关转发。当前开发环境直连 iclass 时 TLS 握手失败；本项目因此仅为只读 iclass 查询增加窄范围回退：直连遇到 `secureConnectionFailed` 后改由 `d.buaa.edu.cn` 转发，并按 BBAA `LocalWebVpnSupport.kt` 的 URL 编码和重定向规则处理。固定向量和模拟请求链测试通过；2026-10-15 CUA 实测收到 WebVPN 网关 HTTP 200 页面，但尚未提取到 loginName。当前错误会明确提示 WebVPN 尚未返回 iclass 认证信息，不能据此宣称签到状态已成功读取。
- WebVPN CookieStorage 为隔离的进程内临时存储，不写入文件或 UserDefaults。若只读回退收到网关登录页，ViewModel 将暴露 WebVPN 认证不可用状态；UI 在 Keychain 有用户选择保存的凭据时提供显式会话重建按钮，未保存凭据时提示重新登录，不会自动读取/保存新的密码。该恢复按钮仅重建现有 WebVPN CAS 会话，不发送签到写请求；重建成功仍需 iclass 回查成功才算状态已确认。
- UBAA 原版 `LocalSigninApi.kt` 按学号隔离 iclass session，并在课程查询业务状态拒绝时刷新 session 后仅重试一次幂等 GET（第 38-40、71-103、188-218 行）；本项目现已对齐这两项行为。参考实现将部分其他 HTTP/业务异常转换成成功空列表；本项目仍把失败与真实空列表分开，保留最后成功快照并显示最后核对时间。未识别的 `signStatus` 映射为“状态待确认”。
- 2026-10-16 运行截图显示 WebVPN CAS 已验证，但课程列表的 iclass `STATUS` 被拒绝。旧 UI 曾把连续业务拒绝错误显示为“学校会话已失效”；现改为单独的 iclass 未确认错误。HTTP 401/SSO 跳转时先清除旧 iclass session 并重建、重试一次；若主学校会话复核仍有效，再进行一次有界状态回查。已保存凭据的用户还可显式重建临时签到会话。没有改写协议，也没有自动重试签到写请求。
- 2026-10-16 CUA 只读复测中，WebVPN CAS 已验证，课程查询连续返回 `STATUS=2`。BBAA 原实现会把所有非成功状态刷新一次后再返回空列表，无法区分无课和认证错误；公开 iclass 用户脚本明确将当天课程查询的 `STATUS=2` 解析为空结果。桌面端现仅对该查询状态返回空课程快照，并避免无意义的 session 刷新；其他端点和未知业务状态仍保持错误处理。该状态码含义有第三方代码佐证和本机运行态吻合，但尚无官方协议文档确认。
- 页面出现、定时轮询和会话状态变化可能同时请求签到状态；实现现跳过进行中的刷新，并折叠重复课程 ID。若重复 ID 的字段或签到状态不一致，将显示待确认且不提供签到按钮。该处理有合成响应回归测试，不代表已观察到真实响应含重复 ID。
- 本项目对 SSO 跳转、app 登录和课程查询分别记录脱敏 OSLog 阶段、HTTP/业务状态或网络错误域/码；日志不得包含 loginName、sessionId、Cookie、查询串或响应正文。重定向诊断仅记录状态码与 Location 形态，不记录 Location 内容。
- 服务器时间戳端点为 `GET https://iclass.buaa.edu.cn:8347/app/common/get_timestamp.action`（`STATUS=="0"`，读取 `timestamp`），用于组装课程签到码查询参数（`courseSchedId`、`timestamp`），完成后通过当天课程列表只读回查 `signStatus` 确认状态。
- 本项目对 SSO、app 登录、课程查询和服务器时间阶段分别记录脱敏日志；日志不得包含 loginName、sessionId、Cookie、查询串或响应正文。应用内状态变化提示与用户授权后的通用通知已接入；真机完整闭环与后台/休眠行为仍待人工验收。

只读字段以真实 WebVPN 转发响应为据；真机闭环与后台通知仍待验收。

> 镜像实现（2026-11-24 更新）：Rust/Flutter 已接入入口 SSO、app login、当天/历史课程查询与 `get_timestamp.action` 实时签到码矩阵生成，字段与状态语义按本节；`STATUS=2` 只对当天课程查询解释为空，其他非成功 `STATUS` 返回业务拒绝；重复记录按 `id` 或课程时间合并，状态冲突显示待确认；同场次不同 ID 仅在存在未签到目标时保留独立入口，已签到等无需操作的记录折叠为一行。前端通过 `prepare_checkin_qr(course_id, revalidate_course, offset_ms)` 获取由 `ginkgo_domain` 编码的布尔矩阵（学校原始 URL 不跨 FFI），支持前台 4 秒定时刷新（`offset_ms=0`）、退后台暂停、单张覆写保存至系统相册（默认 `+2000ms` 前向缓冲，上限 `MAX_QR_TIMESTAMP_OFFSET_MS = 15_000`，超出直接返回参数错误）、Android 端一键拉起智慧北航（`cn.edu.buaa.wxwork` / 备选 `com.tencent.wework`）与静默通知栏动作「刷新码到相册」以及状态只读回查。**防误改保护（2026-11-23 真机扫码确认）**：二维码基准地址 `http://iclass.buaa.edu.cn:8081/app/course/stu_scan_sign.action`（不含 `/eschool` 前缀）已经维护者本人真机扫码验证可用，**禁止**凭外部参考库追加 `/eschool` 前缀；同时上游应用内直接提交已迁往 `8181/app/course/stu_auto_sign.action`，旧 `stu_scan_sign.action` 直接 POST 写操作已停用（仅保留供扫码端识别），不得将未接线的旧写常量重新启用为直接提交入口。

### 校园通知公开列表（2026-12-23）

见[匿名实测记录](_audit/2026-12-23-exercise-and-notices.md)。按来源独立走 send_anonymous 直连 HTTPS GET。只解析首个列表页，详情交用户在浏览器打开。新闻网保留原有最多 5 条。无可识别记录视作结构变化。失败保留该来源旧快照及原成功时间。

| 主机 | 路径 | 标题与发布日期 |
| --- | --- | --- |
| news.buaa.edu.cn | /tzgg.htm | h3、pub_date |
| jiaowu.buaa.edu.cn | /tzgg/xszq.htm | h5、i |
| graduate.buaa.edu.cn | /syxw/tzgg.htm | font、i |
| xszx.buaa.edu.cn | /xwgg/tzgg.htm | a、span |
| tyb.buaa.edu.cn | /xwdt/gggs/tzgg.htm | h3、span |

新增来源仅接受同源 `/info/数字/数字.htm`。研究生院另接受同源 `/content.jsp` 和经核对的 urltype、wbtreeid、wbnewsid 参数。发布日期不当作截止时间。

### 7.3 2026-10-18 教育系统只读数据盘点

在用户明确授权的测试账号上，先完成 WebVPN CAS 登录，再逐项发起幂等 GET/查询请求；没有执行预约、取消、签到、评教或其他写入。结果如下：

| 系统 | 本次可读取的数据 | 结果 | 说明 |
|------|------------------|------|------|
| 研究生教务 | 学期列表、周次、课程排课 | 20 个学期、30 周、7 门课程 | 当前学期有数据；三个空数组也按合法空课表处理 |
| 成绩 | 学期成绩容器 | HTTP/解析成功，当前账号课程数为 0 | “0 条”是真实空结果，不代表接口不可用 |
| 空教室 | 楼栋、教室与空闲节次 | 3 栋、158 间 | 只读日期查询 |
| 图书馆座位 | 楼馆列表 | 3 个馆 | 未预约、未取消 |
| 图书馆公开人数 | 校区与阅览室人数 | 2 个校区 | 官网公开页面解析 |
| 校园通知 | 通知标题/日期/链接 | 5 条 | 仅列表读取 |
| SPOC | 当前学期、课程、作业列表 | 13 项作业 | 未读取或提交作业附件 |
| iclass | 当天课程与签到状态 | 查询成功，本次 0 门课 | 未调用签到写接口 |

### 7.4 培养方案执行报告（结构化类别/课组）

2026-10-19 从 `wdpyfazxbg` 微应用静态模块 `wdpyfazxbgBS.js` 定位到：

- POST `/gsapp/sys/wdpyfazxbgappbuaa/zxbg/loadXspyfazxbgInfo.do`，表单 `isShowSszxbg=0`，Referer `.../wdpyfazxbgappbuaa/*default/index.do`。
- 该端点成功码是 **`code == 1`**（页面脚本把 `code === 0` 当作“无数据/错误”），不能套用其他教务接口的 `code == 0`。
- 返回顶层：`fa.ZDXF` 总学分要求、`yhpyfaxf` 已获培养方案要求学分、`yxxf` 已修学分、`dkhxf` 待考核学分、`yhyjxf` 已获研究学分、`scxx` 分阶段学分；`zxbg` 是 **JSON 字符串**。
- `zxbg` 数组元素：`kclbdm/kclbmc` 类别，`yqxf/yhxf/dkhxf` 要求/已获/待考核，`dxzList` 多选课组，`kcList` 直接课程。课组字段 `dxzmc/yqxf/yhxf/dkhxf/kcList`；课程字段 `kcdm/kcmc/xf/sfwc/cjxsz/xnxqmc/kksx`。部分类别用 `kclbhbzyq` 记录“所属合并组：综合实践，最低学分要求：8.0”这类说明，客户端按说明展示，不把 8 分重复加到每个子类别。
- 本项目只读接入；页面按 `zxbg` 的类别/课组要求展示“要求/已获/待考核”，总学分仍以 `fa.ZDXF` 为准；接口失败时回退到方案头部与课程池，不伪造类别要求。

| UC | `userinfo` JSON | HTTP 200、合法 JSON | `userinfo` API 尚未接入产品 UI，不保存响应正文 |
| 希冀 Judge | 课程列表 | 结构无法识别 | 来源继续保持下线，需真实脱敏页面样本重新适配 |

UBAA 源码另提供操场 CGYY、阳光打卡 YGDK、iHome、课程评教、图书馆借阅等本地协议线索，但本次未逐项真实验收，不能因为源码存在就宣称“可读取”。其中评教/签到/预约还包含写路径，后续只能逐端点、只读优先接入，写入必须人工确认并回查。博雅 BYKC、研讨室和研究生教务的详细字段与 API 已另行记录在 [EDUCATION-DATA-MAP.md](EDUCATION-DATA-MAP.md)。

其中博雅课程库、研讨室空档和研究生教务摘要已完成共享客户端与原生 iOS 页面接入，并通过真实账号 live UI 测试；三者均为只读，不发送选课、预约、评教或提交请求。

---


---

## 8. 统一错误处理

```swift
enum APIError: Error {
    // 网络
    case noConnection, timeout, tlsFailure
    // 认证（判定依据见 §1.10，勿只看单一状态码）
    case sessionExpired      // uc/status 复核确认无效
    case invalidCredentials  // 登录页错误特征（§1.6）
    case captchaRequired(CaptchaChallenge)  // §1.3，附图片
    case passwordExpiryPage  // §1.5，可自动跳过一次
    // 业务
    case upstreamError(Int, String?)   // 各系统 code!=成功值
    case graduatePortalUnsupported     // §2.6 研究生访本科考试
    // 解析
    case unexpectedResponse            // 结构与本文档不符 → 触发快照回归排查
}
```

错误处理策略保持旧版框架（sessionExpired → 刷新会话重试一次；captchaRequired → 弹验证码；upstreamError → 展示上游消息），但**会话过期的判定必须走 §1.8 的两步确认**，避免上游 5xx 抖动导致误登出。

## 9. 请求拦截器

旧版的 RetryInterceptor/CookieInterceptor 思路保留，修订两点：

1. **自动重试只对幂等 GET 开启**。POST（尤其预约、选课类写操作）不自动重发——上游切换语义下重发会反向操作（教训见 `BBAA/docs/features/ihome.md` 的写操作约束）。
2. Cookie 注入交给 `HTTPCookieStorage`（或独立 `URLSession` 的默认行为），**不要**手拼 Cookie 头——图书馆 CAS 链依赖 Set-Cookie 的域/path 语义，手拼容易丢 `HttpOnly` 标记的票据。

## 附录 A：已验证 URL 总表

| 系统 | URL | 认证 | 数据格式 |
|------|-----|------|----------|
| SSO | `https://sso.buaa.edu.cn/login`（+`/captcha`、`/logout`） | 表单 CAS | HTML |
| UC | `https://uc.buaa.edu.cn/api/login`、`/api/uc/status` | SSO Cookie | JSON |
| 本科教务 | `https://byxt.buaa.edu.cn/jwapp/sys/homeapp/api/home/...`（`currentUser.do`、`student/schoolCalendars.do`、`getTermWeeks.do`、`student/getMyScheduleDetail.do`、`teachingSchedule/detail.do`、`student/exams.do`） | SSO Cookie | JSON |
| 研究生教务 | `https://gsmis.buaa.edu.cn/gsapp/sys/wdkbapp/...`（`*default/index.do`、`modules/xskcb/kfdxnxqcx.do`、`bykb/loadXskbData.do`） | SSO Cookie | JSON |
| 成绩 | `https://app.buaa.edu.cn/buaascore/wap/default/index`（GET+POST 同址） | SSO Cookie | JSON |
| SPOC | `https://spoc.buaa.edu.cn/spocnew/`、`/spocnewht/cas`、`/sys/casLogin`、`/inco/ht/*`、`/jxkj/queryKclb` | CAS→Inco token+RoleCode | JSON |
| 希冀 Judge | `https://judge.buaa.edu.cn/courselist.jsp`、课程页、`assignment/index.jsp` | CAS Cookie | HTML（当前解析待适配） |
| 空教室 | `https://app.buaa.edu.cn/buaafreeclass/wap/default/search1` | SSO Cookie | JSON |
| 教学楼研讨室（CGYY） | `https://cgyy.buaa.edu.cn/venue-zhjs-server/`（`sso/manageLogin`、`/api/*`） | CAS Cookie → `sso_buaa_zhjs_token` → access_token + MD5 签名 | JSON |
| 图书馆座位 | `https://booking.lib.buaa.edu.cn/v4/...`（`login/cas`、`login/user`、`space/*`、`index/subscribe`、`member/seat`、`seminar/*`） | CAS→token | JSON |
| 图书馆公开人数 | `https://lib.buaa.edu.cn/engine2/buaa/...` | 公开页面 | HTML/嵌入数据 |
| 校园通知 | 新闻网、教务部、研究生院、学生中心、体育部，见「校园通知公开列表」 | 匿名读取首页列表 | HTML |
| iclass | `https://iclass.buaa.edu.cn:8346/`、`:8347/app/*` | CAS→loginName→sessionId | JSON |
| UC userinfo | `https://uc.buaa.edu.cn/api/uc/userinfo` | SSO Cookie | JSON |
| 图书目录／本人借阅（部分验证） | `https://space.lib.buaa.edu.cn/meta-local/opac/*`（§6） | 公开目录匿名成功；本人loans登录页成功空，认证完整链待验 | JSON；holdings内嵌JSON字符串 |
| 智慧校车（脚本＋页面） | `https://zhihuixiaoche.buaa.edu.cn/wechat/indexPage`（§6C） | 本人已登录页面观察，资格／匿名待验 | 查询事务形状待补 |
| 阳光打卡（统计只读） | `https://ygdk.buaa.edu.cn`（§6D） | 账号会话与校园应用激活，macOS 本人只读已测 | GET、表单 POST 与 JSON |
| 财务收入查询（工作树只读） | `https://icw.buaa.edu.cn/jump.aspx?sysid=wscx`、`https://chaxun.icw.buaa.edu.cn/api-zhcx/*`（§6H） | SSO Cookie → Cypt 票据 → Bearer JWT | JSON（双分页兼容） |
| 门户指标与网费流量（工作树只读） | `https://it.buaa.edu.cn/personal/frontend/data/*`、`https://zfw.buaa.edu.cn/home`（§6I） | SSO Cookie → 门户 / 网费会话 | JSON / HTML 表格 |
| 课程评教状态（工作树只读） | `https://spoc.buaa.edu.cn/pjxt/*`（§6J） | SSO Cookie → pjxt CAS | JSON |
| 图书馆云打印（工作树读写） | `https://print.lib.buaa.edu.cn/api/client/*`（§6K） | 隔离 `SESSIONID`/`OSESSIONID`（CAS 换票） | JSON / Multipart / PNG |
| 北航云盘（工作树一期实网读写，待真机验收） | `https://bhpan.buaa.edu.cn/api/{eacp,efast,ecosearch,shared-link,doc-share}/v1/*`（§6L） | 隔离直连 CAS 2.0 → Bearer token；匿名收件分享 `link_token` | JSON / 裸对象存储 POST & GET |

## 附录 B：Cookie / Token 清单

| 名称 | 归属 | 说明 |
|------|------|------|
| `CASTGC` | sso.buaa.edu.cn | CAS TGT，HttpOnly，登录态根凭据 |
| `JSESSIONID` | byxt / gsmis / app | 各业务系统会话，CAS 首跳自动建立 |
| （图书馆）member token | booking.lib | §5.1 换取，使用方式 `Authorization: bearer<token>`（无空格） |

## 附录 C：各系统成功码速查（勿统一抽象）

| 系统 | 成功判定 | 类型 |
|------|----------|------|
| UC | `code == 0` | Int |
| BYXT | `code == "0"` | String |
| GSMIS 学期 | `code == "0"` | String |
| GSMIS 课表 | `code == "1"` | String |
| buaascore | `e == 0` | Int |
| 图书馆座位（booking.lib，§5） | `code ∈ {0, 1}` | Int；不得套用于OPAC |
| 图书OPAC（space.lib，§6） | `code === 0` | 数值；部分读取已实测 |
| 智慧校车（§6C） | `success`＋list按业务判断 | 静态消费；本轮列表UI非完整事务样本 |
| 阳光打卡（§6D） | `code == 1`解包，提交后record_id／周期／计数各分支 | 统计读取已测，手动提交仍仅有静态证据，未验证写入或考勤有效性 |
| SPOC | `code == 200`，`content` 非空 | Int |
| 财务查询 `chaxun.icw`（§6H） | `code == 200`，`data` 对象 | Int |
| 统一门户 `it.buaa`（§6I） | `e == 0`（`10013` 为未登录） | Int |
| SPOC 评教 `pjxt`（§6J） | `code == "200"`（兼容数值 `200`） | String / Int |

### 镜像实现记录（2026-10-20，§7.1）

✅ 协议依据保持为 §7.1 的 2026-10-18 WebVPN 实测和 `SpocHomeworkClient.swift`：镜像按相同 SPA→CAS→role→term→courses→page/detail 顺序接通真实只读。新增合成详情契约不构成新的上游实测证据；本轮镜像真实账号读取仍 ⚠️ 待本机登录验收。无新增写端点。


### Android 镜像更新源（2026-10-20）

`GET https://api.github.com/repos/JUANWANG-BUAA/ginkgo/releases?per_page=100`，Accept `application/vnd.github+json`，User-Agent `Ginkgo-Android-Update`。沿用 Apple UpdateChecker 的公开仓库来源；版本线为项目新增的 `android-v<semver>`，不是学校接口。草稿忽略，正式安装包排除预发布；`*-android-arm64.apk` 非零资产作为可用标志，发布页/资产必须是本项目 HTTPS GitHub URL。新建独立直接 Session，不带学校 Cookie，不使用学校 WebVPN。直连遇到传输层失败时按序回退 `https://gh-proxy.com/` 镜像，403/429 与其他 HTTP/解析失败仍直接返回且不冒充“已是最新版”；APK 下载与 `update-gate.json` 同样保留包名/签名/SHA-256 强校验。最多最近100条发布；尚未覆盖GitHub完整分页。字段依据官方 [Releases REST API](https://docs.github.com/en/rest/releases/releases#list-releases) 与现有 Swift 实现。

2026-12-28 更新客户端扩展到 `desktop-v<semver>`。复用上述匿名列表，不新增学校请求。按当前分发类型精确选择 `Ginkgo-<version>-` 后接 `macos-universal.dmg`、`windows-x64-setup.exe`、`windows-x64.zip` 或 Android 原有 `android-arm64.apk`。GitHub 返回的附件大小、SHA-256、资产编号和官方 URL 必须完整。发布说明按附件提供签名，见[签名格式和验证顺序](UPDATES.md)。无签名旧包不能通过新客户端的应用内安装校验。

### 2026-10-21 镜像补充：研究生分区与数值进度

无上游端点变化。依GraduateAcademicClient/GraduateProgress及既有§7.4，将学籍/报告独立调用和缓存；progress来自fa.ZDXF/yhpyfaxf/dkhxf、类别/课组yqxf/yhxf/dkhxf，完成来自sfwc。缺失与非有限/负数指标不产生进度；不将待考核计入已获。

### 2026-10-21 镜像真实只读复验

Android 上经用户授权，通过实际登录表单及 Rust 会话读取今天、课表与另一周、成绩学期/成绩、三个校区空教室、当天/前一天签到、SPOC 列表/首条详情、博雅目录/已选/统计、研究生学籍/执行报告、图书馆场馆/预约/历史/区域/时段/座位、通知和 CGYY 场馆/当日/订单。均未返回失败码；空结果不构成非空路径验收，未执行任何上游写操作。详细设备、耗时与视觉边界见 [验收记录](archive/mirror/MIRROR-ACCEPTANCE-2026-10-21.md)。

SPOC 抽样详情的发布时间、截止时间和分值有值，正文与提交时间为空，与 §7.1 的可空字段边界一致，不推广为所有作业均无正文。对 `zynr` 的对象/数组类型漂移现返回结构错误，防止以假空结果覆盖已有完整详情；没有新增端点或修改请求参数。
