import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

bool _dbPlatformInitialized = false;

/// Initializes the FFI SQLite factory on desktop platforms (Windows/macOS/Linux).
/// Safe to call multiple times; no-op on mobile and web.
void initDatabaseForPlatform() {
  if (_dbPlatformInitialized || kIsWeb) return;
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  _dbPlatformInitialized = true;
}
