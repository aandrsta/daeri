import 'package:sqflite_common_ffi/sqflite_ffi.dart';

bool _testDbInitialized = false;

/// Initializes sqflite FFI strictly inside unit tests on host machines.
void initTestDatabase() {
  if (_testDbInitialized) return;
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  _testDbInitialized = true;
}
