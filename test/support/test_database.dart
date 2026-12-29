import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:limbo/core/database/app_database.dart';

/// An empty in-memory database that closes when the test ends.
AppDatabase createTestDatabase() {
  final database = AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      // Otherwise widget tests end with a pending timer.
      closeStreamsSynchronously: true,
    ),
  );
  // Not awaited: after a failed widget test the screen still listens to the
  // database, and closing would wait for it forever.
  addTearDown(() => unawaited(database.close()));
  return database;
}
