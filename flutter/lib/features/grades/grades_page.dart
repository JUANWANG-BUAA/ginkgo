import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/grade_baseline.dart';
import 'package:ginkgo_mirror/application/grade_simulator.dart';
import 'package:ginkgo_mirror/application/local_feature_store.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/application/session_memory_cache.dart';
import 'package:ginkgo_mirror/design/apple_design.dart';
import 'package:ginkgo_mirror/features/grades/grade_simulator_panel.dart';
import 'package:ginkgo_mirror/features/grades/grades_course_widgets.dart';
import 'package:ginkgo_mirror/features/grades/grades_desktop_table.dart';
import 'package:ginkgo_mirror/features/grades/grades_visuals.dart';
import 'package:ginkgo_mirror/widgets/apple_widgets.dart';
import 'package:ginkgo_mirror/widgets/desktop_content_frame.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/metric_kit/metric_kit.dart';
import 'package:ginkgo_mirror/widgets/visual_section.dart';

class GradesPage extends StatefulWidget {
  const GradesPage({
    super.key,
    required this.service,
    this.accountId,
    this.localStore,
  });
  final AcademicGateway service;
  final String? accountId;
  final LocalFeatureStore? localStore;
  @override
  State<GradesPage> createState() => _GradesPageState();
}

class _GradesPageState extends State<GradesPage> {
  GradeResponse? data;
  String? error;
  String? notice;
  String? newGradeBanner;
  bool busy = false;
  bool simulating = false;
  int requestSerial = 0;
  int _accountEpoch = 0;
  List<ScheduleTerm> terms = const [];
  String? selectedTerm;
  List<GradeRulePreset> _presets = List<GradeRulePreset>.of(
    GradeRulePreset.builtIn,
  );
  Future<void>? _presetsRestore;
  GradeRulePreset _activePreset = GradeRulePreset.builtIn.first;
  Set<String> _selectedIds = {};
  Map<String, String> _exclusionReasons = {};

  @override
  void initState() {
    super.initState();
    _presetsRestore = _restoreCustomPresets();
    load();
  }

  @override
  void didUpdateWidget(GradesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service ||
        oldWidget.accountId != widget.accountId) {
      _accountEpoch++;
      requestSerial++;
      data = null;
      error = null;
      notice = null;
      newGradeBanner = null;
      busy = false;
      simulating = false;
      terms = const [];
      selectedTerm = null;
      _presets = List<GradeRulePreset>.of(GradeRulePreset.builtIn);
      _activePreset = GradeRulePreset.builtIn.first;
      _selectedIds = {};
      _exclusionReasons = {};
      _presetsRestore = _restoreCustomPresets();
      load();
    }
  }

  Future<void> _restoreCustomPresets() async {
    final store = widget.localStore;
    final account = widget.accountId?.trim();
    if (store == null || account == null || account.isEmpty) return;
    final epoch = _accountEpoch;
    try {
      final raw = await store.read(account, kGradeSimPresetsNamespace);
      if (!mounted || epoch != _accountEpoch) return;
      final saved = GradeRulePreset.decodeList(raw);
      if (saved.isEmpty) return;
      setState(() {
        _presets = [...GradeRulePreset.builtIn, ...saved];
      });
    } catch (_) {}
  }

  void _syncSimulationWithData(GradeResponse result) {
    final applied = applyGradeRulePreset(result.courses, _activePreset);
    _selectedIds = applied.selectedIds;
    _exclusionReasons = applied.reasons;
  }

  Future<void> _checkGradeDiff(
    GradeResponse result,
    int serial,
    int generation,
  ) async {
    bool current() =>
        mounted &&
        requestSerial == serial &&
        generation == SessionMemoryCache.shared.generation;
    if (!current()) return;
    final store = widget.localStore;
    final account = widget.accountId?.trim();
    if (store == null ||
        account == null ||
        account.isEmpty ||
        result.failure != null ||
        result.termId.isEmpty) {
      return;
    }
    try {
      final raw = await store.read(account, kGradeBaselineNamespace);
      final previous = GradeBaseline.decode(raw);
      final outcome = diffGradeResponse(
        previous,
        result,
        timestamp: result.fetchedAt ?? DateTime.now().toUtc().toIso8601String(),
      );
      if (outcome == null || !current()) return;
      await store.write(
        account,
        kGradeBaselineNamespace,
        outcome.baseline.encode(),
      );
      if (!current()) return;
      if (!outcome.isFirstBaseline && outcome.hasChanges) {
        final newCount = outcome.newlyPublished.length;
        final updatedCount = outcome.scoreUpdated.length;
        final parts = <String>[
          if (newCount > 0) '新发布 $newCount 门成绩',
          if (updatedCount > 0) '$updatedCount 门成绩有更新',
        ];
        final noticePayload = GradeNewNotice(
          termId: result.termId,
          newCount: newCount,
          updatedCount: updatedCount,
          detectedAt: outcome.baseline.updatedAt,
        );
        await store.write(
          account,
          kGradeNoticeNamespace,
          noticePayload.encode(),
        );
        if (current()) {
          setState(() => newGradeBanner = '检测到${parts.join('、')}');
        }
      }
    } catch (_) {}
  }

  void _dismissGradeBanner() {
    setState(() => newGradeBanner = null);
    final store = widget.localStore;
    final account = widget.accountId?.trim();
    if (store != null && account != null && account.isNotEmpty) {
      unawaited(
        store.delete(account, kGradeNoticeNamespace).catchError((Object _) {}),
      );
    }
  }

  void _applyPreset(GradeRulePreset preset) {
    final current = data;
    setState(() {
      _activePreset = preset;
      if (current != null) _syncSimulationWithData(current);
    });
  }

  Future<void> _importPreset(GradeRulePreset preset) async {
    final epoch = _accountEpoch;
    await _presetsRestore;
    if (!mounted || epoch != _accountEpoch) return;
    final customOnly =
        _presets
            .skip(GradeRulePreset.builtIn.length)
            .where((p) => p.name != preset.name)
            .toList()
          ..add(preset);
    setState(() {
      _presets = [...GradeRulePreset.builtIn, ...customOnly];
      _activePreset = preset;
      if (data != null) _syncSimulationWithData(data!);
    });
    final store = widget.localStore;
    final account = widget.accountId?.trim();
    if (store != null && account != null && account.isEmpty == false) {
      unawaited(
        store
            .write(
              account,
              kGradeSimPresetsNamespace,
              GradeRulePreset.encodeList(customOnly),
            )
            .catchError((Object _) {}),
      );
    }
  }

  Future<void> load({bool force = false}) async {
    final serial = ++requestSerial;
    final generation = SessionMemoryCache.shared.generation;
    bool canContinue() {
      if (!mounted || serial != requestSerial) return false;
      if (generation == SessionMemoryCache.shared.generation) return true;
      setState(() => busy = false);
      return false;
    }

    setState(() {
      busy = true;
      error = null;
      notice = null;
    });
    try {
      if (terms.isEmpty) {
        final termResult = await widget.service.gradeTerms();
        if (!canContinue()) return;
        if (termResult.failure != null && termResult.terms.isEmpty) {
          setState(() {
            busy = false;
            error = failureMessage(termResult.failure);
          });
          return;
        }
        terms = termResult.terms;
        selectedTerm ??= terms
            .where((term) => term.selected)
            .map((term) => term.id)
            .firstOrNull;
        selectedTerm ??= terms.firstOrNull?.id;
      }
      final result = await widget.service.grades(
        termCode: selectedTerm,
        forceRefresh: force,
      );
      if (!canContinue()) return;
      setState(() {
        busy = false;
        if (result.failure != null && result.fetchedAt == null) {
          error = failureMessage(result.failure);
          return;
        }
        data = result;
        selectedTerm = result.termId.isEmpty ? selectedTerm : result.termId;
        _syncSimulationWithData(result);
        notice = result.failure == null
            ? null
            : '${failureMessage(result.failure)}，正在显示上次结果。';
      });
      unawaited(_checkGradeDiff(result, serial, generation));
    } catch (_) {
      if (!canContinue()) return;
      setState(() {
        busy = false;
        error = failureMessage(null);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final horizontalInset = DesktopContentScope.desktopInsetFor(
      context,
      maxWidth: 900.0,
    );
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground.resolveFrom(
        context,
      ),
      child: CustomScrollView(
        key: const Key('grades-scroll'),
        slivers: [
          ApplePageHeader(
            largeTitle: const Text('成绩'),
            section: '学业',
            subtitle: '查看课程成绩、学分与加权统计',
            icon: CupertinoIcons.chart_bar_alt_fill,
            border: null,
            trailing: AppleToolbarButton(
              label: '刷新成绩',
              busy: busy,
              onPressed: busy ? null : () => load(force: true),
              child: busy
                  ? const GinkgoActivity(size: 17)
                  : const Icon(CupertinoIcons.refresh, size: 24),
            ),
          ),
          CupertinoSliverRefreshControl(onRefresh: () => load(force: true)),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: horizontalInset),
            sliver: SliverList.list(
              children: [
                if (terms.length > 1) _termPicker(),
                if (busy && data != null && selectedTerm != data!.termId)
                  AppleStatusSection(
                    title: '正在切换学期',
                    description:
                        '正在读取${_termName(selectedTerm ?? '')}，当前显示${_termName(data!.termId)}的成绩。',
                  ),
                if (newGradeBanner != null)
                  AppleSection(
                    children: [
                      AppleListTile(
                        key: const Key('grades-new-banner'),
                        leading: Icon(
                          CupertinoIcons.sparkles,
                          color: AppleDesign.statusSuccess.resolveFrom(context),
                        ),
                        title: Text(
                          newGradeBanner!,
                          style: AppleDesign.callout,
                        ),
                        trailing: CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: _dismissGradeBanner,
                          child: const Text('知道了'),
                        ),
                      ),
                    ],
                  ),
                if (notice != null)
                  InlineStatusBanner(message: notice!, isError: false),
                if (error != null)
                  AppleSection(
                    children: [
                      AppleEmptyState(
                        title: error!,
                        description: data == null
                            ? ''
                            : '正在保留${_termName(data!.termId)}的成绩。',
                        error: true,
                        action: '重试',
                        onAction: () => load(force: true),
                      ),
                    ],
                  )
                else if (data == null && busy)
                  const AppleSection(
                    children: [GinkgoLoadingView(label: '正在读取成绩…')],
                  ),
                if (data != null) ..._content(data!),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _termPicker() => AppleSection(
    compactHeader: true,
    children: [
      ApplePickerTile<String>(
        title: '学期',
        value: selectedTerm ?? terms.first.id,
        values: terms.map((term) => term.id).toList(),
        useWheel: terms.length > 6,
        label: (id) {
          final term = terms.where((term) => term.id == id).firstOrNull;
          return term?.name ?? id;
        },
        onSelected: (id) {
          if (id == selectedTerm) return;
          setState(() => selectedTerm = id);
          load(force: true);
        },
      ),
    ],
  );

  List<Widget> _content(GradeResponse data) => [
    if (simulating && data.courses.isNotEmpty) ...[
      AppleSection(
        compactHeader: true,
        children: [
          AppleListTile(
            key: const Key('grades-simulator-toggle'),
            onTap: () => setState(() => simulating = false),
            leading: Icon(
              CupertinoIcons.chart_bar_fill,
              color: CupertinoTheme.of(context).primaryColor,
            ),
            title: Text(
              '退出均分 / GPA 本地试算',
              style: AppleDesign.callout.copyWith(
                color: CupertinoTheme.of(context).primaryColor,
              ),
            ),
            trailing: const CupertinoListTileChevron(),
          ),
        ],
      ),
      GradeSimulatorPanel(
        courses: data.courses,
        termName: _termName(data.termId),
        presets: _presets,
        activePreset: _activePreset,
        selectedIds: _selectedIds,
        exclusionReasons: _exclusionReasons,
        onSelectPreset: _applyPreset,
        onToggleCourse: (id) => setState(() {
          if (_selectedIds.contains(id)) {
            _selectedIds = Set<String>.of(_selectedIds)..remove(id);
            _exclusionReasons = {..._exclusionReasons, id: '已手动取消勾选'};
          } else {
            _selectedIds = Set<String>.of(_selectedIds)..add(id);
            _exclusionReasons = Map<String, String>.of(_exclusionReasons)
              ..remove(id);
          }
        }),
        onSelectAll: () => _applyPreset(GradeRulePreset.builtIn.first),
        onClearAll: () => setState(() {
          _selectedIds = {};
          _exclusionReasons = {
            for (final c in data.courses)
              if (gradeNumericIneligibilityReason(c) == null) c.id: '已手动清空勾选',
          };
        }),
        onImportPreset: _importPreset,
      ),
    ] else ...[
      if (data.courses.isNotEmpty)
        GradesInstrumentCard(
          data: data,
          demo: widget.service.isDemo,
          onToggleSimulator: () => setState(() {
            simulating = true;
            _syncSimulationWithData(data);
          }),
        ),
      if (data.courses.isEmpty)
        AppleSection(
          children: const [
            AppleEmptyState(
              icon: CupertinoIcons.chart_bar,
              title: '本学期暂无成绩',
              description: '成绩尚未发布，或当前学期没有课程。',
            ),
          ],
        )
      else if (DesktopContentScope.canSplit(context))
        GradesDesktopTable(
          courses: data.courses,
          termName: _termName(data.termId),
        )
      else
        AppleSection(
          header: TodaySectionHeader(
            title: '课程成绩',
            icon: CupertinoIcons.book_fill,
            iconColor: GinkgoColors.resourceBlue,
            badge: '${data.courses.length} 门',
          ),
          children: [
            for (final course in data.courses)
              GradeCourseRow(
                key: Key('grade-course-${course.id}'),
                course: course,
                term: _termName(data.termId),
              ),
          ],
        ),
    ],
  ];

  String _termName(String id) {
    final term = terms.where((term) => term.id == id).firstOrNull;
    return term?.name ?? id;
  }
}
