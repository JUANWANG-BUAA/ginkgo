/// Account-isolated local JSON storage port for client-only preferences,
/// custom schedule entries, grade calculation presets, and grade baselines.
/// Never stores credentials, cookies, tokens, or raw school payloads.
abstract interface class LocalFeatureStore {
  Future<String?> read(String account, String namespace);

  Future<void> write(String account, String namespace, String content);

  Future<void> delete(String account, String namespace);
}

/// Pure in-memory [LocalFeatureStore] for tests and offline demo sessions.
class MemoryLocalFeatureStore implements LocalFeatureStore {
  final Map<String, String> _entries = {};

  String _key(String account, String namespace) => '$namespace::$account';

  @override
  Future<String?> read(String account, String namespace) async =>
      _entries[_key(account, namespace)];

  @override
  Future<void> write(String account, String namespace, String content) async {
    _entries[_key(account, namespace)] = content;
  }

  @override
  Future<void> delete(String account, String namespace) async {
    _entries.remove(_key(account, namespace));
  }
}
