import 'package:drift/drift.dart';

import '../time/local_date.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Projects,
    Tasks,
    FocusSessions,
    FocusIntervals,
    HandoffNotes,
    Reminders,
    Settings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// After changing a table: raise this, add a step to [migration] and export
  /// the schema. See "Changing the database" in the README.
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await into(settings).insert(const SettingsCompanion());
    },
    // In a transaction, so that a crash cannot leave a half-changed database.
    onUpgrade: (m, from, to) => transaction(() async {
      if (from < 2) await _addParallelSessions(m);
    }),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Version 1 allowed one session at a time and saved only its total time.
  /// Its sessions never overlapped, so one stretch for each of them keeps all
  /// totals the same.
  Future<void> _addParallelSessions(Migrator m) async {
    await customStatement('DROP INDEX one_active_session');
    await m.create(oneOpenSessionPerTask);
    await m.create(focusIntervals);
    await m.addColumn(projects, projects.openOnStart);
    await customStatement('''
      INSERT INTO focus_intervals (id, session_id, started_at, ended_at)
      SELECT id, id, started_at,
        strftime('%Y-%m-%dT%H:%M:%fZ', started_at,
          '+' || accumulated_seconds || ' seconds')
      FROM focus_sessions WHERE accumulated_seconds > 0
    ''');
  }
}
