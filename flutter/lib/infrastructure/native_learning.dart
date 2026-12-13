import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../application/contracts.dart';
import '../application/learning.dart';
import '../application/learning_context.dart';
import '../src/rust/api/live/homework.dart' as live;
import '../src/rust/api/live/learning.dart' as live;

import 'package:ginkgo_mirror/infrastructure/learning_snapshot_store.dart';
import 'package:ginkgo_mirror/infrastructure/native_command.dart';

/// A failed collection read has no fresh rows, but its typed failure remains
/// distinguishable from a successful empty result.
LearningRead<T> projectLearningRead<T>({
  required FailureCode? failure,
  required T data,
}) => LearningRead(data, stale: failure != null, failure: failure);

List<LearningCourse> _courses(live.LearningCoursesResponse r) =>
    List.unmodifiable(
      (r.data ?? const []).map(
        (x) => LearningCourse(
          id: x.id,
          name: x.name,
          teacher: x.teacher,
          term: x.term,
          sourceUrl: x.sourceUrl,
        ),
      ),
    );

List<CourseAnnouncement> _announcements(live.CourseAnnouncementsResponse r) =>
    List.unmodifiable(
      (r.data ?? const []).map(
        (x) => CourseAnnouncement(x.id, x.title, x.publishedAt),
      ),
    );

@visibleForTesting
CourseAnnouncementDetail decodeAnnouncementDetail(
  live.CourseAnnouncementDetailResponse r,
) {
  final d = r.data;
  if (r.failure != null || d == null) {
    throw StateError('公告详情读取失败，请重试或前往官网');
  }
  return CourseAnnouncementDetail(
    id: d.id,
    title: d.title,
    content: d.content,
    attachments: d.attachments
        .map((a) => LearningAttachment(a.id, a.name))
        .toList(),
  );
}

CourseResourcePage _resources(live.CourseResourcePageResponse r) {
  final d = r.data;
  if (d == null) return CourseResourcePage([], 1, false);
  return CourseResourcePage(
    d.items.map((a) {
      if (a.folder && a.downloadable) {
        throw const FormatException('资料目录不能当作文件下载');
      }
      return CourseResource(
        id: a.id,
        name: a.name,
        folder: a.folder,
        downloadable: a.downloadable,
        updatedAt: a.updatedAt,
        extension: a.extension_,
      );
    }).toList(),
    d.page,
    d.hasNext,
  );
}

List<CourseAssessment> _assessments(live.CourseAssessmentsResponse r) =>
    List.unmodifiable(
      (r.data ?? const []).map(
        (x) => CourseAssessment(
          id: x.id,
          title: x.title,
          startsAt: x.startsAt,
          dueAt: x.dueAt,
          score: x.score,
          sourceUrl: x.sourceUrl,
        ),
      ),
    );

List<LearningColumn> _columns(live.LearningColumnsResponse r) {
  final ids = <String>{};
  return List.unmodifiable(
    (r.data ?? const []).map((x) {
      final kind = switch (x.kind) {
        live.LearningColumnKindDto.announcement => 'announcement',
        live.LearningColumnKindDto.assessment => 'assessment',
      };
      if (x.id.isEmpty || !ids.add(x.id)) {
        throw const FormatException('课程栏目身份或类型无效');
      }
      return LearningColumn(id: x.id, name: x.name, kind: kind);
    }),
  );
}

@visibleForTesting
LearningCapabilities decodeLearningCapabilities(
  live.LearningCapabilitiesResponse r,
) {
  String state(live.LearningCapabilityStateDto value) => switch (value) {
    live.LearningCapabilityStateDto.unknown => 'unknown',
    live.LearningCapabilityStateDto.available => 'available',
    live.LearningCapabilityStateDto.authRequired => 'authRequired',
    live.LearningCapabilityStateDto.temporarilyUnavailable =>
      'temporarilyUnavailable',
    live.LearningCapabilityStateDto.protocolChanged => 'protocolChanged',
    live.LearningCapabilityStateDto.accessDenied => 'accessDenied',
  };
  final d = r.data;
  if (r.failure != null || d == null) {
    throw StateError('学习接口状态暂不可用');
  }
  return LearningCapabilities(
    columns: state(d.columns),
    announcements: state(d.announcements),
    resources: state(d.resources),
    assessments: state(d.assessments),
    resourceDownload: state(d.resourceDownload),
    announcementDownload: state(d.announcementDownload),
  );
}

mixin NativeLearning
    implements
        LearningCourseGateway,
        CourseAnnouncementGateway,
        CourseResourceGateway,
        CourseAssessmentGateway,
        CourseLearningContextGateway {
  String? get expectedAccount;

  String? get _boundOwner {
    final owner = expectedAccount;
    return owner != null && owner.isNotEmpty ? owner : null;
  }

  String _requireOwner() {
    final owner = _boundOwner;
    if (owner == null) throw StateError('账号未绑定');
    return owner;
  }

  Future<LearningRead<T>> _readSnapshot<R, T>({
    required T emptyData,
    required Future<R> Function(String owner) fetch,
    required FailureCode? Function(R) failureOf,
    required T Function(R) project,
  }) async {
    final owner = _boundOwner;
    if (owner == null) {
      return LearningRead(
        emptyData,
        stale: true,
        failure: FailureCode.sessionExpired,
      );
    }
    final response = await learningSnapshots.read(
      owner,
      () => boundedNativeRead(() => fetch(owner)),
      failureOf,
    );
    return projectLearningRead(
      failure: failureOf(response),
      data: project(response),
    );
  }

  LearningDownload _download(live.HomeworkFileDownloadResponse r) {
    if (r.failure != null || r.name == null || r.bytes == null) {
      throw StateError('学习附件下载失败，请前往官网');
    }
    return LearningDownload(r.name!, Uint8List.fromList(r.bytes!));
  }

  @override
  Future<LearningRead<List<LearningCourse>>> learningCourses({
    bool forceRefresh = false,
  }) => _readSnapshot(
    emptyData: const [],
    fetch: (owner) =>
        live.learningCourses(expectedAccount: owner, force: forceRefresh),
    failureOf: (r) => r.failure,
    project: _courses,
  );

  @override
  Future<LearningRead<List<CourseAnnouncement>>> courseAnnouncements(
    String course, {
    bool forceRefresh = false,
  }) => _readSnapshot(
    emptyData: const [],
    fetch: (owner) => live.courseAnnouncements(
      expectedAccount: owner,
      course: course,
      force: forceRefresh,
    ),
    failureOf: (r) => r.failure,
    project: _announcements,
  );

  @override
  Future<CourseAnnouncementDetail> courseAnnouncementDetail(
    String course,
    String id,
  ) async {
    final owner = _requireOwner();
    return decodeAnnouncementDetail(
      await boundedNativeRead(
        () => live.courseAnnouncementDetail(
          expectedAccount: owner,
          course: course,
          id: id,
        ),
      ),
    );
  }

  @override
  Future<LearningRead<CourseResourcePage>> courseResources(
    String course, {
    String? folder,
    int page = 1,
    bool forceRefresh = false,
  }) => _readSnapshot(
    emptyData: CourseResourcePage(const [], page, false),
    fetch: (owner) => live.courseResources(
      expectedAccount: owner,
      course: course,
      folder: folder,
      page: page,
      force: forceRefresh,
    ),
    failureOf: (r) => r.failure,
    project: _resources,
  );

  @override
  Future<LearningRead<List<CourseAssessment>>> courseAssessments(
    String course, {
    bool forceRefresh = false,
  }) => _readSnapshot(
    emptyData: const [],
    fetch: (owner) => live.courseAssessments(
      expectedAccount: owner,
      course: course,
      force: forceRefresh,
    ),
    failureOf: (r) => r.failure,
    project: _assessments,
  );

  @override
  Future<LearningDownload> courseResourceDownload(
    String course,
    String id, {
    String? folder,
    int page = 1,
  }) async {
    final owner = _requireOwner();
    return _download(
      await boundedNativeWrite(
        () => live.courseResourceDownload(
          expectedAccount: owner,
          course: course,
          folder: folder,
          page: page,
          id: id,
        ),
      ),
    );
  }

  @override
  Future<LearningDownload> courseAnnouncementAttachment(
    String course,
    String id,
    String file,
  ) async {
    final owner = _requireOwner();
    return _download(
      await boundedNativeWrite(
        () => live.courseAnnouncementAttachment(
          expectedAccount: owner,
          course: course,
          id: id,
          file: file,
        ),
      ),
    );
  }

  @override
  Future<LearningRead<List<LearningColumn>>> learningColumns(
    String course, {
    bool forceRefresh = false,
  }) => _readSnapshot(
    emptyData: const [],
    fetch: (owner) => live.courseLearningColumns(
      expectedAccount: owner,
      course: course,
      force: forceRefresh,
    ),
    failureOf: (r) => r.failure,
    project: _columns,
  );

  @override
  Future<LearningCapabilities> learningCapabilities(String course) async {
    final owner = _requireOwner();
    return decodeLearningCapabilities(
      await boundedNativeRead(
        () => live.courseLearningCapabilities(
          expectedAccount: owner,
          course: course,
        ),
      ),
    );
  }

  @override
  Future<LearningRead<List<CourseAnnouncement>>> courseAnnouncementsIn(
    String course,
    String column, {
    bool forceRefresh = false,
  }) => _readSnapshot(
    emptyData: const [],
    fetch: (owner) => live.courseAnnouncementsIn(
      expectedAccount: owner,
      course: course,
      column: column,
      force: forceRefresh,
    ),
    failureOf: (r) => r.failure,
    project: _announcements,
  );

  @override
  Future<CourseAnnouncementDetail> courseAnnouncementDetailIn(
    String course,
    String column,
    String id,
  ) async {
    final owner = _requireOwner();
    return decodeAnnouncementDetail(
      await boundedNativeRead(
        () => live.courseAnnouncementDetailIn(
          expectedAccount: owner,
          course: course,
          column: column,
          id: id,
        ),
      ),
    );
  }

  @override
  Future<LearningRead<List<CourseAssessment>>> courseAssessmentsIn(
    String course,
    String column, {
    bool forceRefresh = false,
  }) => _readSnapshot(
    emptyData: const [],
    fetch: (owner) => live.courseAssessmentsIn(
      expectedAccount: owner,
      course: course,
      column: column,
      force: forceRefresh,
    ),
    failureOf: (r) => r.failure,
    project: _assessments,
  );

  @override
  Future<LearningRead<CourseResourcePage>> courseResourcesAt(
    String course, {
    List<String> path = const [],
    int page = 1,
    bool forceRefresh = false,
  }) => _readSnapshot(
    emptyData: CourseResourcePage(const [], page, false),
    fetch: (owner) => live.courseResourcesAt(
      expectedAccount: owner,
      course: course,
      path: path,
      page: page,
      force: forceRefresh,
    ),
    failureOf: (r) => r.failure,
    project: _resources,
  );

  @override
  Future<LearningDownload> courseResourceDownloadAt(
    String course,
    String id, {
    List<String> path = const [],
    int page = 1,
  }) async {
    final owner = _requireOwner();
    return _download(
      await boundedNativeWrite(
        () => live.courseResourceDownloadAt(
          expectedAccount: owner,
          course: course,
          path: path,
          page: page,
          id: id,
        ),
      ),
    );
  }

  @override
  Future<LearningDownload> courseAnnouncementAttachmentIn(
    String course,
    String column,
    String id,
    String file,
  ) async {
    final owner = _requireOwner();
    return _download(
      await boundedNativeWrite(
        () => live.courseAnnouncementAttachmentIn(
          expectedAccount: owner,
          course: course,
          column: column,
          id: id,
          file: file,
        ),
      ),
    );
  }
}
