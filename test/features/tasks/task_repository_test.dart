import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:limbo/core/database/app_database.dart';
import 'package:limbo/core/database/tables.dart';
import 'package:limbo/core/time/local_date.dart';
import 'package:limbo/features/projects/data/project_repository.dart';
import 'package:limbo/features/tasks/data/task_repository.dart';

import '../../support/test_database.dart';

const today = LocalDate(2026, 12, 17);
final tomorrow = today.addDays(1);

void main() {
  late AppDatabase db;
  late TaskRepository tasks;

  setUp(() {
    db = createTestDatabase();
    tasks = TaskRepository(db);
  });

  Future<Task> find(String title) =>
      (db.select(db.tasks)..where((t) => t.title.equals(title))).getSingle();

  Future<List<String>> mainTitles(LocalDate date) async => [
    for (final item in await tasks.watchOpen().first)
      if (item.task.isMain && item.task.plannedDate == date) item.task.title,
  ];

  Future<void> fillMain(LocalDate date) async {
    for (final title in ['A', 'B', 'C']) {
      await tasks.create(title: title, plannedDate: date, isMain: true);
    }
  }

  group('three main tasks a day', () {
    test('a fourth is refused and nothing is saved', () async {
      await fillMain(today);
      await expectLater(
        tasks.create(title: 'D', plannedDate: today, isMain: true),
        throwsA(
          isA<MainTasksFullException>().having(
            (e) => e.current.map((t) => t.title),
            'current',
            ['A', 'B', 'C'],
          ),
        ),
      );
      expect(await db.select(db.tasks).get(), hasLength(3));
    });

    test('the chosen task makes room and stays planned for the day', () async {
      await fillMain(today);
      await tasks.create(
        title: 'D',
        plannedDate: today,
        isMain: true,
        answer: MoveCurrent((await find('B')).id),
      );
      expect(await mainTitles(today), ['A', 'C', 'D']);
      expect((await find('B')).plannedDate, today);
    });

    test('the new task can go to Later itself', () async {
      await fillMain(today);
      await tasks.create(
        title: 'D',
        plannedDate: today,
        isMain: true,
        answer: const MoveIncoming(),
      );
      expect(await mainTitles(today), ['A', 'B', 'C']);
      expect((await find('D')).isMain, isFalse);
    });

    test('each day has its own limit', () async {
      await fillMain(today);
      await tasks.create(title: 'D', plannedDate: tomorrow, isMain: true);
      expect(await mainTitles(tomorrow), ['D']);
    });

    test('a finished task frees its place, reopening needs one', () async {
      await fillMain(today);
      final a = await find('A');
      await tasks.complete(a.id);
      await tasks.create(title: 'D', plannedDate: today, isMain: true);

      await expectLater(
        tasks.reopen(a.id),
        throwsA(isA<MainTasksFullException>()),
      );
      expect((await find('A')).status, TaskStatus.done);

      await tasks.reopen(a.id, answer: const MoveIncoming());
      final reopened = await find('A');
      expect(reopened.status, TaskStatus.open);
      expect(reopened.completedAt, isNull);
      expect(await mainTitles(today), ['B', 'C', 'D']);
    });

    test('applies to every other way of becoming a main task', () async {
      await fillMain(today);
      await tasks.create(title: 'D', plannedDate: tomorrow, isMain: true);
      await tasks.create(title: 'E');
      final d = await find('D');
      final e = await find('E');
      final full = throwsA(isA<MainTasksFullException>());

      await expectLater(tasks.makeMain(e.id, today), full);
      await expectLater(tasks.plan(d.id, today), full);
      await expectLater(
        tasks.edit(
          d.id,
          title: 'D',
          projectId: null,
          plannedDate: today,
          estimateMinutes: null,
        ),
        full,
      );
      await tasks.delete((await find('A')).id);
      await tasks.makeMain(e.id, today);
      await expectLater(tasks.undoDelete((await find('A')).id), full);
    });

    test('editing a main task does not count it twice', () async {
      await fillMain(today);
      final a = await find('A');
      await tasks.edit(
        a.id,
        title: 'A, renamed',
        projectId: null,
        plannedDate: today,
        estimateMinutes: 30,
      );
      expect(await mainTitles(today), ['A, renamed', 'B', 'C']);
    });

    test('a task without a date is no longer a main task', () async {
      await fillMain(today);
      final a = await find('A');
      await tasks.edit(
        a.id,
        title: 'A',
        projectId: null,
        plannedDate: null,
        estimateMinutes: null,
      );
      expect((await find('A')).isMain, isFalse);
    });
  });

  test('a deleted task is hidden but kept, and can come back', () async {
    await tasks.create(title: 'A');
    final a = await find('A');
    await tasks.delete(a.id);
    expect(await tasks.watchOpen().first, isEmpty);
    expect(await db.select(db.tasks).get(), hasLength(1));

    await tasks.undoDelete(a.id);
    expect(await tasks.watchOpen().first, hasLength(1));
  });

  test('completed tasks are listed on the local day they were done', () async {
    await tasks.create(title: 'Late');
    final id = (await find('Late')).id;
    await withClock(
      Clock.fixed(DateTime(2026, 12, 17, 23, 59, 59)),
      () => tasks.complete(id),
    );
    expect(await tasks.watchCompletedOn(today).first, hasLength(1));
    expect(await tasks.watchCompletedOn(tomorrow).first, isEmpty);
  });

  test('creating and completing a task counts as project activity', () async {
    final projects = ProjectRepository(db);
    final id = await withClock(
      Clock.fixed(DateTime.utc(2026, 1, 1)),
      () => projects.create(
        const ProjectDraft(name: 'Cash', tag: 'cash', color: 1),
      ),
    );
    Future<DateTime> lastActivity() async =>
        (await db.select(db.projects).getSingle()).lastActivityAt;

    final created = DateTime.utc(2026, 2, 1);
    await withClock(
      Clock.fixed(created),
      () => tasks.create(title: 'A', projectId: id),
    );
    expect(await lastActivity(), created);

    final completed = DateTime.utc(2026, 3, 1);
    final task = await find('A');
    await withClock(Clock.fixed(completed), () => tasks.complete(task.id));
    expect(await lastActivity(), completed);
  });
}
