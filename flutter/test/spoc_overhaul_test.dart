import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/file_actions.dart';
import 'package:ginkgo_mirror/application/homework_files.dart';
import 'package:ginkgo_mirror/application/learning.dart';
import 'package:ginkgo_mirror/application/platform_actions.dart';
import 'package:ginkgo_mirror/features/homework/homework_detail_page.dart';
import 'package:ginkgo_mirror/features/homework/homework_page.dart';
import 'package:ginkgo_mirror/features/learning/learning_course_page.dart';
import 'package:ginkgo_mirror/features/learning/learning_page.dart';
import 'package:ginkgo_mirror/infrastructure/demo_homework_files.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/widgets/spoc_visuals.dart';

import 'learning_page_test.dart' show LearningFake;
import 'mirror_widget_test.dart' show ControlledService;
import 'platform_actions_fake.dart';

class _TermLearningGateway extends LearningFake {
  @override
  Future<LearningRead<List<LearningCourse>>> learningCourses({
    bool forceRefresh = false,
  }) async => const LearningRead([
    LearningCourse(
      id: 'c-cur-1',
      name: '机器人控制技术',
      teacher: '合成教师甲, 合成教师乙',
      term: '2026-20271',
      sourceUrl: 'https://spoc.buaa.edu.cn/course/cur-1',
    ),
    LearningCourse(
      id: 'c-old-1',
      name: '矩阵分析基础',
      teacher: '合成教师丙',
      term: '2025-20262',
      sourceUrl: 'https://spoc.buaa.edu.cn/course/old-1',
    ),
  ]);

  @override
  Future<LearningRead<CourseResourcePage>> courseResources(
    String course, {
    String? folder,
    int page = 1,
    bool forceRefresh = false,
  }) async => LearningRead(
    CourseResourcePage(
      [
        const CourseResource(
          id: 'res-ppt',
          name: '第3章课程讲义.pptx',
          folder: false,
          downloadable: false,
          extension: 'pptx',
        ),
      ],
      1,
      false,
    ),
  );
}

class _SpocDetailService extends ControlledService
    implements HomeworkFilesGateway {
  _SpocDetailService({
    required this.detailStatus,
    required this.detailDueAt,
    this.detailSubmittedAt,
    this.detailContent,
  });

  final String detailStatus;
  final String detailDueAt;
  final String? detailSubmittedAt;
  final String? detailContent;
  final _files = DemoHomeworkFiles();

  @override
  Future<HomeworkDetailResponse> homeworkDetail(
    String assignmentId, {
    bool forceRefresh = false,
  }) async => HomeworkDetailResponse(
    status: detailStatus,
    stale: false,
    content: detailContent,
    dueAt: detailDueAt,
    publishedAt: '2099-12-01 08:00:00',
    submittedAt: detailSubmittedAt,
    sourceUrl: 'https://spoc.buaa.edu.cn/hw/$assignmentId',
  );

  @override
  Future<HomeworkFileWorkspace> homeworkFiles(String assignmentId) async {
    final base = await _files.homeworkFiles('fixture');
    return HomeworkFileWorkspace(
      assignmentId: assignmentId,
      methods: base.methods,
      extensions: base.extensions,
      attachments: base.attachments,
      canSubmit: base.canSubmit,
      limitBytes: 20 * 1024 * 1024,
      limit: base.limit,
      count: base.count,
      blockedReason: base.blockedReason,
      returned: base.returned,
      text: base.text,
      feedback: base.feedback,
    );
  }

  @override
  Future<List<HomeworkPendingSubmission>> pendingHomeworkSubmissions({
    String? assignmentId,
  }) => Future.value(const []);

  @override
  Future<List<HomeworkCapabilityEvidence>> homeworkCapabilities(
    String assignmentId,
  ) => _files.homeworkCapabilities(assignmentId);

  @override
  Future<HomeworkFileReceipt> uploadHomeworkFile(
    String assignmentId,
    String name,
    Uint8List bytes,
  ) => _files.uploadHomeworkFile(assignmentId, name, bytes);

  @override
  Future<MutationResponse> submitHomeworkFile(String handle) =>
      _files.submitHomeworkFile(handle);

  @override
  Future<MutationResponse> reconcileHomeworkFile(String handle) =>
      _files.reconcileHomeworkFile(handle);

  @override
  Future<HomeworkFileDownload> downloadHomeworkFile(
    String assignmentId,
    String attachmentId,
  ) => _files.downloadHomeworkFile(assignmentId, attachmentId);
}

void main() {
  test('SPOC course and file visuals eliminate monograms and video-icon slides', () {
    final robotics = spocCourseVisual('id-1', '机器人控制技术');
    expect(robotics.icon, CupertinoIcons.gear_alt_fill);

    final security = spocCourseVisual('id-2', '科研保密与网络安全');
    expect(security.icon, CupertinoIcons.lock_shield_fill);

    final slides = spocFileVisual('第3章课程讲义.pptx', 'pptx');
    expect(slides.icon, CupertinoIcons.rectangle_stack_fill);
    expect(slides.icon, isNot(CupertinoIcons.play_rectangle_fill));
    expect(slides.badge, 'PPT');

    expect(formatSpocTeachers('教师A, 教师B；教师C'), '教师A、教师B、教师C');
    expect(formatSpocByteSize(20 * 1024 * 1024), '20 MB');
  });

  testWidgets('LearningPage groups by formatted semester and collapses archived terms', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = _TermLearningGateway();
    await tester.pumpWidget(
      ginkgoApp(
        home: LearningPage(fileActions: platformActions, service: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2026-2027 秋季学期'), findsAtLeastNWidgets(1));
    expect(find.text('机器人控制技术'), findsOneWidget);
    // No raw term code or character monogram badge.
    expect(find.text('2026-20271'), findsNothing);
    expect(find.text('机'), findsNothing);
    // Past semester is archived cleanly until toggled.
    expect(find.text('往期学期'), findsOneWidget);
    expect(find.text('矩阵分析基础'), findsNothing);

    await tester.tap(find.byKey(const Key('learning-archive-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('矩阵分析基础'), findsOneWidget);
    expect(find.text('2025-2026 春季学期'), findsOneWidget);
  });

  testWidgets('LearningResourceSection hides empty search/root/pagination chrome on small single-page folders', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final service = _TermLearningGateway();
    await tester.pumpWidget(
      ginkgoApp(
        home: LearningCoursePage(
          course: const LearningCourse(
            id: 'c-cur-1',
            name: '机器人控制技术',
            teacher: '教师甲,教师乙',
            term: '2026-20271',
            sourceUrl: 'https://spoc.buaa.edu.cn/course/cur-1',
          ),
          service: service,
          saveFile: null,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('第3章课程讲义.pptx'), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.rectangle_stack_fill), findsAtLeastNWidgets(1));
    expect(find.byIcon(CupertinoIcons.play_rectangle_fill), findsNothing);
    expect(find.text('官网查看'), findsOneWidget);
    expect(find.text('2026-2027 秋季学期'), findsOneWidget);
    expect(find.text('教师甲、教师乙'), findsOneWidget);
    // Clean single-page root omits redundant root label, search, and disabled pagination.
    expect(find.text('根目录'), findsNothing);
    expect(find.byType(CupertinoSearchTextField), findsNothing);
    expect(find.text('第 1 页'), findsNothing);
  });

  testWidgets('HomeworkDetailPage adapts deadline card, formats teachers, and removes internal refresh', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final boundActions = PlatformActions(
      homeworkFilePicker: () async => null,
      homeworkFileSave: (
        file, {
        required bool Function() isCurrent,
        bool openAfterSave = false,
      }) async => const FileSaveResult.saved(),
    );

    // Submitted assignment hides 00:00 urgent warning and uses calm empty body.
    await tester.pumpWidget(
      ginkgoApp(
        brightness: Brightness.dark,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 1600),
            textScaler: TextScaler.linear(1.5),
          ),
          child: HomeworkDetailPage(
            item: const HomeworkItem(
              id: 'spoc:sub-1',
              courseId: 'c1',
              courseName: '系统综合实验',
              teacherName: '教师甲, 教师乙',
              title: '第一次实验报告',
              dueAt: '2099-12-21 00:00:00',
              status: HomeworkStatus.submitted,
            ),
            fileActions: boundActions,
            service: _SpocDetailService(
              detailStatus: '已提交',
              detailDueAt: '2099-12-21 00:00:00',
              detailSubmittedAt: '2099-12-20 14:30:00',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('作业已提交'), findsOneWidget);
    expect(find.textContaining('23:59 前完成提交'), findsNothing);
    expect(find.text('老师暂未填写文字说明'), findsOneWidget);
    expect(find.text('教师甲、教师乙'), findsOneWidget);
    expect(find.text('文件与提交状态'), findsNothing);
    expect(find.textContaining('20 MB'), findsOneWidget);
    expect(find.textContaining('MiB'), findsNothing);
    expect(tester.takeException(), isNull);

    // Pending 00:00 assignment shows the evening-before callout and cleaned body.
    await tester.pumpWidget(
      ginkgoApp(
        home: HomeworkDetailPage(
          item: const HomeworkItem(
            id: 'spoc:pend-1',
            courseId: 'c1',
            courseName: '系统综合实验',
            title: '第二次实验报告',
            dueAt: '2099-12-21 00:00:00',
            status: HomeworkStatus.pending,
          ),
          fileActions: boundActions,
          service: _SpocDetailService(
            detailStatus: '待完成',
            detailDueAt: '2099-12-21 00:00:00',
            detailContent: '1.\n提交仿真模型',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('23:59 前完成提交'), findsOneWidget);
    expect(find.text('1. 提交仿真模型'), findsOneWidget);
    // Normalizes upstream '待完成' into student-facing '待提交'.
    expect(find.text('待提交'), findsOneWidget);
    expect(find.text('待完成'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('SPOC score helpers normalize prefix and numeric unit', () {
    expect(formatSpocScoreBadge('满分:100'), '满分 100');
    expect(formatSpocScoreBadge('满分：90'), '满分 90');
    expect(formatSpocScoreBadge('  '), isNull);
    expect(formatSpocScoreValue('100'), '100 分');
    expect(formatSpocScoreValue('满分:95'), '95 分');
    expect(formatSpocScoreValue('等级制'), '等级制');
  });

  testWidgets('SpocSelectableText works inside CupertinoApp and allows vertical parent scroll', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      CupertinoApp(
        home: CupertinoPageScaffold(
          child: CustomScrollView(
            controller: controller,
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    const SpocSelectableText(
                      '可选择但不会拦截垂直拖拽的作业说明正文。\n'
                      '第二行用于测试纵向滑动传递。\n'
                      '第三行内容。',
                      key: Key('spoc-selectable-target'),
                      style: TextStyle(fontSize: 16, height: 1.5),
                    ),
                    Container(height: 1800, color: CupertinoColors.systemGroupedBackground),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.drag(
      find.byKey(const Key('spoc-selectable-target')),
      const Offset(0, -320),
    );
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeworkDetailPage shows labeled loading while files settle and hides duplicate submitted time', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final pendingFiles = Completer<HomeworkFileWorkspace>();
    final service = _DelayedFilesHomeworkService(pendingFiles.future);
    final boundActions = PlatformActions(
      homeworkFilePicker: () async => null,
      homeworkFileSave: (
        file, {
        required bool Function() isCurrent,
        bool openAfterSave = false,
      }) async => const FileSaveResult.saved(),
    );

    await tester.pumpWidget(
      ginkgoApp(
        home: HomeworkDetailPage(
          item: const HomeworkItem(
            id: 'spoc:sub-dup',
            courseId: 'c1',
            courseName: '计算机系统实验',
            title: '实验二',
            dueAt: '2099-12-21 18:00:00',
            status: HomeworkStatus.submitted,
          ),
          fileActions: boundActions,
          service: service,
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(GinkgoLoadingView), findsOneWidget);
    expect(find.text('正在读取附件与提交记录…'), findsOneWidget);
    // Submitted timestamp shown in green receipt card, not duplicated below.
    expect(find.text('提交时间'), findsNothing);

    pendingFiles.complete(await DemoHomeworkFiles().homeworkFiles('fixture'));
    await tester.pumpAndSettle();
    expect(find.text('正在读取附件与提交记录…'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomeworkPage suppresses repeated course subtitle in submitted tab and formats overdue score', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ginkgoApp(
        home: HomeworkPage(
          initialFilter: 1,
          now: DateTime(2099, 12, 10, 10),
          fileActions: platformActions,
          service: _PolishedListHomeworkService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Submitted tab groups by course header and omits redundant course subtitle on tiles.
    expect(find.text('机器人控制技术'), findsOneWidget);
    expect(find.text('满分 100'), findsOneWidget);
    expect(find.textContaining('满分:100'), findsNothing);

    // Switch to 已截止 tab where all overdue items are > 30 days old: auto-expanded.
    await tester.tap(find.byKey(const Key('homework-filter-overdue')));
    await tester.pumpAndSettle();
    expect(find.text('历史过期作业'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _DelayedFilesHomeworkService extends _SpocDetailService {
  _DelayedFilesHomeworkService(this._workspaceFuture)
    : super(
        detailStatus: '已提交',
        detailDueAt: '2099-12-21 18:00:00',
        detailSubmittedAt: '2099-12-20 12:00:00',
      );

  final Future<HomeworkFileWorkspace> _workspaceFuture;

  @override
  Future<HomeworkFileWorkspace> homeworkFiles(String assignmentId) =>
      _workspaceFuture;
}

class _PolishedListHomeworkService extends ControlledService {
  @override
  Future<HomeworkResponse> homework({bool forceRefresh = false}) async =>
      const HomeworkResponse(
        termName: '2099 秋',
        termCode: '20991',
        items: [
          HomeworkItem(
            id: 'h-sub',
            courseId: 'c1',
            courseName: '机器人控制技术',
            title: '作业 1',
            dueAt: '2099-12-20 23:59:00',
            score: '满分:100',
            status: HomeworkStatus.submitted,
          ),
          HomeworkItem(
            id: 'h-old-over',
            courseId: 'c1',
            courseName: '机器人控制技术',
            title: '历史过期作业',
            dueAt: '2099-09-01 23:59:00',
            status: HomeworkStatus.pending,
          ),
        ],
        fetchedAt: '2099-12-10T10:00:00+08:00',
      );
}
