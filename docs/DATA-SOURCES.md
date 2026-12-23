# 可拓展数据源与只读信息清单

> 目的：记录 2026-10-21 对北航公开站点与 CAS 登录态只读信息的调研结论，作为 `docs/BACKLOG.md` 的实施依据。
> 边界：公开部分为匿名只读请求实测（检索含 POST，但语义只读）；登录态部分由维护者本人按 [COLLABORATION.md](COLLABORATION.md) §2.2 取证后再补 `API.md`。
> 分级沿用 [API.md](API.md) §0.1：**✅ 直接观察/已验证**；**⚠️ 仅入口或需登录后 HAR 验证**；**❌ 不可用/不做**。
> 隐私：本文件只含公开来源与合成示例，不含学号、姓名、Cookie、票据或原始 HAR。
>
> **2026-12-23 工作树** 已接入新闻网、教务部、研究生院、学生中心、体育部公开列表。阳光打卡与 TD 统计为只读，已在 macOS 以本人账号读取。下表优先级为调研时记录。见[验证范围](_audit/2026-12-23-exercise-and-notices.md)。
>
> **2026-10-23 复核**：图书公开目录／馆藏已按 [API §6](API.md#6-图书目录馆藏与本人借阅2026-10-23-部分只读验证) 更新为部分只读实测；本人 `loans` 仅有成功空态，非空字段与续借资格仍待验。校车与阳光打卡的新证据及写门禁见 [下一阶段方案](NEXT-STAGE-PLAN-2026-10-23.md) 与 [协议审计](_audit/2026-10-23-ibuaa-protocol-research.md)。

---

## 0. 决策记录（2026-10-21）

| 决策 | 内容 |
|---|---|
| ✅ 允许 | **余额查询（只读）**：校园卡余额、网费余额。不改变上游状态、不涉及资金变动；必须由用户主动触发、仅内存展示、不落盘、不写日志、金额默认遮挡 |
| ❌ 禁止 | **缴费/充值/挂失/转账等资金写操作**；预约、签到、续借提交、评教提交、请假/审批提交等写操作仍按 COLLABORATION §3.5 人工确认、不自动重试 |
| ❌ 默认不做 | 他人名单/公示正文、通讯录、成绩单/在读证明下载（含完整个人信息）、后台批量抓取、验证码绕过 |
| ⚠️ 部分已取证 | 校园卡使用航财通 `pass.cc-pay.cn`：`channel=BUAASSO` 跳北航统一认证，`GET /api/campus_cards` 与 `GET /api/campus_card/balance` 只读；详见 [API](API.md#6e-校园卡余额官方前端与脱敏结构真实-app-验收中) §6E。财务收入（`icw.buaa.edu.cn` → `chaxun.icw.buaa.edu.cn`，[API](API.md#6h-财务收入查询网上财务综合信息系统工作树只读待真机验收) §6H）与门户指标 / 网费流量（`it.buaa.edu.cn` + `zfw.buaa.edu.cn`，[API](API.md#6i-门户个人指标与网费流量统一门户与网络自助工作树只读待真机验收) §6I）已在工作树按独立窄接口只读接入，待真机实网验收；均不接入任何资金写操作 |

---

## 1. 公开匿名源（无需登录，可直接只读接入）

| 信息项 | 来源 | 关键端点/字段 | 频率 | 优先级 | 证据 |
|---|---|---|---|---|---|
| 就业宣讲会/双选会日历 | `career.buaa.edu.cn/f/recruitmentFair/ajax_calendar_list?time=YYYY-MM` | 公开 JSON：campus/typeName/fairTypeName/title/startTime/endTime/field(教室)/url/status | 日更 | **P0** | ✅ |
| 讲座/演出 | `www.buaa.edu.cn/index/xswh1.htm` + `info/1076/<id>.htm` | 类型/标题/活动日期/地点；详情含报告人/摘要 | 周更 | **P0** | ✅ |
| 图书馆新书 | `space.lib.buaa.edu.cn/meta-local/opac/new/books` | title/isbn/classno/onSelfDate/holdings | 上架即更 | **P0** | ✅ |
| 图书馆书目检索 + 馆藏状态 | `POST /meta-local/opac/search`（只读）+ `/opac/bibs/{bibId}/holdings` | queryFieldList（logic 0=AND；field=titles/authors/isbns…）；holdings 每册 status（可借/借出/非可借/已还上架中）、locationName、callNo、dueDate | 实时 | **P0** | ✅（2026-10-21 实测） |
| 图书馆在馆人数/空间余量 | `lib.buaa.edu.cn/engine2/buaa/more/1082575?...` | 学院路/沙河人数、座位/研讨间/寄存柜、B1/B2/科研楼 | 实时 | 已接入，补字段 | ✅ |
| 预约规则/公告 | `booking.lib.buaa.edu.cn/v4/index/{bookingRules,notice}` | 开放时段/签到规则 | 低频 | P2 | ✅ |
| 教务部学生专区通知 | `jiaowu.buaa.edu.cn/tzgg/xszq.htm` | VSB 列表：标题+日期+详情 | 周更 | **P1** | ✅ |
| 教务部办事指南/学籍制度 | `jiaowu.buaa.edu.cn/fwzx/xssw.htm`、`gzzd1/jwyxjgl.htm` | 在校生/预毕业证明、成绩等级、学籍/辅修/双学位 | 静态/年更 | **P1** | ✅ |
| 研究生院通知 | `graduate.buaa.edu.cn/syxw/tzgg.htm` | 选课/课程评价/英语测试；分页数字递减 | 1–3 条/月 | **P1** | ✅ |
| 研究生学位审核批次 | `graduate.buaa.edu.cn/xwgz/bsxw/tzgg.htm` | PDF：三批次截止日 | 年更 | P2 | ✅ |
| 学生中心通知 | `xszx.buaa.edu.cn/xwgg/tzgg.htm` | 奖助/绿色通道/服务大厅 | 周更 | P2 | ✅ |
| 校医院通知/就诊须知 | `xyy.buaa.edu.cn/tzgg.htm`、`info/1099/4333.htm` | 门诊时间、21:00 放第 8 天号源 | 周—月 | P2 | ✅ |
| 体育部公告 | `tyb.buaa.edu.cn/xwdt/gggs/tzgg.htm` | 体育课表/康复申请 | 学期 | P2 | ✅ |
| 网络中心通知/服务指南 | `nic.buaa.edu.cn/xwtz/tzgg.htm`、`fwzn.htm` | 维护通知、报修/开号流程 | 低频 | P2 | ✅ |
| 校车时刻表 | `www.buaa.edu.cn/info/1065/1762.htm` | 两校区班次/时间/人数 + 沙河摆渡车 + 预约须知 | 学期 | **P1** | ✅ |
| 食堂营业时间 | `www.buaa.edu.cn/info/1065/1757.htm` | 早/中/晚/夜宵 | 学期 | **P1** | ✅ |
| 常用电话 | `www.buaa.edu.cn/cy/syxx/fwxx_cydh_.htm` | 服务大厅/物业/急诊/心理 | 静态 | P1 | ✅ |
| 全校通知流 | news/tzgg + 教务 + 学生中心 + 校医院 + 网络中心 | 统一 VSB 解析，标题+日期+来源+链接 | 30–60 分钟 | **P1** | ✅ |
| 信息公开 | `xxgk.buaa.edu.cn` | 目录/年报/章程 | 年更 | P3 | ✅ |

> 公开页的解析约定、分页方向与限速见 `docs/API.md` 修订流程与 `docs/COLLABORATION.md` §2.2；不要做全站镜像或后台批量检索。

---

## 2. 登录后只读（CAS/读者账号，需逐项取证）

| 信息项 | 端点/入口（待验证） | 读/写 | 风险 | 优先级 |
|---|---|---|---|---|
| 我的借阅列表/到期日/可续借状态 | `space.lib.buaa.edu.cn/space/reader/readerHome`；`GET /meta-local/opac/users/loans`（未登录 401）、`/loan_hists`、`/circrules` | 读 | 中：借阅历史属个人数据 | **P1** |
| 续借 | `POST /opac/users/renew`、`POST /opac/users/batch_renew` | **写** | 高：改上游状态 | 暂不做；如做须人工确认 |
| 座位/研讨室预约记录 | `booking.lib.buaa.edu.cn/v4/index/subscribe`（登录后） | 读 | 中 | 已接入，补展示 |
| 评教状态 | `https://spoc.buaa.edu.cn/pjxt/`（CAS 激活 `/pjxt/cas`，`listObtainPersonnelEvaluationTasks` → `getQuestionnaireListToTask` → `getRequiredReviewsData?wjid=...&xnxq=...`；旧候选 `app.buaa.edu.cn/buaapj` 已过期弃用，见 [API](API.md#6j-课程评教状态查询spoc-评教系统工作树只读不接提交待真机验收) §6J） | 读 | 低：只看本学期未评/已评，不接提交 | **P1（工作树只读，待真机验收）** |
| 离校/请假状态 | `app.buaa.edu.cn/buaaleave/wap/default/index` | 读 | 中 | P2 |
| iHome/一网通办待办与进度 | `n.buaa.edu.cn`（个人事项需 CAS）、`i.buaa.edu.cn`（外网需 WebVPN） | 读 | 中：可能含他人信息 | P2 |
| 阳光打卡 | `ygdk.buaa.edu.cn`（官方静态链已定位，完整最终 URL／线缆未验） | 手动填写后单次提交＋照片上传；仅静态研究 | 高：公开范围、照片与多段业务写 | **P1 写门禁**（用户明确需求；未实现、未真实写） |
| 研究生学籍/培养/学位进度 | `gsmis.buaa.edu.cn`（已接入部分） | 读 | 中 | 已有基础上补字段 |
| 校园卡余额 | `pass.cc-pay.cn`（已接工作树）或 `it.buaa.edu.cn/buaa/frontend/card/balance`（校内门户备选） | 读 | **允许（只读）** | **P1** |
| 财务收入明细（助研/助学/劳务） | `icw.buaa.edu.cn/jump.aspx?sysid=wscx` → `chaxun.icw.buaa.edu.cn/api-zhcx/getStudentSRCX`（见 [API](API.md#6h-财务收入查询网上财务综合信息系统工作树只读待真机验收) §6H） | 读 | **允许（只读，默认遮挡、白名单剔除证件/银行卡）** | **P1（工作树只读，待真机验收）** |
| 网费余额与流量明细 | `it.buaa.edu.cn/personal/frontend/data/{items,detail}`（网费余额/待还书/未读邮件/云盘余量）+ `zfw.buaa.edu.cn/home`（经 `/sso/cas/index` 激活，流量与套餐只读，见 [API](API.md#6i-门户个人指标与网费流量统一门户与网络自助工作树只读待真机验收) §6I） | 读 | **允许（只读）** | **P1（工作树只读，待真机验收）** |
| 校园卡消费明细 | 同上 | 读 | 高：可推断消费行为；默认不展示 | P3 / 默认关闭 |
| 四六级 | `cet-bm.neea.edu.cn` / `cet.neea.edu.cn` | 读 | 低（非校内） | 仅入口提醒 |

> 登录态信息必须在用户主动打开页面时读取；不做启动预取、不做后台轮询、不写查询缓存（余额类尤其如此）。

---

## 3. 余额查询专项（本次维护者决策）

### 3.1 允许范围

- **校园卡余额**、**网费余额**：只读、单次、用户主动触发。
- 展示：金额默认遮挡（如 “¥ ••••”），点击/长按后显示；不显示卡号、姓名、宿舍等附加信息。
- 缓存：进程内存 5 分钟；退出页面/登出/账号切换即清空；不写入查询快照、不写日志、不写 UserDefaults。

### 3.2 禁止范围

- 缴费、充值、挂失、转账、修改支付密码、绑定/解绑银行卡。
- 消费明细默认不展示；如后续要做，需单独评审并默认关闭。
- 不得使用余额接口做轮询或批量查询。

### 3.3 取证前提（当前 ⚠️）

1. 维护者本人登录后，按 COLLABORATION §2.2 导出**脱敏 HAR**，确认：
   - 余额接口的 host、方法（只读 GET 优先）、参数、成功码；
   - 是否依赖 CAS 会话、WebVPN、企业微信 OAuth；
   - 失败/未登录的返回形态（401/302/业务码）。
2. 在 `API.md` 新增 ⚠️ 章节并登记修订表；真实只读验证通过后才改 ✅。
3. 写操作（缴费）**不进入**本项目的接口清单。

### 3.4 验收

- 余额与学校官方页面一致；断网/失败保留上次值并提示“可能过期”；
- 页面不出现任何缴费/充值按钮；
- 日志无金额、卡号、Cookie。

---

## 4. 明确不做

| 项 | 原因 |
|---|---|
| 缴费/充值/挂失/转账 | 资金写操作，安全红线 |
| 续借提交、预约/取消、签到、评教提交、请假/审批提交 | 写操作，改变上游状态，需人工确认且不自动重试 |
| 推免/评优/拟推荐/获奖名单正文 | 含他人姓名/学号，隐私红线 |
| 通讯录、他人课表/成绩 | 他人个人信息 |
| 成绩单/在读证明下载 | 含完整个人信息，且涉及打印/收费流程 |
| 校历 OCR、校园地图 POI | 仅图片，无结构化数据，成本收益不成立 |
| 就业岗位列表/详情 | 仅 POST + token，公开只读不可得 |
| 验证码绕过、后台批量抓取 | 违反项目红线与上游规则 |

---

## 5. 取证与落地流程

1. 公开源：先补 `API.md` ⚠️ 章节（来源、字段、频率、失败形态），实现只读 Service/Parser/ViewModel/View，合成 fixture 测试。
2. 登录源：维护者本人浏览器操作 → 脱敏 HAR → AI 归纳端点/字段 → 维护者抽查关键断言 → `API.md` ⚠️→✅。
3. 余额：按 §3.3；只读验证通过后再实现，且默认遮挡、内存缓存、无日志。
4. 写操作：一律不进自动重试；提交前二次确认、提交后回查、结果不明不重发（COLLABORATION §3.5）。
5. 验收：每项在 `ACCEPTANCE.md` 记录日期、账号类型、脱敏结果；写操作单独列“未验收”。

---

## 6. 优先级

| 优先级 | 内容 |
|---|---|
| **P0** | 就业宣讲会日历；讲座/演出；图书馆新书 + 书目检索/馆藏状态 |
| **P1** | 全校通知流合并；教务部/研究生院通知与办事指南；校车/食堂/电话/门诊静态卡；图书馆借阅（只读）；**校园卡/网费余额（只读）** |
| **P2** | 评教状态、离校/请假状态、iHome/一网通办待办、学位批次倒计时、学生中心/体育部/校医院通知 |
| **P1 写门禁** | 阳光打卡手动提交（用户明确追加；当前仅静态研究，未实现、未真实写） |
| **P3** | 消费明细（默认关闭）、数据库导航、信息公开 |
| **不做** | 见 §4 |

---

## 7. 与现有文档的关系

- [BACKLOG.md](BACKLOG.md)：候选项与状态在本文件落地后同步更新；D 级条目以本文件为准。
- [API.md](API.md)：只写已验证/待验证协议；本文件的公开源在实施时补章节，余额接口在 HAR 前保持 ⚠️。
- [PRIVACY.md](PRIVACY.md)：余额查询的存储/展示/日志约束已登记；缴费类写操作永不接入。
- [ROADMAP.md](ROADMAP.md)：只有 `API.md` 达到 ✅ 的项才进入正式步骤。

---

*本文件不含真实凭据与个人数据；所有端点均为公开观察或待验证入口，不代表已验收。*
