import 'package:path_provider/path_provider.dart';

import '../application/campus_activities.dart';
import '../application/delete_journal.dart';
import '../application/contracts.dart';
import '../application/homework_files.dart';
import '../application/mirror_service.dart';
import '../application/saved_credential.dart';
import '../application/session_memory_cache.dart';
import '../src/rust/api/live.dart' as live;
import '../src/rust/api/mirror.dart' as rust;
import 'file_delete_journal.dart';
import 'learning_snapshot_store.dart';
import 'local_feature_file_store.dart';
import 'native_academic.dart';
import 'native_auth_challenge.dart';
import 'native_bhpan.dart';
import 'native_campus_activities.dart';
import 'native_campus_info.dart';
import 'native_career.dart';
import 'native_cgyy_bykc.dart';
import 'native_cloud_print.dart';
import 'native_command.dart';
import 'native_evaluation.dart';
import 'native_finance.dart';
import 'native_exercise.dart';
import 'native_graduate.dart';
import 'native_homework_files.dart';
import 'native_learning.dart';
import 'native_library.dart';
import 'native_library_loans.dart';
import 'native_network_account.dart';
import 'native_reminder_planning.dart';
import 'native_saved_credential.dart';
import 'native_upload_buffer.dart';
import 'offline_cache_store.dart';
import 'widget_sync.dart';

/// Live FRB adapter assembled from focused per-domain native mixins.
/// Keeps session lifecycle, route switching, and account-isolated cache cleanup
/// in one place while delegating each school domain to its dedicated mixin.
final class NativeMirrorService
    with
        NativeUploadBuffers,
        NativeAcademic,
        NativeCgyyBykc,
        NativeGraduate,
        NativeCampusInfo,
        NativeLearning,
        NativeHomeworkFiles,
        NativeSavedCredential,
        NativeCareer,
        NativeCampusActivities,
        NativeReminderPlanning,
        NativeLibrary,
        NativeLibraryLoans,
        NativeCloudPrint,
        NativeBhpan,
        NativeFinance,
        NativeExercise,
        NativeNetworkAccount,
        NativeEvaluation,
        NativeLearningSnapshots,
        NativeGatewayVerification
    implements
        MirrorService,
        DeleteJournalSource,
        VerifiedRouteGateway,
        SavedCredentialGateway,
        CgyyBookingGateway,
        CampusCardGateway,
        StudentServiceLinksGateway,
        HomeworkFilesGateway,
        CareerEventsGateway,
        CampusActivitiesGateway,
        GraduateCreditMapGateway,
        DiscardableCacheOwner {
  const NativeMirrorService({
    this.expectedAccount,
    this.offlineFastPath = false,
  });

  @override
  Future<void> releaseCachedData() =>
      OfflineCacheStore.shared.releaseCachedData();

  @override
  final String? expectedAccount;

  @override
  final bool offlineFastPath;

  @override
  DeleteJournal? deleteJournal(DeleteModule module) {
    final owner = expectedAccount;
    if (owner == null || owner.trim().isEmpty) return null;
    return FileDeleteJournal(
      account: owner,
      module: module,
      supportDirectory: getApplicationSupportDirectory,
    );
  }

  @override
  bool get isDemo => false;

  @override
  Future<RouteChoice?> lastVerifiedRoute() =>
      boundedNativeRead(live.lastVerifiedRoute);

  @override
  Future<FailureCode?> switchVerifiedRoute(RouteChoice route) {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      return Future.value(FailureCode.sessionExpired);
    }
    return boundedNativeWrite(
      () => live.switchVerifiedRoute(expectedAccount: owner, route: route),
    );
  }

  @override
  Future<bool> verifyBridgeContract() async {
    final result = await boundedNativeRead(() => rust.loadDemoSchedule());
    return result.failure == null && result.courses.isNotEmpty;
  }

  @override
  Future<SessionResponse> restoreSession() =>
      boundedNativeWrite(() => live.restoreSession());

  @override
  Future<SessionResponse> login({
    required String account,
    required String password,
    String? captcha,
    required bool remember,
  }) => boundedNativeWrite(
    () => live.login(
      account: account,
      password: password,
      captcha: captcha,
      remember: remember,
    ),
  );

  @override
  Future<SessionResponse> signOut() async {
    clearInFlightNativeReads();
    SessionMemoryCache.shared.clearAll();
    try {
      // One failed optional store must not skip unrelated local cleanup.
      await Future.wait([
        learningSnapshots.clear(),
        OfflineCacheStore.shared.clearSessionHint(),
        OfflineCacheStore.shared.clearAccount(expectedAccount),
        clearScheduleWidget(),
        if (expectedAccount != null && expectedAccount!.isNotEmpty)
          LocalFeatureFileStore.shared.clearGradeIndicators(expectedAccount!),
      ]);
    } catch (_) {
      /* Storage is fail-closed; authentication must still be revoked. */
    }
    return boundedNativeWrite(() => live.signOut());
  }

  @override
  Future<SessionResponse> setRoute(RouteChoice route) async {
    clearInFlightNativeReads();
    SessionMemoryCache.shared.clearAll();
    try {
      await learningSnapshots.clear();
    } catch (_) {
      /* Never block route setup or startup restore on optional snapshot IO. */
    }
    return boundedNativeWrite(() => live.setRoute(route: route));
  }

  @override
  Future<bool> clearCache() async {
    clearInFlightNativeReads();
    SessionMemoryCache.shared.clearAll();
    await Future.wait([
      learningSnapshots.clear(),
      OfflineCacheStore.shared.clearAccount(expectedAccount),
      clearScheduleWidget(),
    ]);
    return boundedNativeRead(() => live.clearCache());
  }
}
