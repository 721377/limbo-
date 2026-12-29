import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:limbo/core/database/app_database.dart';
import 'package:limbo/core/database/tables.dart';
import 'package:limbo/features/projects/data/project_repository.dart';
import 'package:limbo/features/tasks/data/task_repository.dart';

import '../support/test_database.dart';

void main() {
  test('starts with one settings row holding the defaults', () async {
    final db = createTestDatabase();
    final settings = await db.select(db.settings).getSingle();
    expect(settings.focusMinutes, 25);
    expect(settings.hotkey, 'ctrl+alt+space');
    expect(settings.theme, ThemePreference.system);
    expect(settings.startWithWindows, isFalse);
  });

  test('allows one open session for each task', () async {
    final db = createTestDatabase();
    await TaskRepository(db).create(title: 'A');
    await TaskRepository(db).create(title: 'B');
    final [a, b] = await db.select(db.tasks).get();
    Future<void> start(String id, Task task, {DateTime? endedAt}) => db
        .into(db.focusSessions)
        .insert(
          FocusSessionsCompanion.insert(
            id: id,
            taskId: task.id,
            plannedMinutes: 25,
            startedAt: DateTime.utc(2026),
            endedAt: Value(endedAt),
          ),
        );

    await start('ended', a, endedAt: DateTime.utc(2026, 1, 2));
    await start('first', a);
    await start('other task', b);
    await expectLater(start('second', a), throwsA(isA<SqliteException>()));
  });

  test('keeps data and UTC times after closing and reopening', () async {
    final dir = await Directory.systemTemp.createTemp('limbo_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/limbo.sqlite');

    final first = AppDatabase(NativeDatabase(file));
    await ProjectRepository(
      first,
    ).create(const ProjectDraft(name: 'Cash', tag: 'cash', color: 1));
    final before = await first.select(first.projects).getSingle();
    await first.close();

    final second = AppDatabase(NativeDatabase(file));
    addTearDown(second.close);
    final after = await second.select(second.projects).getSingle();
    expect(after, before);
    expect(after.createdAt.isUtc, isTrue);
  });
}
