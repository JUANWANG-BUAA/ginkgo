/// A reservation is created before a school write. Its presence, even when
/// empty, means the process may have died without seeing the response.
enum DeleteModule { bhpan, cloudPrint }

abstract interface class DeleteJournal {
  String get scope;
  String keyFor(String id);
  Future<Set<String>> recover();
  Future<bool> reserve(String key);
  Future<void> release(String key);
}

/// Only account-bound production adapters provide durable recovery.
abstract interface class DeleteJournalSource {
  DeleteJournal? deleteJournal(DeleteModule module);
}
