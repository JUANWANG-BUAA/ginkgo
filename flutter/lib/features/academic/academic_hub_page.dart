import 'package:flutter/cupertino.dart';

import 'package:ginkgo_mirror/application/graduate_credit_map.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/features/graduate/graduate_page.dart';
import 'package:ginkgo_mirror/features/undergraduate/undergraduate_page.dart';

/// Academic portal role inferred from the signed-in BUAA student ID.
enum AcademicIdentity { undergraduate, graduate }

final _graduateAccountIdPattern = RegExp(r'^(SY|ZY|BY|LS|SZ|BZ)\d');
final _undergraduateAccountIdPattern = RegExp(r'^\d{7,10}$');

/// Infers whether [accountId] belongs to a BUAA graduate or undergraduate
/// account. BUAA graduate IDs carry prefixes such as `SY` / `ZY` / `BY` /
/// `LS` / `SZ` / `BZ`, while undergraduate IDs are 7–10 digit numbers.
AcademicIdentity resolveAcademicIdentity(String? accountId) {
  final normalized = accountId?.trim().toUpperCase() ?? '';
  if (_graduateAccountIdPattern.hasMatch(normalized)) {
    return AcademicIdentity.graduate;
  }
  if (_undergraduateAccountIdPattern.hasMatch(normalized)) {
    return AcademicIdentity.undergraduate;
  }
  return AcademicIdentity.graduate;
}

/// Unified Academic Center destination (`教务`). Automatically opens the
/// graduate or undergraduate experience matching the signed-in student ID,
/// avoiding exposing an inapplicable portal in the main menu.
class AcademicHubPage extends StatelessWidget {
  const AcademicHubPage({
    super.key,
    required this.service,
    this.creditMapGateway,
    this.accountId,
    this.onOpenFeature,
  });

  final AcademicPortalGateway service;
  final GraduateCreditMapGateway? creditMapGateway;
  final String? accountId;
  final ValueChanged<String>? onOpenFeature;

  @override
  Widget build(BuildContext context) {
    final role = resolveAcademicIdentity(accountId);
    if (role == AcademicIdentity.undergraduate) {
      return UndergraduatePage(service: service, onOpenFeature: onOpenFeature);
    }
    return GraduatePage(
      service: service,
      creditMapGateway: creditMapGateway,
      onOpenFeature: onOpenFeature,
    );
  }
}
