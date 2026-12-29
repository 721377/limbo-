import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/tables.dart';
import '../../../core/time/local_date.dart';

final settingsRepositoryProvider = Provider(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

final settingsProvider = StreamProvider<AppSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(),
);

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  Stream<AppSettings> watch() => _db.select(_db.settings).watchSingle();

  Future<AppSettings> get() => _db.select(_db.settings).getSingle();

  Future<void> setLastReviewDate(LocalDate date) => _db
      .update(_db.settings)
      .write(SettingsCompanion(lastReviewDate: Value(date)));

  Future<void> setTheme(ThemePreference theme) =>
      _db.update(_db.settings).write(SettingsCompanion(theme: Value(theme)));
}
