import 'dart:convert';

import 'package:path_provider/path_provider.dart';

import '../application/bykc.dart';
import '../application/cgyy_commands.dart';
import '../application/cgyy_models.dart';
import '../application/mirror_service.dart';
import '../application/service_health.dart';
import '../src/rust/api/live/bykc.dart' as live;
import '../src/rust/api/live/cgyy.dart' as live;
import 'bykc_decode.dart';
import 'cgyy_decode.dart';
import 'native_command.dart';

/// BYKC course reads and CGYY seminar-room reads & confirmed bookings.
mixin NativeCgyyBykc {
  String? get expectedAccount;

  Future<BykcPartRead> bykcPart(BykcPart part, {bool forceRefresh = false}) =>
      ServiceHealthTracker.shared.observe(
        ServiceEndpointId.bykc,
        () async => switch (part) {
          BykcPart.catalog => decodeBykcCatalog(
            await boundedNativeRead(
              () => live.loadBykc(forceRefresh: forceRefresh),
            ),
          ),
          BykcPart.chosen => decodeBykcChosen(
            await boundedNativeRead(
              () => live.loadBykcChosen(forceRefresh: forceRefresh),
            ),
          ),
          BykcPart.statistics => decodeBykcStatistics(
            await boundedNativeRead(
              () => live.loadBykcStatistics(forceRefresh: forceRefresh),
            ),
          ),
        },
        failureOf: (r) => r.failure,
        staleOf: (r) =>
            r.failure != null &&
            switch (r) {
              BykcCatalogRead(:final data) => data != null,
              BykcChosenRead(:final data) => data != null,
              BykcStatisticsRead(:final data) => data != null,
            },
      );

  Future<CgyyLoadRead> cgyy({
    required String kind,
    required int siteId,
    required String date,
    required bool forceRefresh,
  }) => ServiceHealthTracker.shared.observe(
    ServiceEndpointId.cgyy,
    () async => decodeCgyyLoad(
      await boundedNativeRead(
        () => live.loadCgyy(
          kind: kind,
          siteId: siteId,
          date: date,
          forceRefresh: forceRefresh,
        ),
      ),
    ),
    failureOf: (r) => r.failure,
    staleOf: (r) =>
        r.failure != null &&
        (r.sites != null ||
            r.day != null ||
            r.orders != null ||
            r.order != null ||
            r.lockCode != null),
  );

  Future<CgyyActionResult> executeCgyy(CgyyCommand command) async {
    if (expectedAccount?.isNotEmpty != true) {
      throw StateError('CGYY requires an account-bound workspace');
    }
    final root = await getApplicationSupportDirectory();
    final r = await boundedNativeWrite(
      () => live.executeCgyy(
        command: jsonEncode({
          ...command.toPayload(),
          'storage_root': root.path,
          'expected_account': expectedAccount,
        }),
      ),
    );
    if (r.failure != null || r.data == null) {
      throw StateError('CGYY write failed; the pending marker survives');
    }
    return decodeCgyyAction(r);
  }
}
