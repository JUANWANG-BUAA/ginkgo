import 'package:ginkgo_mirror/widgets/maintenance_scaffold.dart';
import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/ginkgo_mark.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/release_notes_view.dart';
import 'package:ginkgo_mirror/application/maintenance.dart';
import 'package:ginkgo_mirror/application/library_stats.dart';
import 'package:ginkgo_mirror/platform/update_controller.dart';
import 'package:ginkgo_mirror/platform/update_download_section.dart';

String _time(DateTime date) =>
    '${date.month}月${date.day}日 '
    '${date.hour.toString().padLeft(2, '0')}:'
    '${date.minute.toString().padLeft(2, '0')}（本机时间）';

class SoftwareUpdatePage extends StatefulWidget {
  const SoftwareUpdatePage({
    super.key,
    required this.service,
    this.downloader,
    this.initialVersion,
    this.initialResult,
    this.initialCheckedAt,
  });
  final InstalledVersion? initialVersion;
  final UpdateResult? initialResult;
  final DateTime? initialCheckedAt;
  final MaintenanceService service;
  final UpdateController? downloader;
  @override
  State<SoftwareUpdatePage> createState() => _SoftwareUpdatePageState();
}

class _SoftwareUpdatePageState extends State<SoftwareUpdatePage> {
  InstalledVersion? installed;
  UpdateResult? result;
  DateTime? checkedAt;
  String? error;
  bool busy = false;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    installed = widget.initialVersion;
    result = widget.initialResult;
    checkedAt = result == null
        ? null
        : widget.initialCheckedAt ?? DateTime.now();
    if (installed == null) _version();
  }

  @override
  void didUpdateWidget(covariant SoftwareUpdatePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) {
      _generation++;
      busy = false;
      error = null;
      installed = widget.initialVersion;
      result = widget.initialResult;
      checkedAt = result == null
          ? null
          : widget.initialCheckedAt ?? DateTime.now();
      if (installed == null) _version();
    }
  }

  Future<void> _version() async {
    final epoch = _generation;
    try {
      final value = await widget.service.version();
      if (mounted && epoch == _generation) setState(() => installed = value);
    } catch (_) {
      if (mounted && epoch == _generation) {
        setState(() => error = '无法读取本机版本，请重试');
      }
    }
  }

  Future<void> check() async {
    if (busy || !widget.service.supportsUpdates) return;
    final epoch = _generation;
    final service = widget.service;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final version = installed ?? await service.version();
      if (!mounted || epoch != _generation) return;
      final next = await service.checkUpdate(version.version);
      if (!mounted || epoch != _generation) return;
      setState(() {
        installed = version;
        result = next;
        checkedAt = DateTime.now();
      });
    } catch (_) {
      if (mounted && epoch == _generation) {
        setState(
          () => error =
              '未能完成更新检查。请检查网络，或稍后重试；GitHub 也可能暂时限流。'
              '${result == null ? '' : '下方保留上次检查结果。'}',
        );
      }
    } finally {
      if (mounted && epoch == _generation) setState(() => busy = false);
    }
  }

  Future<void> open() async {
    try {
      if (await widget.service.openReleases(result?.pageUrl)) return;
    } catch (_) {
      /* Explain failure without exposing platform exception. */
    }
    if (mounted) setState(() => error = '无法打开浏览器，请稍后重试');
  }

  @override
  Widget build(BuildContext context) => MaintenanceScaffold(
    title: '软件更新',
    section: 'Ginkgo',
    subtitle: '检查新版本并下载适用于本机的安装包',
    icon: CupertinoIcons.arrow_down_circle,
    busy: busy,
    onRefresh: widget.service.supportsUpdates ? check : null,
    children: [
      AppleSection(
        header: const Text('Ginkgo'),
        footer: const Text('预览版可接收预发布更新，正式版只接收正式发布。'),
        children: [
          AppleListTile(
            leading: const GinkgoBrandBadge(
              size: GinkgoLayout.desktopAboutBadgeSize,
            ),
            title: const Text('当前安装版本'),
            subtitle: Text(installed?.label ?? '读取中…'),
          ),
          if (widget.service.supportsUpdates)
            AppleListTile(
              title: Text(busy ? '正在检查…' : '检查更新'),
              leading: Icon(
                CupertinoIcons.arrow_down_circle,
                color: CupertinoTheme.of(context).primaryColor,
              ),
              trailing: busy
                  ? const GinkgoActivity(size: 16)
                  : const CupertinoListTileChevron(),
              onTap: busy ? null : check,
            )
          else
            const AppleListTile(title: Text('此平台暂未接入更新检查')),
        ],
      ),
      if (error != null)
        AppleSection(
          children: [
            AppleListTile(
              leading: Icon(
                CupertinoIcons.exclamationmark_circle,
                color: AppleDesign.statusPending.resolveFrom(context),
              ),
              title: Text(error!),
            ),
          ],
        ),
      if (result != null)
        AppleSection(
          header: const Text('检查结果'),
          footer: Text('上次成功检查：${_time(checkedAt!)}'),
          children: [
            AppleListTile(
              title: Text(result!.headline),
              subtitle: Text(
                result!.latest == null
                    ? '暂时没有适用于本机的版本。'
                    : '${result!.target.label} ${result!.latest}',
              ),
            ),
            if (result!.signatureRejected)
              const AppleListTile(
                title: Text('无法验证发布签名'),
                subtitle: Text('应用内安装已停用。请核对官方发布信息，勿运行来源不明的安装包。'),
              ),
            if (!result!.signatureRejected &&
                (result!.notes?.trim().isNotEmpty ?? false))
              ReleaseNotesView(source: result!.notes!),
          ],
        ),
      if (result?.available == true && result?.download != null)
        UpdateDownloadSection(
          asset: result!.download!,
          controller: widget.downloader ?? UpdateController.shared,
        ),
      AppleSection(
        header: const Text('发布来源'),
        footer: const Text('安装前会校验发布签名及文件摘要。更新包来自 GitHub Releases。'),
        children: [
          AppleListTile(
            title: const Text('前往 GitHub 发布页'),
            subtitle: const Text('JUANWANG-BUAA / ginkgo'),
            trailing: const Icon(CupertinoIcons.arrow_up_right, size: 18),
            onTap: open,
          ),
        ],
      ),
    ],
  );
}

enum _CheckStatus { waiting, running, passed, failed, skipped }

class DiagnosticsPage extends StatefulWidget {
  const DiagnosticsPage({
    super.key,
    required this.service,
    required this.mirror,
  });
  final MaintenanceService service;
  final LibraryStatsGateway mirror;
  @override
  State<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends State<DiagnosticsPage> {
  static const titles = ['Rust 组件', '本地数据目录', '系统安全存储', '图书馆公开服务'];
  static const details = [
    '通过合成课表验证桥接与解析',
    '临时文件写入、读回并删除',
    '独立合成条目写入、读回并删除，不读取账号密码',
    '强制读取公开统计，缓存结果不算连通成功',
  ];
  final states = List.filled(4, _CheckStatus.waiting);
  bool busy = false;
  DateTime? finishedAt;
  int _generation = 0;

  @override
  void didUpdateWidget(covariant DiagnosticsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service ||
        oldWidget.mirror != widget.mirror) {
      _generation++;
      busy = false;
      finishedAt = null;
      for (var i = 0; i < states.length; i++) {
        states[i] = _CheckStatus.waiting;
      }
    }
  }

  Future<void> run({bool network = false}) async {
    if (busy) return;
    final epoch = ++_generation;
    final service = widget.service;
    final mirror = widget.mirror;
    setState(() {
      busy = true;
      finishedAt = null;
      for (var i = 0; i < states.length; i++) {
        states[i] = _CheckStatus.waiting;
      }
    });
    final checks = [
      service.checkBridge,
      service.checkStorage,
      service.checkVault,
      () => service.checkPublicService(mirror),
    ];
    for (var i = 0; i < checks.length; i++) {
      if (!mounted || epoch != _generation) return;
      if (i == 3 && (!network || mirror.isDemo)) {
        setState(() => states[i] = _CheckStatus.skipped);
        continue;
      }
      setState(() => states[i] = _CheckStatus.running);
      var passed = false;
      try {
        passed = await checks[i]();
      } catch (_) {
        passed = false;
      }
      if (!mounted || epoch != _generation) return;
      setState(
        () => states[i] = passed ? _CheckStatus.passed : _CheckStatus.failed,
      );
    }
    if (mounted && epoch == _generation) {
      setState(() {
        busy = false;
        finishedAt = DateTime.now();
      });
    }
  }

  @override
  Widget build(BuildContext context) => MaintenanceScaffold(
    title: '运行自检',
    section: 'Ginkgo',
    subtitle: '检查组件、存储与公开服务连通性',
    icon: CupertinoIcons.checkmark_shield,
    children: [
      AppleSection(
        header: const Text('检查应用运行环境'),
        children: [
          AppleListTile(
            title: Text(busy ? '正在检查…' : '开始本机自检'),
            subtitle: const Text('检查组件、文件读写和安全存储'),
            leading: Icon(
              CupertinoIcons.checkmark_shield,
              color: CupertinoTheme.of(context).primaryColor,
            ),
            trailing: busy
                ? const GinkgoActivity(size: 16)
                : const CupertinoListTileChevron(),
            onTap: busy ? null : () => run(),
          ),
          AppleListTile(
            title: const Text('包含公开网络检查'),
            subtitle: Text(
              widget.mirror.isDemo ? '离线演示不进行网络检查' : '额外访问图书馆官网，不需要登录',
            ),
            trailing: const CupertinoListTileChevron(),
            onTap: busy || widget.mirror.isDemo
                ? null
                : () => run(network: true),
          ),
        ],
      ),
      AppleSection(
        header: const Text('检查项目'),
        footer: finishedAt == null
            ? null
            : Text('完成于 ${_time(finishedAt!)}。失败项目可重新检查；安全存储失败可能影响记住密码。'),
        children: [
          for (var i = 0; i < states.length; i++)
            AppleListTile(
              title: Text(titles[i]),
              subtitle: Text(
                '${details[i]}\n${switch (states[i]) {
                  _CheckStatus.waiting => '未检查',
                  _CheckStatus.running => '检查中…',
                  _CheckStatus.passed => '通过',
                  _CheckStatus.failed => '未通过，请重试或检查系统设置',
                  _CheckStatus.skipped => '未执行网络检查',
                }}',
              ),
              leading: states[i] == _CheckStatus.running
                  ? const GinkgoActivity(size: 16)
                  : Icon(
                      switch (states[i]) {
                        _CheckStatus.passed =>
                          CupertinoIcons.checkmark_circle_fill,
                        _CheckStatus.failed =>
                          CupertinoIcons.exclamationmark_circle,
                        _ => CupertinoIcons.circle,
                      },
                      color: switch (states[i]) {
                        _CheckStatus.passed => CupertinoColors.systemGreen,
                        _CheckStatus.failed => CupertinoColors.systemOrange,
                        _ => CupertinoColors.secondaryLabel.resolveFrom(
                          context,
                        ),
                      },
                    ),
            ),
        ],
      ),
    ],
  );
}
