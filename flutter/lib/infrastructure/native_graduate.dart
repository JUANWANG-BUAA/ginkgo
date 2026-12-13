import '../application/graduate.dart';
import '../application/graduate_credit_map.dart';
import '../application/service_health.dart';
import '../src/rust/api/live/graduate.dart' as live;
import 'graduate_credit_map_payload.dart';
import 'graduate_decode.dart';
import 'native_command.dart';

/// Graduate academic portal reads (training report, courses, profile, credit map).
mixin NativeGraduate {
  String? get expectedAccount;

  Future<GraduateRead> graduatePart({
    required bool report,
    required bool forceRefresh,
  }) => ServiceHealthTracker.shared.observe(
    ServiceEndpointId.graduate,
    () async => decodeGraduate(
      await boundedNativeRead(
        () => live.loadGraduatePart(report: report, forceRefresh: forceRefresh),
      ),
    ),
    failureOf: (r) => r.failure,
    staleOf: (r) => r.failure != null && r.data != null,
  );

  Future<GraduateCreditMapRead> graduateCreditMap({
    bool forceRefresh = false,
  }) async {
    final owner = expectedAccount;
    if (owner == null || owner.isEmpty) {
      throw StateError('账号未绑定');
    }
    return decodeGraduateCreditMapRead(
      await ServiceHealthTracker.shared.observe(
        ServiceEndpointId.graduate,
        () => boundedNativeRead(
          () => live.loadGraduateCreditMap(
            expectedAccount: owner,
            forceRefresh: forceRefresh,
          ),
        ),
        failureOf: (r) => r.failure,
        staleOf: (r) => r.failure != null && r.data != null,
      ),
    );
  }
}
