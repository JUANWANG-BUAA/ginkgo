import 'package:ginkgo_mirror/widgets/maintenance_scaffold.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/features/settings/accent_theme_preview.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_mark.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/platform/system_settings_service.dart';
import 'package:ginkgo_mirror/shared/reminders.dart';

class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});
  @override
  Widget build(BuildContext context) {
    final preferences = AppPreferencesScope.of(context);
    return MaintenanceScaffold(
      title: '显示与阅读',
      section: '设置',
      subtitle: '外观、强调色与文字大小',
      icon: CupertinoIcons.paintbrush,
      children: [
        AppleSection(
          header: const Text('外观'),
          children: [
            for (final item in AppAppearance.values)
              AppleListTile(
                key: ValueKey('appearance-${item.name}'),
                leading: Icon(switch (item) {
                  AppAppearance.system => CupertinoIcons.circle_lefthalf_fill,
                  AppAppearance.light => CupertinoIcons.sun_max,
                  AppAppearance.dark => CupertinoIcons.moon,
                }),
                title: Text(item.label),
                trailing: preferences.appearance == item
                    ? Icon(
                        CupertinoIcons.check_mark,
                        color: CupertinoTheme.of(context).primaryColor,
                      )
                    : null,
                onTap: () => preferences.update(appearance: item),
              ),
          ],
        ),
        const AppleSection(
          header: Text('强调色'),
          children: [AccentThemePicker()],
        ),
        AppleSection(
          header: const Text('阅读与动效'),
          children: [
            ApplePickerTile<double>(
              title: '文字大小',
              value: preferences.textSize,
              values: const [1, 1.15, 1.3],
              label: (value) => switch (value) {
                1 => '跟随系统',
                1.15 => '较大（系统字号 × 1.15）',
                _ => '更大（系统字号 × 1.3）',
              },
              onSelected: (item) => preferences.update(textSize: item),
            ),
            AppleListTile(
              title: const Text('紧凑列表'),
              subtitle: const Text('减少列表行间距，保留完整文字和点按区域'),
              trailing: CupertinoSwitch(
                value: preferences.compactLists,
                onChanged: (value) => preferences.update(compactLists: value),
              ),
            ),
            AppleListTile(
              title: const Text('减少动态效果'),
              subtitle: const Text('系统已开启时始终生效'),
              trailing: CupertinoSwitch(
                value: preferences.reduceMotion,
                onChanged: (value) => preferences.update(reduceMotion: value),
              ),
            ),
          ],
        ),
        if (preferences.saveError != null)
          AppleSection(
            children: [
              AppleListTile(title: Text(preferences.saveError!)),
              AppleListTile(
                title: const Text('重试保存'),
                onTap: preferences.retrySave,
              ),
            ],
          ),
      ],
    );
  }
}

class SystemPreferencesPage extends StatefulWidget {
  const SystemPreferencesPage({
    super.key,
    this.service = const NativeSystemSettingsService(),
  });
  final SystemSettingsService service;
  @override
  State<SystemPreferencesPage> createState() => _SystemPreferencesPageState();
}

class _SystemPreferencesPageState extends State<SystemPreferencesPage>
    with WidgetsBindingObserver {
  String permission = 'loading';
  BackgroundReminderStatus? background;
  String? notice;
  bool busy = false;
  int permissionRevision = 0;
  int serviceGeneration = 0;

  bool currentService(int generation) =>
      mounted && generation == serviceGeneration;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refresh();
  }

  @override
  void didUpdateWidget(SystemPreferencesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service == widget.service) return;
    serviceGeneration++;
    permission = 'loading';
    background = null;
    notice = null;
    busy = false;
    refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  Future<void> refresh() async {
    // A resume event can arrive before the permission dialog returns. Its
    // read must not publish an older state over the user's request result.
    if (busy) return;
    final revision = ++permissionRevision;
    try {
      final value = await widget.service.notificationPermission();
      if (mounted && revision == permissionRevision) {
        setState(() => permission = value);
      }
    } catch (_) {
      if (mounted && revision == permissionRevision) {
        setState(() => permission = 'unknown');
      }
    }
    final service = widget.service;
    if (service is BackgroundReminderStatusService) {
      try {
        final value = await (service as BackgroundReminderStatusService)
            .backgroundReminderStatus();
        if (mounted && revision == permissionRevision) {
          setState(() => background = value);
        }
      } catch (_) {
        if (mounted && revision == permissionRevision) {
          setState(() => background = null);
        }
      }
    }
  }

  Future<void> request() async {
    if (busy) return;
    final generation = serviceGeneration;
    final service = widget.service;
    final reminders = ReminderScope.read(context);
    permissionRevision++;
    setState(() => busy = true);
    try {
      final value = await service.requestNotifications();
      if (currentService(generation)) {
        setState(() => permission = value);
        await reminders?.reschedule();
      }
    } catch (_) {
      if (currentService(generation)) {
        setState(() => notice = '未能请求通知权限，请到系统设置查看');
      }
    } finally {
      if (currentService(generation)) setState(() => busy = false);
    }
  }

  Future<void> open(Future<bool> Function() action) async {
    final generation = serviceGeneration;
    try {
      if (await action()) return;
    } catch (_) {
      // Present a fixed message, never a platform exception or device data.
    }
    if (currentService(generation)) {
      setState(() => notice = '未能打开系统设置，请从系统的应用信息页进入');
    }
  }

  @override
  Widget build(BuildContext context) => MaintenanceScaffold(
    title: '通知与后台',
    section: '设置',
    subtitle: widget.service.isAndroid ? '通知权限、系统启动与电池管理' : '通知偏好与系统设置',
    icon: CupertinoIcons.bell,
    children: [
      AppleSection(
        header: const Text('通知'),
        footer: const Text(
          '签到每节课提醒一次；未完成作业在截止前 48 小时和 24 小时提醒。Android 使用非精确定时，后台刷新周期不少于 15 分钟，省电和休眠可能继续延迟，短时签到可能漏检；已有计划在重启后自动重排。其他平台暂仅提供应用内提示。',
        ),
        children: [
          AppleListTile(
            title: const Text('系统通知权限'),
            subtitle: Text(switch (permission) {
              'loading' => '读取中…',
              'granted' => '已允许',
              'channelBlocked' => '校园事项提醒类别已关闭，请到系统设置开启',
              'notRequested' => '尚未请求',
              'denied' => '未允许，请到系统设置开启',
              'unsupported' => '请在系统通知设置中查看',
              _ => '暂时无法读取',
            }),
          ),
          if (widget.service.isAndroid && permission == 'notRequested')
            AppleListTile(
              title: const Text('请求通知权限'),
              onTap: busy ? null : request,
              trailing: busy
                  ? const GinkgoActivity(size: 16)
                  : const CupertinoListTileChevron(),
            ),
          AppleListTile(
            title: const Text('打开系统通知设置'),
            trailing: const CupertinoListTileChevron(),
            onTap: () => open(widget.service.openNotifications),
          ),
          if (widget.service.isAndroid)
            AppleListTile(
              title: const Text('后台刷新'),
              subtitle: Text(switch (background) {
                null => '暂时无法读取',
                BackgroundReminderStatus(enabled: false) => '未启用校园提醒后台刷新',
                BackgroundReminderStatus(scheduled: false) => '后台任务未排程，请重新开启提醒',
                BackgroundReminderStatus(status: 'sessionRequired') =>
                  '需要打开应用恢复登录；已有提醒仍保留',
                BackgroundReminderStatus(status: 'storageUnavailable') =>
                  '会话保险库暂不可用，稍后自动重试',
                BackgroundReminderStatus(status: 'localSettings') =>
                  '本机设置未能确认，已暂停本轮刷新',
                BackgroundReminderStatus(status: 'retryLater') =>
                  '上次未完成，已保留提醒并等待下次调度',
                BackgroundReminderStatus(status: 'updated') =>
                  '最近一轮已更新，等待系统再次调度',
                _ => '已排程，等待系统调度',
              }),
            ),
        ],
      ),
      if (ReminderScope.of(context) case final ReminderController reminders)
        AppleSection(
          header: const Text('提醒规则'),
          footer: Text(
            reminders.hint ??
                '基于最近成功读取的数据，前台每两分钟刷新；不会自动签到或提交作业。本地计划 ${reminders.scheduled} 条，不代表系统实际投递数量。',
          ),
          children: [
            if (reminders.canRetryRestore)
              AppleListTile(
                title: const Text('重新读取提醒偏好'),
                trailing: const CupertinoListTileChevron(),
                onTap: () async {
                  await reminders.restore();
                  if (reminders.settingsReady) await reminders.refresh();
                },
              ),
            AppleListTile(
              title: const Text('课前签到提醒'),
              subtitle: const Text('课前 10 分钟 · 每节课一次'),
              trailing: CupertinoSwitch(
                value: reminders.checkinEnabled,
                onChanged: reminders.settingsReady
                    ? (value) => reminders.setEnabled('checkin', value)
                    : null,
              ),
            ),
            AppleListTile(
              title: const Text('作业截止提醒'),
              subtitle: const Text('提前两天和一天 · 仅个人课程未完成作业'),
              trailing: CupertinoSwitch(
                value: reminders.homeworkEnabled,
                onChanged: reminders.settingsReady
                    ? (value) => reminders.setEnabled('homework', value)
                    : null,
              ),
            ),
            AppleListTile(
              title: const Text('课程开始提醒'),
              subtitle: const Text('提前 10 分钟 · 当前周已读取的课程'),
              trailing: CupertinoSwitch(
                value: reminders.courseEnabled,
                onChanged: !reminders.settingsReady
                    ? null
                    : (value) async {
                        await reminders.setEnabled('course', value);
                        await reminders.refresh();
                      },
              ),
            ),
            AppleListTile(
              title: const Text('本机待办提醒'),
              subtitle: const Text('提前一天 · 仅有精确截止时间的未完成待办'),
              trailing: CupertinoSwitch(
                value: reminders.taskEnabled,
                onChanged: !reminders.settingsReady
                    ? null
                    : (value) async {
                        await reminders.setEnabled('task', value);
                        await reminders.refresh();
                      },
              ),
            ),
          ],
        ),
      AppleSection(
        header: const Text('启动与后台运行'),
        footer: Text(
          widget.service.isAndroid
              ? 'Android 的自启动和电池管理因手机品牌而异，请在应用信息中的“电池”或“自启动”查看。Ginkgo 不常驻后台，由系统按周期唤醒；重启后恢复已有提醒计划，不会自动打开界面。'
              : (defaultTargetPlatform == TargetPlatform.macOS
                    ? '可在系统设置中管理登录项与通知。'
                    : 'Windows 登录启动尚未注册。'),
        ),
        children: [
          AppleListTile(
            title: Text(widget.service.isAndroid ? '打开应用系统设置' : '打开系统启动设置'),
            subtitle: const Text('查看此设备可用的系统选项'),
            trailing: const CupertinoListTileChevron(),
            onTap: () => open(widget.service.openAppSettings),
          ),
        ],
      ),
      if (notice != null)
        AppleSection(children: [AppleListTile(title: Text(notice!))]),
    ],
  );
}

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});
  @override
  Widget build(BuildContext context) => const MaintenanceScaffold(
    title: '账号与隐私',
    section: '设置',
    subtitle: '自动登录、本机数据与请求去向',
    icon: CupertinoIcons.lock_shield,
    children: [
      AppleSection(
        header: Text('账号与自动登录'),
        children: [
          AppleListTile(
            title: Text('记住密码'),
            subtitle: Text('由登录页的“记住密码”选项控制。凭据保存在系统安全存储中，退出登录会删除。'),
          ),
          AppleListTile(
            title: Text('学校会话'),
            subtitle: Text(
              'Android 会在本机加密保存短期学校会话，恢复前重新验证。业务令牌仅在内存；退出登录会清除会话。会话失效时可能需要重新登录或验证码。',
            ),
          ),
        ],
      ),
      AppleSection(
        header: Text('数据去向'),
        children: [
          AppleListTile(
            title: Text('校园服务直连'),
            subtitle: Text('请求直接发往北航系统，或通过学校官方 WebVPN 网关；学校账号与密码不发送给项目作者。'),
          ),
          AppleListTile(
            title: Text('本机数据'),
            subtitle: Text('查询快照按账号隔离，个人待办保存在本机。可在设置中清除查询快照，个人待办会保留。'),
          ),
          AppleListTile(
            title: Text('软件更新'),
            subtitle: Text('检查和下载安装包会连接 GitHub。更新请求与学校会话隔离，不携带学校 Cookie 或密码。'),
          ),
          AppleListTile(
            title: Text('诊断与反馈'),
            subtitle: Text('自检结果在本机显示。反馈前请遮盖姓名、学号、课表和票据，不要发送密码或原始网络记录。'),
          ),
        ],
      ),
    ],
  );
}

class AboutPage extends StatefulWidget {
  const AboutPage({
    super.key,
    this.system = const NativeSystemSettingsService(),
  });
  final SystemSettingsService system;
  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  String? notice;
  Future<void> link(String url) async {
    try {
      if (await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => notice = '无法打开链接，请稍后重试');
  }

  Future<void> share() async {
    try {
      final shared = await widget.system.shareProject();
      if (mounted) {
        setState(
          () => notice = shared
              ? widget.system.isAndroid
                    ? '已打开系统分享'
                    : '项目主页已复制'
              : '未能打开分享，请稍后重试',
        );
      }
    } catch (_) {
      if (mounted) setState(() => notice = '未能打开分享，请稍后重试');
    }
  }

  @override
  Widget build(BuildContext context) => MaintenanceScaffold(
    title: '关于与致谢',
    section: 'Ginkgo',
    subtitle: '开源许可、项目主页与致谢',
    icon: CupertinoIcons.info_circle,
    children: [
      const AppleSection(
        children: [
          AppleListTile(
            leading: GinkgoBrandBadge(size: GinkgoLayout.desktopAboutBadgeSize),
            title: Text('Ginkgo · 北航校园工作台'),
            subtitle: Text('校园日常，从容有序。\n以 MIT License 开源。'),
          ),
        ],
      ),
      AppleSection(
        header: const Text('项目与分享'),
        footer: const Text('如果 Ginkgo 帮到了你，欢迎分享项目主页，或在 GitHub 点一个 Star。'),
        children: [
          AppleListTile(
            title: const Text('项目主页'),
            trailing: const CupertinoListTileChevron(),
            onTap: () => link('https://juanwang-buaa.github.io/ginkgo/'),
          ),
          AppleListTile(
            title: const Text('GitHub 仓库与反馈'),
            trailing: const CupertinoListTileChevron(),
            onTap: () => link('https://github.com/JUANWANG-BUAA/ginkgo'),
          ),
          AppleListTile(
            title: const Text('分享 Ginkgo'),
            leading: const Icon(CupertinoIcons.share),
            onTap: share,
          ),
        ],
      ),
      AppleSection(
        header: const Text('致谢 UBAA'),
        footer: const Text(
          '课表、成绩与校园服务的协议研究和实现参考了同以 MIT 许可发布的 UBAA（BUAASubnet/UBAA），谨致谢意。Ginkgo 是独立的第三方校园客户端。',
        ),
        children: [
          AppleListTile(
            title: const Text('访问 UBAA 开源项目'),
            subtitle: const Text('BUAASubnet / UBAA'),
            trailing: const CupertinoListTileChevron(),
            onTap: () => link('https://github.com/BUAASubnet/UBAA'),
          ),
        ],
      ),
      if (notice != null)
        AppleSection(children: [AppleListTile(title: Text(notice!))]),
    ],
  );
}
