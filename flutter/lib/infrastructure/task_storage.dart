import 'package:ginkgo_mirror/infrastructure/support_directory.dart';

/// Platform-specific location for the Rust local task store.
Future<String> localTasksStorageRoot() async =>
    '${(await resolveSupportDirectory()).path}/tasks';
