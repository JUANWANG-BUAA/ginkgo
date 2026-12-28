import 'package:ginkgo_mirror/application/maintenance.dart';

/// In-memory port for the HTTP client tests. Rust tests cover the real verifier.
class UpdatePolicyFake implements UpdatePolicy {
  const UpdatePolicyFake();
  @override
  Future<bool> verify(UpdateArtifact asset) async =>
      asset.signature == 'fixture';
  @override
  Future<int?> resume(
    int size,
    int offset,
    int status,
    int length,
    String? range,
  ) async {
    if (status == 200 && range == null && (length == -1 || length == size)) {
      return 0;
    }
    if (status == 206 &&
        range == 'bytes $offset-${size - 1}/$size' &&
        (length == -1 || length == size - offset)) {
      return offset;
    }
    return null;
  }
}
