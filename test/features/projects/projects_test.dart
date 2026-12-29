import 'package:clock/clock.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:limbo/core/database/app_database.dart';
import 'package:limbo/core/database/tables.dart';
import 'package:limbo/features/projects/data/project_repository.dart';
import 'package:limbo/features/projects/logic/project_board.dart';
import 'package:limbo/features/projects/logic/project_tag.dart';
import 'package:limbo/features/tasks/data/task_repository.dart';

import '../../support/test_database.dart';

const cash = ProjectDraft(name: 'Cash desk', tag: 'cash', color: 1);

void main() {
  late AppDatabase db;
  late ProjectRepository projects;

  setUp(() {
    db = createTestDatabase();
    projects = ProjectRepository(db);
  });

  test('normalizes tags', () {
    expect(normalizeTag('#Cash'), 'cash');
    expect(normalizeTag('  Cash Desk / POS '), 'cash-desk-pos');
    expect(normalizeTag('Perché_2'), 'perché_2');
    expect(normalizeTag('#!?'), '');
  });

  test('two projects cannot share a tag', () async {
    final id = await projects.create(cash);
    await expectLater(projects.create(cash), throwsA(isA<TagTakenException>()));
    // Saving a project with its own tag is fine.
    await projects.edit(id, cash);
  });

  test('the overview follows tasks and shows the latest note', () async {
    final id = await projects.create(cash);
    final tasks = TaskRepository(db);
    final counts = projects.watchAll().map((all) => all.single.openTaskCount);
    final seen = expectLater(counts, emitsInOrder([0, 1, 2, 1]));

    await pumpEventQueue();
    await tasks.create(title: 'One', projectId: id);
    await pumpEventQueue();
    await tasks.create(title: 'Two', projectId: id);
    await pumpEventQueue();
    final one = (await db.select(db.tasks).get()).first;
    await tasks.complete(one.id);
    await seen;

    expect((await projects.watchAll().first).single.latestNote, isNull);
    for (final (day, text) in [(1, 'old'), (3, 'newest'), (2, 'middle')]) {
      await db
          .into(db.handoffNotes)
          .insert(
            HandoffNotesCompanion.insert(
              id: text,
              projectId: id,
              body: text,
              createdAt: DateTime.utc(2026, 1, day),
            ),
          );
    }
    final overview = (await projects.watchAll().first).single;
    expect(overview.latestNote, 'newest');
    expect(overview.latestNoteAt, DateTime.utc(2026, 1, 3));
  });

  group('in limbo', () {
    final created = DateTime.utc(2026, 12, 1, 9);
    late String id;

    setUp(() async {
      id = await withClock(Clock.fixed(created), () => projects.create(cash));
    });

    Future<ProjectBoard> boardAt(DateTime now) async =>
        ProjectBoard.from(await projects.watchAll().first, now);

    test('starts after exactly 14 days without activity', () async {
      final limit = created.add(const Duration(days: 14));
      final before = await boardAt(limit.subtract(const Duration(seconds: 1)));
      expect(before.active, hasLength(1));
      expect(before.inLimbo, isEmpty);

      final after = await boardAt(limit);
      expect(after.active, isEmpty);
      expect(after.inLimbo, hasLength(1));
    });

    test('ends when the project is resumed, paused or archived', () async {
      final later = created.add(const Duration(days: 30));

      await projects.pause(id);
      expect((await boardAt(later)).paused, hasLength(1));

      await projects.archive(id);
      expect((await boardAt(later)).archived, hasLength(1));

      await withClock(Clock.fixed(later), () => projects.resume(id));
      final board = await boardAt(later);
      expect(board.active, hasLength(1));
      expect(board.inLimbo, isEmpty);
    });
  });

  test('a paused project keeps its last activity', () async {
    final id = await projects.create(cash);
    final before = await db.select(db.projects).getSingle();
    await projects.pause(id);
    final after = await db.select(db.projects).getSingle();
    expect(after, before.copyWith(status: ProjectStatus.paused));
  });

  test('the database itself refuses a duplicate tag', () async {
    await projects.create(cash);
    final row = await db.select(db.projects).getSingle();
    await expectLater(
      db
          .into(db.projects)
          .insert(row.toCompanion(false).copyWith(id: const Value('other'))),
      throwsA(anything),
    );
  });
}
