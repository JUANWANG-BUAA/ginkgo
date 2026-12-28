// Explicitly opt-in. Credentials arrive once over adb reverse from a temporary
// loopback server; never place them in dart-defines, fixtures or test output.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ginkgo_mirror/application/graduate.dart' show GraduateView;
import 'package:ginkgo_mirror/features/academic/rules_page.dart';
import 'package:ginkgo_mirror/features/bykc/bykc_page.dart';
import 'package:ginkgo_mirror/features/campus/campus_activities_page.dart';
import 'package:ginkgo_mirror/features/campus_card/campus_card_page.dart';
import 'package:ginkgo_mirror/features/career/career_events_page.dart';
import 'package:ginkgo_mirror/features/cgyy/cgyy_page.dart';
import 'package:ginkgo_mirror/features/checkin/checkin_page.dart';
import 'package:ginkgo_mirror/features/classroom/classroom_page.dart';
import 'package:ginkgo_mirror/features/graduate/graduate_page.dart';
import 'package:ginkgo_mirror/features/grades/grades_page.dart';
import 'package:ginkgo_mirror/features/homework/homework_page.dart';
import 'package:ginkgo_mirror/features/learning/learning_page.dart';
import 'package:ginkgo_mirror/features/library/library_books_page.dart';
import 'package:ginkgo_mirror/features/library/library_history_page.dart';
import 'package:ginkgo_mirror/features/library/library_loans_page.dart';
import 'package:ginkgo_mirror/features/library/library_page.dart';
import 'package:ginkgo_mirror/features/library/library_stats_page.dart';
import 'package:ginkgo_mirror/features/shuttle/shuttle_page.dart';
import 'package:ginkgo_mirror/widgets/loading_widgets.dart';
import 'package:ginkgo_mirror/features/auth/login_page.dart';
import 'package:ginkgo_mirror/main.dart';
import 'package:ginkgo_mirror/shared/app_preferences.dart';
import 'package:ginkgo_mirror/infrastructure/maintenance_service.dart';
import 'package:ginkgo_mirror/infrastructure/native_auth_challenge.dart';
import 'package:ginkgo_mirror/mirror_service.dart';
import 'package:ginkgo_mirror/features/notices/notices_page.dart';
import 'package:ginkgo_mirror/features/settings/settings_page.dart';
import 'package:ginkgo_mirror/src/rust/api/live.dart' as live;
import 'package:ginkgo_mirror/src/rust/api/live/bykc.dart' as live;
import 'package:ginkgo_mirror/src/rust/api/live/campus_info.dart' as live;
import 'package:ginkgo_mirror/src/rust/api/live/cgyy.dart' as live;
import 'package:ginkgo_mirror/src/rust/api/live/graduate.dart' as live;
import 'package:ginkgo_mirror/src/rust/api/live/auth_challenge.dart'
    as challenge;
import 'package:ginkgo_mirror/src/rust/api/mirror.dart' as dto;
import 'package:ginkgo_mirror/src/rust/frb_generated.dart';
import 'package:ginkgo_mirror/features/tasks/tasks_page.dart';
import 'package:ginkgo_mirror/features/today/today_page.dart';
import 'package:ginkgo_mirror/features/schedule/schedule_page.dart';

import 'support.dart';

import 'package:ginkgo_mirror/infrastructure/native_mirror_service.dart';
import 'package:ginkgo_mirror/application/library_stats.dart';

const enabled = bool.fromEnvironment('GINKGO_LIVE_ACCEPTANCE');
const forceDirect = bool.fromEnvironment('GINKGO_LIVE_DIRECT');
const forceWebVpn = bool.fromEnvironment('GINKGO_LIVE_WEBVPN');
const authOnly = bool.fromEnvironment('GINKGO_LIVE_AUTH_ONLY');
const rememberForRecovery = bool.fromEnvironment('GINKGO_LIVE_REMEMBER');
const endpoint = String.fromEnvironment(
  'GINKGO_LIVE_ENDPOINT',
  defaultValue: 'http://127.0.0.1:18764',
);

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets(
    'authorized real-account interface, visual and latency audit',
    (tester) async {
      await RustLib.init();
      final preferences = AppPreferences();
      Future<void> selectRoute(live.RouteChoice choice) async {
        final response = await live.setRoute(route: choice);
        if (response.failure != null) {
          throw StateError('Route change failed: ${response.failure!.name}');
        }
        await preferences.setRouteMode(choice.name);
      }

      if (forceDirect) await selectRoute(live.RouteChoice.direct);
      if (forceWebVpn) await selectRoute(live.RouteChoice.webVpn);
      const service = NativeMirrorService();
      var accountService = const NativeMirrorService();
      // The harness channel is deliberately loopback-only and does not change
      // the application's production HTTPS or Android network policy.
      final channel = Uri.parse(endpoint);
      if (channel.host != '127.0.0.1' || channel.scheme != 'http') {
        throw StateError('Acceptance channel must be loopback');
      }
      Future<List<int>> exchange(
        String method,
        String path,
        List<int> body,
      ) async {
        final socket = await Socket.connect(
          channel.host,
          channel.port,
          timeout: const Duration(seconds: 10),
        );
        socket.add(
          ascii.encode(
            '$method $path HTTP/1.0\r\nHost: 127.0.0.1\r\nContent-Length: ${body.length}\r\nConnection: close\r\n\r\n',
          ),
        );
        socket.add(body);
        await socket.flush();
        final response = <int>[];
        await for (final chunk in socket.timeout(const Duration(seconds: 15))) {
          response.addAll(chunk);
        }
        socket.destroy();
        final split = response.indexOf(13);
        if (split < 0) {
          throw StateError('Acceptance channel closed without a response');
        }
        final status = ascii.decode(response.sublist(0, split));
        if (!status.contains(method == 'GET' ? ' 200 ' : ' 204 ')) {
          throw StateError('Acceptance channel request failed');
        }
        for (var i = 0; i + 3 < response.length; i++) {
          if (response[i] == 13 &&
              response[i + 1] == 10 &&
              response[i + 2] == 13 &&
              response[i + 3] == 10) {
            return response.sublist(i + 4);
          }
        }
        return [];
      }

      final measurements = <Map<String, dynamic>>[];
      var screenshotReady = false;

      Future<void> publish(String path, List<int> bytes) async {
        await exchange('POST', Uri(path: '/$path').toString(), bytes);
      }

      Future<T?> measure<T>(
        String name,
        Future<T> Function() action,
        Map<String, dynamic> Function(T) summarize,
      ) async {
        final watch = Stopwatch()..start();
        try {
          final result = await tester.runAsync(
            () => action().timeout(const Duration(seconds: 65)),
          );
          if (result == null) throw StateError('No result');
          final summary = summarize(result);
          final record = {
            'name': name,
            'ms': watch.elapsedMilliseconds,
            ...summary,
          };
          measurements.add(record);
          // Only names, counts, known error codes and timing leave the device.
          // ignore: avoid_print
          print('LIVE_AUDIT ${jsonEncode(record)}');
          await tester.runAsync(
            () => publish('report', utf8.encode(jsonEncode(measurements))),
          );
          return result;
        } catch (_) {
          final record = {
            'name': name,
            'ms': watch.elapsedMilliseconds,
            'exception': true,
          };
          measurements.add(record);
          // ignore: avoid_print
          print('LIVE_AUDIT ${jsonEncode(record)}');
          return null;
        }
      }

      Map<String, dynamic> readSummary(live.CgyyLoadResponse result) => {
        'failure': result.failure?.name,
        'shapes': [
          if (result.venues != null) 'venues',
          if (result.day != null) 'day',
          if (result.orders != null) 'orders',
          if (result.order != null) 'order',
          if (result.lockCode != null) 'lockCode',
        ],
      };
      Map<String, dynamic> statsSummary(LibraryStatsRead result) => {
        'failure': result.failure?.name,
        'campuses': result.data?.campuses.length,
        'fromCache': result.data?.fromCache,
      };
      Map<String, dynamic> bykcCatalogSummary(live.BykcCatalogResponse r) => {
        'failure': r.failure?.name,
        'courses': r.data?.courses.length,
        'hasTerm': r.data?.currentTerm != null,
      };
      Map<String, dynamic> bykcChosenSummary(live.BykcChosenResponse r) => {
        'failure': r.failure?.name,
        'records': r.data?.courses?.length,
        'hasTerm': r.data?.term != null,
      };
      Map<String, dynamic> bykcStatisticsSummary(
        live.BykcStatisticsResponse r,
      ) => {'failure': r.failure?.name, 'entries': r.data?.entries.length};
      Map<String, dynamic> graduateSummary(live.GraduateResponse result) => {
        'failure': result.failure?.name,
        'sections': result.data?.sections.length,
        'rows': result.data?.sections.fold<int>(
          0,
          (sum, section) => sum + section.rows.length,
        ),
      };
      Map<String, dynamic> noticesSummary(live.NoticesResponse result) => {
        'failure': result.failure?.name,
        'count': result.data?.length,
      };
      Future<void> capture(String name) async {
        if (!screenshotReady) {
          await binding.convertFlutterSurfaceToImage();
          screenshotReady = true;
        }
        await tester.pump();
        final bytes = await binding.takeScreenshot(name);
        binding.reportData?.remove('screenshots');
        await tester.runAsync(() => publish('screenshot/$name', bytes));
        expect(tester.takeException(), isNull);
      }

      Future<void> ready(String name) async {
        final watch = Stopwatch()..start();
        var stableFrames = 0;
        while (watch.elapsed < const Duration(seconds: 50)) {
          await tester.pump(const Duration(milliseconds: 100));
          final loading = find
              .byWidgetPredicate(
                (widget) =>
                    (widget is CupertinoActivityIndicator &&
                        widget.animating) ||
                    widget is GinkgoLoadingView ||
                    widget is GinkgoActivity,
              )
              .evaluate()
              .isNotEmpty;
          stableFrames = loading ? 0 : stableFrames + 1;
          if (stableFrames >= 5) break;
        }
        measurements.add({
          'name': 'ui-$name',
          'readyMs': watch.elapsedMilliseconds,
          'ready': stableFrames >= 5,
        });
        expect(
          stableFrames,
          greaterThanOrEqualTo(5),
          reason: 'UI load exceeded 50 seconds',
        );
        expect(tester.takeException(), isNull);
      }

      Future<void> page(
        String name,
        Widget child, {
        Brightness brightness = Brightness.light,
        double textScale = 1,
      }) async {
        await tester.pumpWidget(
          KeyedSubtree(
            key: UniqueKey(),
            child: ginkgoApp(
              brightness: brightness,
              home: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(textScale),
                    disableAnimations: textScale > 1,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        );
        await ready(name);
        await capture(name);
        await tester.runAsync(
          () => publish('report', utf8.encode(jsonEncode(measurements))),
        );
      }

      try {
        final credentials = await tester.runAsync(() async {
          return jsonDecode(
            utf8.decode(await exchange('GET', '/credentials', [])),
          ) as Map<String, dynamic>;
        });
        expect(credentials, isNotNull);
        // Exercise the actual login form, rather than substituting a login result.
        live.SessionResponse? session;
        final loginWatch = Stopwatch()..start();
        await tester.pumpWidget(
          ginkgoApp(
            preferences: preferences,
            home: LoginPage(
              service: service,
              onSignedIn: (value) => session = value,
              onDemo: () {},
              challengeGateway: const NativeAuthChallengeGateway(),
            ),
          ),
        );
        await settle(tester, frames: 4);
        await tester.enterText(
          find.byKey(const Key('login-account')),
          credentials!['account'] as String,
        );
        await tester.enterText(
          find.byKey(const Key('login-password')),
          credentials['password'] as String,
        );
        if (rememberForRecovery) {
          await tester.tap(find.byType(CupertinoSwitch));
        }
        credentials.clear();
        await tester.tap(find.byKey(const Key('login-submit')));
        final loginWait = Stopwatch()..start();
        var captchaAnswered = false;
        while (session == null &&
            loginWait.elapsed < const Duration(seconds: 90)) {
          if (find.text('继续使用').evaluate().isNotEmpty) {
            await tester.tap(find.text('继续使用'));
          }
          await tester.pump(const Duration(milliseconds: 100));
          final captchaField = find.byKey(const Key('login-captcha'));
          if (!captchaAnswered && captchaField.evaluate().isNotEmpty) {
            captchaAnswered = true;
            await capture('login-captcha-challenge');
            String? answer;
            final answerWait = Stopwatch()..start();
            while (answer == null &&
                answerWait.elapsed < const Duration(seconds: 75)) {
              try {
                final bytes = await tester.runAsync(
                  () => exchange('GET', '/captcha-answer', []),
                );
                if (bytes != null) {
                  final text = utf8.decode(bytes).trim();
                  if (text.isNotEmpty) answer = text;
                }
              } catch (_) {
                await tester.pump(const Duration(milliseconds: 200));
              }
            }
            if (answer == null) {
              throw StateError('Manual captcha answer was not supplied');
            }
            await tester.enterText(captchaField, answer);
            await tester.tap(find.byKey(const Key('login-submit')));
          }
          final submit = find.byKey(const Key('login-submit'));
          if (session == null &&
              captchaField.evaluate().isEmpty &&
              find.text('继续使用').evaluate().isEmpty &&
              submit.evaluate().isNotEmpty &&
              tester.widget<CupertinoButton>(submit).onPressed != null) {
            // A completed, rejected login already has an actionable UI error.
            // Do not wait for the deadline or silently retry real credentials.
            break;
          }
        }
        String? loginError;
        for (final element
            in find
                .descendant(
                  of: find.byKey(const Key('login-error')),
                  matching: find.byType(Text),
                )
                .evaluate()) {
          final text = element.widget as Text;
          if (text.data?.isNotEmpty == true) loginError = text.data;
        }
        if (session == null) await capture('login-result');
        String? challengeFailure, challengeDecode, expectedRetryFailure;
        if (session == null && !authOnly) {
          try {
            challengeFailure = await tester.runAsync<String?>(() async {
              final response = await challenge.loadLoginChallenge(
                expectedId: null,
                refresh: false,
              );
              try {
                decodeLoginChallenge(response);
                challengeDecode = 'ok';
              } catch (_) {
                challengeDecode = 'invalid';
              }
              if (response.challengeId != null) {
                final expected = await challenge.loadLoginChallenge(
                  expectedId: response.challengeId,
                  refresh: false,
                );
                expectedRetryFailure = expected.failure?.name ?? 'none';
              }
              return response.failure?.name;
            });
          } catch (_) {
            challengeFailure = 'bridgeException';
          }
        }
        measurements.add({
          'name': 'login-form',
          'ms': loginWatch.elapsedMilliseconds,
          'signedIn': session?.state == live.SessionState.signedIn,
          'remembered': session?.remembered,
          // The UI can contain account-specific upstream text. Reports only
          // record its presence; temporary screenshots stay outside the repo.
          'errorShown': loginError?.isNotEmpty == true,
          'challengeFailure': challengeFailure,
          'challengeDecode': challengeDecode,
          'expectedRetryFailure': expectedRetryFailure,
        });
        expect(
          session?.state,
          live.SessionState.signedIn,
          reason: 'Real login must succeed',
        );
        // Remove password controllers immediately after successful login.
        await tester.pumpWidget(ginkgoApp(home: const SizedBox.shrink()));
        await settle(tester, frames: 2);
        if (authOnly) return;
        accountService = NativeMirrorService(expectedAccount: session!.account);

        final dates = await service.dates(
          DateTime.now().toUtc().toIso8601String(),
        );
        final today = dates.today;
        final previous = DateTime.parse(today)
            .subtract(const Duration(days: 1))
            .toIso8601String()
            .split('T')
            .first;
        await measure(
          'today',
          () => service.today(forceRefresh: true),
          (r) => {'failure': r.failure?.name, 'count': r.courses.length},
        );
        final schedule = await measure(
          'schedule',
          () => service.schedule(forceRefresh: true),
          (r) => {
            'failure': r.failure?.name,
            'count': r.courses.length,
            'terms': r.terms.length,
            'weeks': r.weeks.length,
            'exams': r.exams.length,
          },
        );
        if (schedule != null && schedule.weeks.length > 1) {
          final week = schedule.weeks
              .where((week) => week.number != schedule.weekNumber)
              .first;
          await measure(
            'schedule-other-week',
            () => service.schedule(
              termId: schedule.termId,
              week: week.number,
              forceRefresh: true,
            ),
            (r) => {'failure': r.failure?.name, 'count': r.courses.length},
          );
        }
        await measure(
          'grade-terms',
          service.gradeTerms,
          (r) => {'failure': r.failure?.name, 'count': r.terms.length},
        );
        await measure(
          'grades',
          () => service.grades(forceRefresh: true),
          (r) => {'failure': r.failure?.name, 'count': r.courses.length},
        );
        for (var campus = 1; campus <= 3; campus++) {
          await measure(
            'classrooms-$campus',
            () => service.classrooms(
              dto.DemoScope(campus: campus, date: today, forceRefresh: true),
              const dto.ClassroomQuery(
                search: '',
                section: 0,
                minimumFreeSections: 0,
                minimumConsecutiveSections: 0,
                sort: dto.ClassroomSort.name,
              ),
            ),
            (r) => {
              'failure': r.failure?.name,
              'count': r.roomCount,
              'buildings': r.buildingCount,
            },
          );
        }
        await measure(
          'checkin-today',
          () => service.checkin(forceRefresh: true),
          (r) => {'failure': r.failure?.name, 'count': r.courses.length},
        );
        await measure(
          'checkin-history',
          () => service.checkinOnDate(previous, forceRefresh: true),
          (r) => {'failure': r.failure?.name, 'count': r.courses.length},
        );
        final homework = await measure(
          'homework',
          () => service.homework(forceRefresh: true),
          (r) => {'failure': r.failure?.name, 'count': r.items.length},
        );
        if (homework?.items.isNotEmpty == true) {
          await measure(
            'homework-detail',
            () => service.homeworkDetail(
              homework!.items.first.id.replaceFirst('spoc:', ''),
              forceRefresh: true,
            ),
            (r) => {
              'failure': r.failure?.name,
              'hasContent': r.content != null,
              'hasPublished': r.publishedAt != null,
              'hasDue': r.dueAt != null,
              'hasScore': r.score != null,
              'hasSubmitted': r.submittedAt != null,
            },
          );
        }
        await measure(
          'bykc-catalog',
          () => live.loadBykc(forceRefresh: true),
          bykcCatalogSummary,
        );
        await measure(
          'bykc-chosen',
          () => live.loadBykcChosen(forceRefresh: true),
          bykcChosenSummary,
        );
        await measure(
          'bykc-statistics',
          () => live.loadBykcStatistics(forceRefresh: true),
          bykcStatisticsSummary,
        );
        await measure(
          'graduate-status',
          () => live.loadGraduatePart(report: false, forceRefresh: true),
          graduateSummary,
        );
        await measure(
          'graduate-report',
          () => live.loadGraduatePart(report: true, forceRefresh: true),
          graduateSummary,
        );
        await measure(
          'library-public',
          () => service.libraryStats(forceRefresh: true),
          statsSummary,
        );
        final venues = await measure(
          'library-venues',
          () => service.libraryVenues(forceRefresh: true),
          (r) => {'failure': r.failure?.name, 'count': r.venues.length},
        );
        await measure(
          'library-bookings',
          () => service.libraryBookings(forceRefresh: true),
          (r) => {'failure': r.failure?.name, 'count': r.bookings.length},
        );
        final history = await measure(
          'library-history',
          () => service.libraryHistory(1, forceRefresh: true),
          (r) => {
            'failure': r.failure?.name,
            'count': r.bookings.length,
            'hasNext': r.hasNext,
          },
        );
        if (history?.hasNext == true) {
          await measure(
            'library-history-next',
            () => service.libraryHistory(2, forceRefresh: true),
            (r) => {
              'failure': r.failure?.name,
              'count': r.bookings.length,
              'hasNext': r.hasNext,
            },
          );
        }
        dto.LibraryVenue? visualVenue;
        dto.LibraryArea? visualArea;
        dto.LibrarySlot? visualSlot;
        dto.LibrarySeat? visualSeat;
        if (venues?.venues.isNotEmpty == true) {
          visualVenue = venues!.venues.first;
          final areas = await measure(
            'library-areas',
            () => service.libraryAreas(visualVenue!.id),
            (r) => {'failure': r.failure?.name, 'count': r.areas.length},
          );
          if (areas?.areas.isNotEmpty == true) {
            final area =
                areas!.areas.where((a) => a.free > 0).firstOrNull ??
                areas.areas.first;
            visualArea = area;
            final slots = await measure(
              'library-slots',
              () => service.librarySlots(area.id),
              (r) => {'failure': r.failure?.name, 'count': r.slots.length},
            );
            if (slots?.slots.isNotEmpty == true) {
              visualSlot = slots!.slots.first;
              final seats = await measure(
                'library-seats',
                () => service.librarySeats(
                  areaId: area.id,
                  slot: slots.slots.first,
                ),
                (r) => {'failure': r.failure?.name, 'count': r.seats.length},
              );
              visualSeat = seats?.seats.where((s) => s.available).firstOrNull;
            }
          }
        }
        await measure(
          'notices',
          () => live.loadNotices(forceRefresh: true),
          noticesSummary,
        );
        final sites = await measure(
          'cgyy-venues',
          () => live.loadCgyy(
            kind: 'venues',
            siteId: 0,
            date: today,
            forceRefresh: true,
          ),
          readSummary,
        );
        if (sites?.venues != null && sites!.venues!.isNotEmpty) {
          await measure(
            'cgyy-day',
            () => live.loadCgyy(
              kind: 'day',
              siteId: sites.venues!.first.id,
              date: today,
              forceRefresh: true,
            ),
            readSummary,
          );
        }
        await measure(
          'cgyy-orders',
          () => live.loadCgyy(
            kind: 'orders',
            siteId: 0,
            date: today,
            forceRefresh: true,
          ),
          readSummary,
        );
        const maintenance = NativeMaintenanceService();
        await measure(
          'diagnostic-bridge',
          maintenance.checkBridge,
          (r) => {'passed': r},
        );
        await measure(
          'diagnostic-storage',
          maintenance.checkStorage,
          (r) => {'passed': r},
        );
        await measure(
          'diagnostic-vault',
          maintenance.checkVault,
          (r) => {'passed': r},
        );
        await measure(
          'update',
          () => maintenance.checkUpdate('0.1.0-alpha.2'),
          (r) => {'latest': r.latest, 'apkAvailable': r.packageAvailable},
        );
        await measure(
          'schedule-cache',
          service.schedule,
          (r) => {'failure': r.failure?.name, 'count': r.courses.length},
        );
        await measure(
          'homework-cache',
          service.homework,
          (r) => {'failure': r.failure?.name, 'count': r.items.length},
        );
        await measure(
          'graduate-report-cache',
          () => live.loadGraduatePart(report: true, forceRefresh: false),
          graduateSummary,
        );
        await measure(
          'graduate-credit-map',
          () => accountService.graduateCreditMap(forceRefresh: true),
          (r) => {'issue': r.issue?.kind.name, 'nodes': r.data?.nodes.length},
        );
        await measure(
          'campus-card',
          service.campusCardBalance,
          (r) => {
            'failure': r.failure?.name,
            'hasBalance': r.balanceMinor != null,
          },
        );
        await measure(
          'career-events',
          () => service.careerEvents(
            month: today.substring(0, 7),
            forceRefresh: true,
          ),
          (r) => {'failure': r.failure?.name, 'count': r.data?.events.length},
        );
        await measure(
          'campus-activities',
          () => service.campusActivities(page: 1, forceRefresh: true),
          (r) => {
            'failure': r.failure?.name,
            'count': r.data?.activities.length,
          },
        );
        await measure(
          'shuttle',
          service.shuttleTimetable,
          (r) => {'failure': r.failure?.name, 'count': r.data?.tables.length},
        );
        final books = await measure(
          'library-books',
          () => service.libraryBooks(query: '数据结构', page: 1),
          (r) => {'failure': r.failure?.name, 'count': r.data?.items.length},
        );
        if (books?.data?.items.isNotEmpty == true) {
          await measure(
            'library-holdings',
            () => service.libraryHoldings(books!.data!.items.first.bibId),
            (r) => {'failure': r.failure?.name, 'count': r.data?.length},
          );
        }
        await measure(
          'library-loans',
          () => service.libraryLoans(),
          (r) => {'failure': r.failure?.name, 'count': r.data?.items.length},
        );
        final learning = await measure(
          'learning-courses',
          () => accountService.learningCourses(forceRefresh: true),
          (r) => {'failure': r.failure?.name, 'count': r.data.length},
        );
        if (learning?.data.isNotEmpty == true) {
          final course = learning!.data.first.id;
          final announcements = await measure(
            'learning-announcements',
            () =>
                accountService.courseAnnouncements(course, forceRefresh: true),
            (r) => {'failure': r.failure?.name, 'count': r.data.length},
          );
          if (announcements?.data.isNotEmpty == true) {
            await measure(
              'learning-announcement-detail',
              () => accountService.courseAnnouncementDetail(
                course,
                announcements!.data.first.id,
              ),
              (r) => {
                'hasContent': r.content != null,
                'attachments': r.attachments.length,
              },
            );
          }
          await measure(
            'learning-resources',
            () => accountService.courseResources(course, forceRefresh: true),
            (r) => {'failure': r.failure?.name, 'count': r.data.items.length},
          );
          await measure(
            'learning-assessments',
            () => accountService.courseAssessments(course, forceRefresh: true),
            (r) => {'failure': r.failure?.name, 'count': r.data.length},
          );
        }

        // Real-data pages, including independent tabs and navigation, are rendered
        // on the Android engine. Images go only to the private temporary server.
        await page(
          'today',
          TodayPage(service: service, fileActions: platformActions),
        );
        await page('schedule', const SchedulePage(service: service));
        await page('grades', const GradesPage(service: service));
        await page('checkin', const CheckInPage(service: service));
        await page(
          'checkin-history',
          const CheckInPage(service: service, history: true),
        );
        await page(
          'homework',
          HomeworkPage(service: service, fileActions: platformActions),
        );
        if (homework?.items.isNotEmpty == true) {
          // The page collapses confirmed teaching-assistant courses by
          // default, so the first read item may have no rendered row; pick the
          // first item the list actually shows instead of aborting the phase.
          final item = homework!.items.firstWhere(
            (candidate) => find
                .byKey(Key('homework-${candidate.id}'))
                .evaluate()
                .isNotEmpty,
            orElse: () => homework.items.first,
          );
          final row = find.byKey(Key('homework-${item.id}'));
          await show(tester, row, scrollKey: 'homework-scroll');
          await tester.tap(row);
          await ready('homework-detail');
          await capture('homework-detail');
          await tester.tap(find.byType(CupertinoNavigationBarBackButton).first);
          await ready('homework-return');
        }
        await page('bykc', const BykcPage(service: service));
        await tester.tap(find.text('已选课程'));
        await ready('bykc-chosen');
        await capture('bykc-chosen');
        await tester.tap(find.text('完成统计'));
        await ready('bykc-statistics');
        await capture('bykc-statistics');
        await page('graduate', const GraduatePage(service: service));
        await tester.tap(find.text('课程'));
        await ready('graduate-courses');
        await capture('graduate-courses');
        await tester.tap(find.text('学籍'));
        await ready('graduate-profile');
        await capture('graduate-profile');
        await page(
          'graduate-credit-map',
          GraduatePage(
            service: service,
            creditMapGateway: accountService,
            initialView: GraduateView.credits,
          ),
        );
        await page('library', const LibraryPage(service: service));
        if (visualVenue != null && visualArea != null && visualSlot != null) {
          await tester.tap(find.byKey(const Key('library-find-seats')));
          await ready('library-venues');
          await capture('library-venues');
          final venueRow = find.byKey(Key('library-venue-${visualVenue.id}'));
          await show(tester, venueRow, scrollKey: 'library-venues-scroll');
          await tester.tap(venueRow);
          await ready('library-areas');
          await capture('library-areas');
          final areaRow = find.byKey(Key('library-area-${visualArea.id}'));
          await show(tester, areaRow, scrollKey: 'library-areas-scroll');
          await tester.tap(areaRow);
          await ready('library-slots');
          await capture('library-slots');
          final slotRow = find.byKey(Key('library-slot-${visualSlot.id}'));
          await show(tester, slotRow, scrollKey: 'library-slots-scroll');
          await tester.tap(slotRow);
          await ready('library-seats');
          await capture('library-seats');
          if (visualSeat != null) {
            final reserve = find.byKey(Key('library-reserve-${visualSeat.id}'));
            await show(tester, reserve, scrollKey: 'library-seats-scroll');
            await tester.tap(reserve);
            await settle(tester, frames: 5);
            expect(find.text('确认预约？'), findsOneWidget);
            await capture('library-confirmation');
            // Only dismiss the confirmation. Never submit an upstream booking.
            await tester.tap(
              find
                  .descendant(
                    of: find.byType(CupertinoAlertDialog),
                    matching: find.byWidgetPredicate(
                      (widget) =>
                          widget is CupertinoDialogAction &&
                          !widget.isDefaultAction,
                    ),
                  )
                  .first,
            );
            await settle(tester, frames: 5);
            expect(find.text('确认预约？'), findsNothing);
          }
        }
        await page(
          'library-history',
          const LibraryHistoryPage(service: service),
        );
        await page('library-public', const LibraryStatsPage(service: service));
        await page('library-books', LibraryBooksPage(service: service));
        await tester.enterText(
          find.byKey(const Key('library-books-query')),
          '数据结构',
        );
        await tester.tap(find.byKey(const Key('library-books-submit')));
        await ready('library-books-results');
        await capture('library-books-results');
        if (books?.data?.items.isNotEmpty == true) {
          final hit = books!.data!.items.first;
          await tester.tap(find.byKey(Key('library-book-0-${hit.bibId}')));
          await ready('library-holdings');
          await capture('library-holdings');
        }
        await page('library-loans', LibraryLoansPage(gateway: service));
        await tester.tap(find.byKey(const Key('library-loans-first-read')));
        await ready('library-loans-results');
        await capture('library-loans-results');
        await page(
          'learning',
          LearningPage(service: accountService, fileActions: platformActions),
        );
        if (learning?.data.isNotEmpty == true) {
          await tester.tap(
            find.byKey(ValueKey('learning-course-${learning!.data.first.id}')),
          );
          await ready('learning-course');
          await capture('learning-course');
          await tester.tap(find.text('公告'));
          await ready('learning-announcements');
          await capture('learning-announcements');
          await tester.tap(find.text('测验'));
          await ready('learning-assessments');
          await capture('learning-assessments');
        }
        await page('rules', const RulesPage(service: service));
        await page('campus-card', const CampusCardPage(gateway: service));
        await tester.tap(find.byKey(const Key('campus-card-read')));
        await ready('campus-card-results');
        await capture('campus-card-results');
        expect(find.text('¥ ••••'), findsOneWidget);
        await page('career-events', CareerEventsPage(service: service));
        await page('campus-activities', CampusActivitiesPage(service: service));
        await page('shuttle', ShuttlePage(service: service));
        await page('classroom', const ClassroomPage(service: service));
        await tap(tester, '查询空教室', scrollKey: 'classroom-scroll');
        await capture('classroom-results');
        await page('notices', const NoticesPage(service: service));
        await page(
          'cgyy',
          const CgyyPage(service: service, bookingGateway: service),
        );
        final siteRows = find.text('我的预约记录');
        if (siteRows.evaluate().isNotEmpty) {
          await tester.tap(siteRows);
          await ready('cgyy-orders');
          await capture('cgyy-orders');
        }
        await page(
          'tasks',
          const TasksPage(fileActions: platformActions, service: service),
        );
        final taskDirectory = await tester.runAsync(
          () => Directory.systemTemp.createTemp('ginkgo-acceptance-tasks'),
        );
        try {
          await page(
            'tasks-empty',
            TasksPage(
              fileActions: platformActions,
              service: service,
              storageRoot: taskDirectory!.path,
            ),
          );
          Finder taskControl(String prefix) => find.byWidgetPredicate(
            (widget) =>
                widget.key is ValueKey<String> &&
                (widget.key! as ValueKey<String>).value.startsWith(prefix),
          );
          Future<void> tapTask(Finder finder) async {
            await show(tester, finder, scrollKey: 'tasks-scroll');
            await tester.tap(finder);
            await settle(tester);
          }

          await tapTask(find.bySemanticsLabel('新增待办'));
          await tester.enterText(
            find.byKey(const Key('task-title')),
            '设备验收临时待办',
          );
          await tapTask(find.byKey(const Key('task-save')));
          expect(find.text('设备验收临时待办'), findsOneWidget);
          await tapTask(taskControl('task-more-'));
          await tapTask(taskControl('task-edit-'));
          await tester.enterText(
            find.byKey(const Key('task-title')),
            '设备验收临时待办已编辑',
          );
          await tapTask(find.byKey(const Key('task-save')));
          await tapTask(taskControl('task-toggle-'));
          expect(find.text('已完成（1）'), findsOneWidget);
          await capture('tasks-completed');
          await tapTask(find.byKey(const Key('tasks-completed-toggle')));
          await tapTask(taskControl('task-more-'));
          await tapTask(taskControl('task-delete-'));
          await tapTask(find.widgetWithText(CupertinoDialogAction, '删除'));
          expect(find.text('暂无待办'), findsOneWidget);
        } finally {
          await tester.pumpWidget(ginkgoApp(home: const SizedBox.shrink()));
          await tester.runAsync(() async {
            if (taskDirectory != null) {
              await taskDirectory.delete(recursive: true);
            }
          });
        }
        await page(
          'settings',
          SettingsPage(
            maintenance: platformActions.maintenance,
            service: service,
            onSignOut: () async {},
          ),
        );
        // Complete end-to-end shell acceptance without exposing an account name.
        await tester.pumpWidget(const GinkgoApp(service: service));
        await settle(tester);
        await capture('workspace');
        for (final tab in ['今天', '课表', '作业', '图书馆', '更多']) {
          await tapTab(tester, tab);
          await capture('tab-${['今天', '课表', '作业', '图书馆', '更多'].indexOf(tab)}');
        }
        await page(
          'library-dark-large',
          const LibraryPage(service: service),
          brightness: Brightness.dark,
          textScale: 1.8,
        );
        await page(
          'homework-dark-large',
          HomeworkPage(service: service, fileActions: platformActions),
          brightness: Brightness.dark,
          textScale: 1.8,
        );
        await page(
          'bykc-dark-large',
          const BykcPage(service: service),
          brightness: Brightness.dark,
          textScale: 1.8,
        );
        await tester.pumpWidget(
          ginkgoApp(
            brightness: Brightness.dark,
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(1.8),
                  disableAnimations: true,
                ),
                child: const GraduatePage(service: service),
              ),
            ),
          ),
        );
        await settle(tester);
        await capture('graduate-dark-large');
        await tester.pumpWidget(
          ginkgoApp(
            brightness: Brightness.dark,
            home: const CheckInPage(service: service),
          ),
        );
        await settle(tester);
        await capture('checkin-dark');
        expect(measurements.where((r) => r['exception'] == true), isEmpty);
        expect(measurements.where((r) => r['failure'] != null), isEmpty);
      } finally {
        await tester.pumpWidget(ginkgoApp(home: const SizedBox.shrink()));
        await settle(tester, frames: 2);
        await tester.runAsync(() async {
          final result = await service.signOut();
          expect(result.state, live.SessionState.signedOut);
          final restored = await service.restoreSession();
          expect(restored.state, live.SessionState.signedOut);
          expect(restored.remembered, isFalse);
          binding.reportData?.remove('screenshots');
          measurements.add({
            'name': 'signout',
            'signedOut': result.state == live.SessionState.signedOut,
          });
          await publish('report', utf8.encode(jsonEncode(measurements)));
        });
      }
    },
    skip: !enabled,
    timeout: const Timeout(Duration(minutes: 18)),
  );
}
