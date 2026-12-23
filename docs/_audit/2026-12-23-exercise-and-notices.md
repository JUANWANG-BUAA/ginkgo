# 2026-12-23 阳光打卡、TD 与官网通知

## 阳光统计 · 匿名取证阶段

匿名读取[阳光打卡首页](https://ygdk.buaa.edu.cn/)及公开脚本，未使用账号、Cookie 或登录授权码。匿名 OAuth 入口返回 302 转向校园应用登录页。未读取个人数据，未上传照片，未发起实际打卡。

- [主脚本](https://ygdk.buaa.edu.cn/js/index.5e2fec5a.js) 的 SHA-256 为 `5c94b7a126aecb14cfcb186fef0e4c1543c5d698c9c55cf998649ed86cd4984f`。复核路由、接口映射、OAuth 地址、请求包装和响应解包。
- [我的页面](https://ygdk.buaa.edu.cn/js/chunk-9d82e6e6.c2f74017.js) 的 SHA-256 为 `20846f08299c8ec6bfb6ae50109b20fedec3185daee0a6f824b6e0e892faa087`。UTF-16 偏移约 2850–3390 为分类、统计及合计逻辑，约 6100–7420 为认定次数和奖励展示。官网合计使用 `td_count`，没有在此处展示逐次 TD 明细。
- 对照 UBAA `e8a397f` 的 `LocalYgdkApi.kt`。其统计请求另带 `user_id`，且认定次数缺失时会回退。工作树采用官网该页的参数和认定展示字段，保留未知值。用合成响应验证跳转边界、账号变化、字段编码、零值和缺项。后续本人只读结果见下文。
- [体育部往期说明](https://tyb.buaa.edu.cn/info/1035/4279.htm) 提示 TD 数据可能延后同步。未照搬往期学期要求、周次、开放时间或截止日。未访问健康云内网地址。

## 五个公开来源

宿主机通过应用现有匿名会话读取各来源第一页。可用 `GINKGO_MANUAL_LIVE_NETWORK=1 cargo run --manifest-path rust/Cargo.toml --locked -p ginkgo_upstream --features network --example public_protocol_probe -- --notices-only` 复核。脚本只输出数量与状态。

| 官方来源 | 当次解析数 | 页面特征 |
| --- | ---: | --- |
| [新闻网](https://news.buaa.edu.cn/tzgg.htm) | 5 | 标题及分开的年月、日期 |
| [教务部学生专区](https://jiaowu.buaa.edu.cn/tzgg/xszq.htm) | 10 | 竞赛报名、期末考试安排 |
| [研究生院](https://graduate.buaa.edu.cn/syxw/tzgg.htm) | 12 | 同时使用静态文章和带参数的详情链接 |
| [学生中心](https://xszx.buaa.edu.cn/xwgg/tzgg.htm) | 10 | 较早公告可能置顶 |
| [体育部](https://tyb.buaa.edu.cn/xwdt/gggs/tzgg.htm) | 6 | 体育课、康复申请及奖学金 |

没有读取详情附件或抓取历史页。标题关键词仅用于辅助筛选，无法覆盖所有重要事项。各部门最新发布日不同，不能据此推断公告仍可办理。

## Android 模拟器

在隔离的 ARM64 API 37 模拟器、无登录账号下，从 `flutter/` 执行：

```sh
flutter test --no-pub -r expanded integration_test/campus_updates_test.dart --dart-define=GINKGO_MANUAL_LIVE_NETWORK=true -d emulator-5580
```

- 首轮新闻网不可达，模拟器与宿主机对该域名的解析结果不同。仅给临时模拟器指定宿主机使用的北航 DNS 后复跑，两项测试通过。五个公开栏目经原生桥接均返回带 HTTPS 链接的非空列表，页面能切到教务部。额外截图预检仍遇一次新闻网超时，随后实际列表显示 43 条，重点筛选显示 17 条。该次成功无法证明校外网络可达性或长期可用性。应用未改 DNS 或网络策略。
- 浅色和深色体育页使用演示数据，真实桥接验证未绑定账号时拒绝查询。工作台截图为独立的通知区块。成功后单源失败、保留旧数据与局部重试由合成 widget 测试覆盖。
- 未做真机、真实账号、个人统计核对或任何学校写入。模拟器结果不覆盖 Windows 或正式发布。

## 回归与构建

- 首轮回归复现了三处问题。合并列表排序影响单来源桌面详情顺序，重点筛选的文字区域无法点击，锻炼查询超时后迟到的失效结果可以清掉重试成功的数据。修正后定向测试及 `bash scripts/check-mirror.sh` 通过，包含桥接重生成比对。工作台另覆盖未来日期和近 30 天边界。
- 最后一轮模拟器截图通过点击筛选文字切换开关。测试结束后以 `flutter build apk --debug --target-platform android-arm64 --target lib/main.dart --no-pub` 重建正常入口，APK 完整性检查通过，包含 ARM64 Rust 动态库。

## macOS 本人只读验证与首次查询修复

用户授权在本机以现有账号测试。使用工作树构建的 Flutter + Rust macOS ARM64 版本，本地签名与安装版一致，未覆盖安装版。系统窗口捕捉失败，采用临时集成入口调用应用的显示偏好读取、原有路线选择、`restoreSession` 与绑定账号的 `NativeMirrorService`。仅检查状态、字段是否存在及计算关系，不记录个人统计、账号、票据或原始响应。

1. 修复前，全新进程按原设置恢复至 `signedIn`。直接查询锻炼返回 `moduleAuthRequired`。同一会话执行一次已有空教室只读查询成功且未命中缓存，随后阳光查询成功。五个公开通知源也均有结果，仍走匿名读取。
2. 用户明确授权仅修复阳光查询并复测。提取 §6A 已有的校园应用激活步骤，在阳光 OAuth 前调用一次。保留原请求头、跳转和错误校验，不调用教室搜索。未修改共享网络、CAS 实现、Cookie、路线、重试或冻结清单。
3. 新回归在旧实现上有三项失败。用合成跨域跳转检查激活顺序、请求方法及次数、Cookie 作用域、账号变化和登录页停止条件。阳光及空教室适配器定向测试通过。
4. 修复后，核对临时集成入口与正常入口的 ARM64 Rust 库代码签名哈希及构建 UUID 一致，均区别于修复前的库。移除测试入口的教室和通知调用，另起进程按原有自动路线恢复真实账号，第一项业务请求直接执行一次 `exerciseCounts()`。统计返回成功，认定、TD、赛事奖励、提交、周次数、周上限与学期目标均存在。验证合计等于三项之和，周展示不超过周上限。

本次验证覆盖 macOS 的 Flutter gateway、FRB 和 Rust 实网读取。没有对照官方网页逐项数值，没有验证 Android 真实账号或 WebVPN，未执行上传、打卡、退出登录等操作。正常入口构建与临时集成入口分开，未把真实账号测试写入生产启动流程。

修复后重新运行 `bash scripts/check-mirror.sh` 通过，34 项会话故障变体均被检出。正常入口的 macOS 本地签名应用通过严格签名验证，Android ARM64 Debug APK 通过完整性及调试签名检查。未覆盖系统安装版，未发布。

## 界面与导航复查

- Flutter 合成测试覆盖分类切换、常用服务草稿、Android 返回后保留通知来源、单来源刷新和清除筛选。320dp 宽、3.2 倍字号下检查完整标题、来源按钮与次数说明。静态分析通过，全量 Flutter 测试以低优先级单路跑完。
- Android 隔离模拟器检查浅色、深色与窄屏合成数据。首轮截图发现大字号锻炼标题末尾被截断，修正后通过组件测试。为降低本机负载中止后续截图，未复拍最终标题，也未覆盖 Android 真实账号。已重新生成正常入口 ARM64 Debug 包并校验压缩包和签名。
