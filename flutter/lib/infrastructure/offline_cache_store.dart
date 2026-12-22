import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import 'package:ginkgo_mirror/application/contracts.dart';
import 'package:ginkgo_mirror/application/serial_queue.dart';
import 'package:ginkgo_mirror/infrastructure/atomic_file.dart';
import 'package:ginkgo_mirror/infrastructure/offline_snapshot_batch.dart';

/// Lightweight pointer to the last signed-in account for 0ms offline-first
/// startup. Never stores credentials, cookies, or tokens.
class OfflineSessionHint {
  const OfflineSessionHint({required this.account, this.name, this.route});

  final String account;
  final String? name;
  final RouteChoice? route;

  SessionResponse toPlaceholderSession() => SessionResponse(
    state: SessionState.signedIn,
    account: account,
    name: name,
    remembered: true,
    route: route,
  );
}

/// Account-isolated read-only disk cache for core daily snapshots (schedule,
/// today courses, homework). Kept intentionally compact and best-effort:
/// corrupt or unreadable files simply fall back to empty cache.
class OfflineCacheStore {
  OfflineCacheStore({Future<Directory> Function()? supportDirectory})
    : _supportDirectory = supportDirectory ?? getApplicationSupportDirectory;

  static final shared = OfflineCacheStore();

  static const int _maxCachedWeeks = 4;

  final Future<Directory> Function() _supportDirectory;
  final _queue = SerialTaskQueue();
  Future<Directory>? _cachedRootFuture;
  final Map<String, String> _digestCache = <String, String>{};
  final Map<String, Map<String, Object?>?> _accountCache =
      <String, Map<String, Object?>?>{};

  OfflineSnapshotBatch? _batch;
  ({String digest, FailureCode? failure, Future<HomeworkResponse?> result})?
  _reading;

  Future<T> _enqueue<T>(Future<T> Function() work) {
    // A read or clear is a barrier. A later save must never cross it.
    _batch = null;
    _reading = null;
    return _queue.run(work);
  }

  Future<void> _save(
    String account,
    void Function(Map<String, Object?>) update,
  ) {
    final digest = _accountDigest(account);
    final pending = _batch;
    if (pending != null && pending.digest == digest) {
      pending.updates.add(update);
      return pending.done;
    }
    final batch = OfflineSnapshotBatch(digest, update);
    batch.done = _enqueue(() async {
      if (identical(_batch, batch)) _batch = null;
      try {
        final root = batch.merge(await _readAccountRoot(account));
        if (root == null) return;
        await _atomicWrite(await _accountFile(account), root);
        _accountCache[digest] = root;
      } catch (_) {
        // Best-effort snapshots. Keep the last committed in-memory root.
      }
    });
    _batch = batch;
    return batch.done;
  }

  Future<Directory> _cacheDir() async {
    Future<Directory> resolveRoot() {
      final existing = _cachedRootFuture;
      if (existing != null) return existing;
      late final Future<Directory> created;
      created = _supportDirectory().catchError((
        Object error,
        StackTrace stack,
      ) {
        if (identical(_cachedRootFuture, created)) _cachedRootFuture = null;
        Error.throwWithStackTrace(error, stack);
      });
      return _cachedRootFuture = created;
    }

    final root = await resolveRoot();
    return Directory('${root.path}${Platform.pathSeparator}offline-cache-v1');
  }

  String _accountDigest(String account) {
    final normalized = account.trim().toLowerCase();
    return _digestCache.putIfAbsent(
      normalized,
      () => sha256.convert(utf8.encode(normalized)).toString().substring(0, 24),
    );
  }

  Future<File> _hintFile() async => File(
    '${(await _cacheDir()).path}${Platform.pathSeparator}session-hint-v1.json',
  );

  Future<File> _accountFile(String account) async => File(
    '${(await _cacheDir()).path}${Platform.pathSeparator}acct-${_accountDigest(account)}.json',
  );

  Future<Map<String, Object?>?> _readAccountRoot(String account) async {
    final digest = _accountDigest(account);
    if (_accountCache.containsKey(digest)) {
      return _accountCache[digest];
    }
    final decoded = await _readJson(await _accountFile(account));
    _accountCache[digest] = decoded;
    return decoded;
  }

  Future<void> _atomicWrite(File file, Map<String, Object?> data) =>
      writeFileAtomically(file, jsonEncode(data));

  Future<Map<String, Object?>?> _readJson(File file) async {
    if (!await file.exists()) return null;
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is Map<String, dynamic>) {
        return Map<String, Object?>.from(decoded);
      }
    } catch (_) {
      // Corrupt cache is ignored rather than blocking app startup.
    }
    return null;
  }

  Future<OfflineSessionHint?> readSessionHint() => _enqueue(() async {
    try {
      final map = await _readJson(await _hintFile());
      if (map == null) return null;
      final account = map['account'];
      if (account is! String || account.trim().isEmpty) return null;
      final name = map['name'];
      final routeName = map['route'];
      final route = switch (routeName) {
        'direct' => RouteChoice.direct,
        'webVpn' => RouteChoice.webVpn,
        'automatic' => RouteChoice.automatic,
        _ => null,
      };
      return OfflineSessionHint(
        account: account,
        name: name is String && name.isNotEmpty ? name : null,
        route: route,
      );
    } catch (_) {
      return null;
    }
  });

  Future<void> saveSessionHint(OfflineSessionHint hint) => _enqueue(() async {
    if (hint.account.trim().isEmpty) return;
    try {
      await _atomicWrite(await _hintFile(), {
        'v': 1,
        'account': hint.account,
        'name': hint.name,
        'route': hint.route?.name,
      });
    } catch (_) {}
  });

  Future<void> clearSessionHint() => _enqueue(() async {
    try {
      final file = await _hintFile();
      if (await file.exists()) await file.delete();
    } catch (_) {}
  });

  /// Clear only decoded data, in commit order. A write already in progress
  /// must not repopulate the discarded cache after this barrier completes.
  Future<void> releaseCachedData() => _enqueue(() async {
    _accountCache.clear();
    _digestCache.clear();
  });

  Future<void> clearAccount(String? account) => _enqueue(() async {
    try {
      if (account != null && account.trim().isNotEmpty) {
        _accountCache.remove(_accountDigest(account));
        final file = await _accountFile(account);
        _digestCache.remove(account.trim().toLowerCase());
        if (await file.exists()) await file.delete();
      } else {
        _accountCache.clear();
        _digestCache.clear();
        final dir = await _cacheDir();
        if (await dir.exists()) await dir.delete(recursive: true);
      }
    } catch (_) {}
  });

  Future<void> saveToday(String account, TodayResponse value) {
    if (account.trim().isEmpty || value.failure != null || value.date.isEmpty) {
      return Future.value();
    }
    return _save(account, (root) => root['today'] = _encodeToday(value));
  }

  Future<TodayResponse?> readToday(
    String account, {
    FailureCode? attachFailure,
  }) => _enqueue(() async {
    if (account.trim().isEmpty) return null;
    try {
      final root = await _readAccountRoot(account);
      final raw = root?['today'];
      if (raw is! Map) return null;
      return _decodeToday(raw, attachFailure);
    } catch (_) {
      return null;
    }
  });

  Future<void> saveSchedule(
    String account,
    ScheduleResponse value, {
    String? requestedTermId,
    int? requestedWeek,
  }) {
    if (account.trim().isEmpty ||
        value.failure != null ||
        value.termId.isEmpty) {
      return Future.value();
    }
    return _save(account, (root) {
      final encoded = _encodeSchedule(value);
      final weeks = _scheduleWeeks(root);
      final key = '${value.termId}:${value.weekNumber}';
      // Keep just one payload per (term, week), including the default week.
      // Upgrade v1 files without letting a stale duplicate beat a refreshed week.
      final defaultKey = requestedTermId == null && requestedWeek == null
          ? key
          : _defaultKey(root);
      root.remove('scheduleDefault');
      if (defaultKey == null) {
        root.remove('scheduleDefaultKey');
      } else {
        root['scheduleDefaultKey'] = defaultKey;
      }
      weeks.remove(key);
      weeks[key] = encoded;
      while (weeks.length > _maxCachedWeeks) {
        weeks.remove(weeks.keys.firstWhere((k) => k != defaultKey));
      }
      root['scheduleWeeks'] = weeks;
    });
  }

  static String? _defaultKey(Map<String, Object?> root) {
    final key = root['scheduleDefaultKey'];
    if (key is String && key.trim().isNotEmpty) return key;
    final legacy = root['scheduleDefault'];
    if (legacy is! Map ||
        legacy['termId'] is! String ||
        legacy['weekNumber'] is! int) {
      return null;
    }
    return "${legacy['termId']}:${legacy['weekNumber']}";
  }

  static Map<String, Object?> _scheduleWeeks(Map<String, Object?> root) {
    final raw = root['scheduleWeeks'];
    final weeks = raw is Map
        ? Map<String, Object?>.from(raw)
        : <String, Object?>{};
    final legacy = root['scheduleDefault'];
    final key = _defaultKey(root);
    if (key != null && legacy is Map) weeks.putIfAbsent(key, () => legacy);
    return weeks;
  }

  Future<ScheduleResponse?> readSchedule(
    String account, {
    String? termId,
    int? week,
    FailureCode? attachFailure,
  }) => _enqueue(() async {
    if (account.trim().isEmpty) return null;
    try {
      final root = await _readAccountRoot(account);
      if (root == null) return null;
      final weeks = _scheduleWeeks(root);
      final defaultWeek = weeks[_defaultKey(root)];
      Object? hit;
      if (week == null && termId == null) {
        hit = defaultWeek ?? weeks.values.lastOrNull;
      } else if (week != null) {
        final term =
            termId ?? (defaultWeek is Map ? defaultWeek['termId'] : null);
        if (term != null) {
          hit = weeks['$term:$week'];
        } else {
          final matches = weeks.values.whereType<Map>().where(
            (entry) => entry['weekNumber'] == week,
          );
          if (matches.length == 1) hit = matches.single;
        }
      } else if (defaultWeek is Map && defaultWeek['termId'] == termId) {
        hit = defaultWeek;
      }
      return hit is Map ? _decodeSchedule(hit, attachFailure) : null;
    } catch (_) {
      return null;
    }
  });

  Future<void> saveHomework(String account, HomeworkResponse value) {
    if (account.trim().isEmpty ||
        value.failure != null ||
        value.termCode.isEmpty) {
      return Future.value();
    }
    return _save(account, (root) => root['homework'] = _encodeHomework(value));
  }

  Future<HomeworkResponse?> readHomework(
    String account, {
    FailureCode? attachFailure,
  }) {
    if (account.trim().isEmpty) return Future.value();
    final digest = _accountDigest(account);
    final pending = _reading;
    if (pending != null &&
        pending.digest == digest &&
        pending.failure == attachFailure) {
      return pending.result;
    }
    late final Future<HomeworkResponse?> result;
    result =
        _enqueue<HomeworkResponse?>(() async {
          try {
            final root = await _readAccountRoot(account);
            final raw = root?['homework'];
            if (raw is! Map) return null;
            return _decodeHomework(raw, attachFailure);
          } catch (_) {
            return null;
          }
        }).whenComplete(() {
          if (identical(_reading?.result, result)) _reading = null;
        });
    _reading = (digest: digest, failure: attachFailure, result: result);
    return result;
  }

  static Map<String, Object?> _encodeToday(TodayResponse v) => {
    'date': v.date,
    'fetchedAt': v.fetchedAt,
    'courses': [
      for (final c in v.courses)
        {
          'name': c.name,
          'place': c.place,
          'time': c.time,
          'shortName': c.shortName,
        },
    ],
  };

  static TodayResponse _decodeToday(
    Map<dynamic, dynamic> raw,
    FailureCode? failure,
  ) {
    final list = raw['courses'] is List ? raw['courses'] as List : const [];
    return TodayResponse(
      date: raw['date']?.toString() ?? '',
      fetchedAt: raw['fetchedAt'] as String?,
      courses: [
        for (final item in list)
          if (item is Map)
            TodayCourse(
              name: item['name']?.toString() ?? '',
              place: item['place'] as String?,
              time: item['time'] as String?,
              shortName: item['shortName'] as String?,
            ),
      ],
      failure: failure,
    );
  }

  static Map<String, Object?> _encodeSchedule(ScheduleResponse v) => {
    'termId': v.termId,
    'weekNumber': v.weekNumber,
    'fetchedAt': v.fetchedAt,
    'terms': [
      for (final t in v.terms)
        {'id': t.id, 'name': t.name, 'selected': t.selected},
    ],
    'weeks': [
      for (final w in v.weeks)
        {
          'number': w.number,
          'startDate': w.startDate,
          'endDate': w.endDate,
          'current': w.current,
        },
    ],
    'courses': [
      for (final c in v.courses)
        {
          'id': c.id,
          'name': c.name,
          'day': c.day,
          'startSection': c.startSection,
          'endSection': c.endSection,
          'startTime': c.startTime,
          'endTime': c.endTime,
          'place': c.place,
          'teacher': c.teacher,
          'color': c.color,
        },
    ],
    'exams': [
      for (final e in v.exams)
        {
          'id': e.id,
          'courseName': e.courseName,
          'courseNo': e.courseNo,
          'examTimeDescription': e.examTimeDescription,
          'examDate': e.examDate,
          'startTime': e.startTime,
          'endTime': e.endTime,
          'examPlace': e.examPlace,
          'examSeatNo': e.examSeatNo,
          'week': e.week,
          'examStatus': e.examStatus,
          'examType': e.examType,
        },
    ],
  };

  static ScheduleResponse _decodeSchedule(
    Map<dynamic, dynamic> raw,
    FailureCode? failure,
  ) {
    final termsRaw = raw['terms'] is List ? raw['terms'] as List : const [];
    final weeksRaw = raw['weeks'] is List ? raw['weeks'] as List : const [];
    final coursesRaw = raw['courses'] is List
        ? raw['courses'] as List
        : const [];
    final examsRaw = raw['exams'] is List ? raw['exams'] as List : const [];
    return ScheduleResponse(
      termId: raw['termId']?.toString() ?? '',
      weekNumber: (raw['weekNumber'] as num?)?.toInt() ?? 1,
      fetchedAt: raw['fetchedAt'] as String?,
      terms: [
        for (final t in termsRaw)
          if (t is Map)
            ScheduleTerm(
              id: t['id']?.toString() ?? '',
              name: t['name']?.toString() ?? '',
              selected: t['selected'] == true,
            ),
      ],
      weeks: [
        for (final w in weeksRaw)
          if (w is Map)
            ScheduleWeek(
              number: (w['number'] as num?)?.toInt() ?? 1,
              startDate: w['startDate']?.toString() ?? '',
              endDate: w['endDate']?.toString() ?? '',
              current: w['current'] == true,
            ),
      ],
      courses: [
        for (final c in coursesRaw)
          if (c is Map)
            ScheduleCourse(
              id: c['id']?.toString() ?? '',
              name: c['name']?.toString() ?? '',
              day: (c['day'] as num?)?.toInt() ?? 1,
              startSection: (c['startSection'] as num?)?.toInt() ?? 1,
              endSection: (c['endSection'] as num?)?.toInt() ?? 1,
              startTime: c['startTime'] as String?,
              endTime: c['endTime'] as String?,
              place: c['place'] as String?,
              teacher: c['teacher'] as String?,
              color: c['color'] as String?,
            ),
      ],
      exams: [
        for (final e in examsRaw)
          if (e is Map)
            ScheduleExam(
              id: e['id']?.toString() ?? '',
              courseName: e['courseName']?.toString() ?? '',
              courseNo: e['courseNo'] as String?,
              examTimeDescription: e['examTimeDescription'] as String?,
              examDate: e['examDate'] as String?,
              startTime: e['startTime'] as String?,
              endTime: e['endTime'] as String?,
              examPlace: e['examPlace'] as String?,
              examSeatNo: e['examSeatNo'] as String?,
              week: (e['week'] as num?)?.toInt(),
              examStatus: e['examStatus'] as String?,
              examType: e['examType'] as String?,
            ),
      ],
      failure: failure,
    );
  }

  static Map<String, Object?> _encodeHomework(HomeworkResponse v) => {
    'termName': v.termName,
    'termCode': v.termCode,
    'fetchedAt': v.fetchedAt,
    'rolesComplete': v.rolesComplete,
    'items': [
      for (final i in v.items)
        {
          'courseRole': i.courseRole,
          'teacherName': i.teacherName,
          'id': i.id,
          'courseId': i.courseId,
          'courseName': i.courseName,
          'title': i.title,
          'publishedAt': i.publishedAt,
          'dueAt': i.dueAt,
          'status': i.status.name,
          'statusDetail': i.statusDetail,
          'score': i.score,
        },
    ],
  };

  static HomeworkResponse _decodeHomework(
    Map<dynamic, dynamic> raw,
    FailureCode? failure,
  ) {
    final itemsRaw = raw['items'] is List ? raw['items'] as List : const [];
    return HomeworkResponse(
      termName: raw['termName']?.toString() ?? '',
      termCode: raw['termCode']?.toString() ?? '',
      fetchedAt: raw['fetchedAt'] as String?,
      rolesComplete: raw['rolesComplete'] as bool?,
      items: List.unmodifiable([
        for (final i in itemsRaw)
          if (i is Map)
            HomeworkItem(
              courseRole: i['courseRole'] as String?,
              teacherName: i['teacherName'] as String?,
              id: i['id']?.toString() ?? '',
              courseId: i['courseId'] as String?,
              courseName: i['courseName']?.toString() ?? '',
              title: i['title']?.toString() ?? '',
              publishedAt: i['publishedAt'] as String?,
              dueAt: i['dueAt'] as String?,
              status: switch (i['status']) {
                'submitted' => HomeworkStatus.submitted,
                'pending' => HomeworkStatus.pending,
                _ => HomeworkStatus.unknown,
              },
              statusDetail: i['statusDetail'] as String?,
              score: i['score'] as String?,
            ),
      ]),
      failure: failure,
    );
  }
}
