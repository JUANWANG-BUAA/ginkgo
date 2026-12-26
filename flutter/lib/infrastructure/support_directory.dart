import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<Directory>? _resolving;

/// The display settings and offline hint start together. Share the platform
/// lookup (which can create the directory), never any caller's file contents.
/// Later requests retry after errors and recheck the directory after success.
Future<Directory> resolveSupportDirectory() =>
    _resolving ??= getApplicationSupportDirectory().whenComplete(() {
      _resolving = null;
    });
