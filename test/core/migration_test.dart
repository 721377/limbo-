import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:limbo/core/database/app_database.dart';

/// Opens a database that an older version of the app created and filled with
/// [data]. Opening it runs the migration.
AppDatabase openOldDatabase(int version, {required String data}) {
  final file = File('drift_schemas/drift_schema_v$version.json');
  final schema = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final database = AppDatabase(
    NativeDatabase.memory(
      setup: (raw) {
        for (final entity in schema['fixed_sql'] as List) {
          for (final statement in (entity as Map)['sql'] as List) {
            raw.execute((statement as Map)['sql'] as String);
          }
        }
        raw
          ..execute(data)
          ..userVersion = version;
      },
    ),
  );
  addTearDown(database.close);
  return database;
}

void main() {
  test('version 2 keeps the data and the focus time of version 1', () async {
    final db = openOldDatabase(
      1,
      data: '''
        INSERT INTO projects
          (id, name, tag, color, status, created_at, last_activity_at)
        VALUES ('p', 'Cash', 'cash', 1, 'active',
          '2026-12-01T08:00:00.000Z', '2026-12-17T09:00:00.000Z');
        INSERT INTO tasks (id, project_id, title, status, created_at) VALUES
          ('a', 'p', 'A', 'open', '2026-12-01T08:00:00.000Z'),
          ('b', NULL, 'B', 'open', '2026-12-01T08:00:00.000Z');
        INSERT INTO focus_sessions (id, task_id, planned_minutes, started_at,
          ended_at, accumulated_seconds, running_since, outcome) VALUES
          ('finished', 'a', 25, '2026-12-16T09:00:00.123456Z',
            '2026-12-16T10:00:00.000Z', 1500, NULL, 'completed'),
          ('empty', 'a', 25, '2026-12-16T11:00:00.000Z',
            '2026-12-16T11:00:00.400Z', 0, NULL, 'stopped'),
          ('running', 'b', 25, '2026-12-17T09:00:00.000Z',
            NULL, 600, '2026-12-17T09:30:00.000Z', NULL);
      ''',
    );
    // The same tables and indexes as in a new database, and no old ones.
    await db.validateDatabaseSchema(
      options: const ValidationOptions(validateDropped: true),
    );

    expect((await db.select(db.projects).getSingle()).openOnStart, isFalse);
    expect(await db.select(db.focusSessions).get(), hasLength(3));
    final intervals = {
      for (final row in await db.select(db.focusIntervals).get())
        row.sessionId: row,
    };
    // Nothing for the empty session, and only the time before the last pause
    // for the running one.
    expect(intervals.keys, unorderedEquals(['finished', 'running']));
    expect(
      intervals['finished']!.endedAt,
      DateTime.utc(2026, 12, 16, 9, 25, 0, 123),
    );
    expect(intervals['running']!.startedAt, DateTime.utc(2026, 12, 17, 9));
    expect(intervals['running']!.endedAt, DateTime.utc(2026, 12, 17, 9, 10));
  });
}
