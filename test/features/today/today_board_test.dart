import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:limbo/core/database/app_database.dart';
import 'package:limbo/core/database/database_provider.dart';
import 'package:limbo/core/time/local_date.dart';
import 'package:limbo/features/projects/data/project_repository.dart';
import 'package:limbo/features/settings/data/settings_repository.dart';
import 'package:limbo/features/tasks/data/task_repository.dart';
import 'package:limbo/features/today/logic/today_board.dart';

import '../../support/test_database.dart';

const today = LocalDate(2026, 12, 17);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late TaskRepository tasks;

  setUp(() {
    db = createTestDatabase();
    tasks = TaskRepository(db);
  });

  Future<TodayBoard> board({LocalDate on = today}) async =>
      TodayBoard.from(await tasks.watchOpen().first, on);

  List<String> titles(List<TaskItem> items) => [
    for (final item in items) item.task.title,
  ];

  Future<String> idOf(String title) async => (await (db.select(
    db.tasks,
  )..where((t) => t.title.equals(title))).getSingle()).id;

  test('sorts every open task into one list', () async {
    await tasks.create(title: 'undated');
    await tasks.create(title: 'today', plannedDate: today);
    await tasks.create(title: 'main', plannedDate: today, isMain: true);
    await tasks.create(title: 'next week', plannedDate: today.addDays(7));
    await tasks.create(title: 'tomorrow', plannedDate: today.addDays(1));
    await tasks.create(title: 'yesterday', plannedDate: today.addDays(-1));
    await tasks.create(
      title: 'last week',
      plannedDate: today.addDays(-7),
      isMain: true,
    );

    final result = await board();
    expect(titles(result.main), ['main']);
    expect(titles(result.later), ['today', 'undated']);
    expect(titles(result.upcoming), ['tomorrow', 'next week']);
    expect(titles(result.unfinished), ['last week', 'yesterday']);
  });

  test(
    'undated tasks wait inside a paused project, dated ones do not',
    () async {
      final projects = ProjectRepository(db);
      final id = await projects.create(
        const ProjectDraft(name: 'Cash', tag: 'cash', color: 1),
      );
      await tasks.create(title: 'undated', projectId: id);
      await tasks.create(title: 'dated', projectId: id, plannedDate: today);
      expect(titles((await board()).later), ['dated', 'undated']);

      await projects.pause(id);
      expect(titles((await board()).later), ['dated']);
    },
  );

  group('new-day review', () {
    late ProviderContainer container;

    Future<void> openAppOn(DateTime now, Future<void> Function() body) =>
        withClock(Clock.fixed(now), () async {
          container = ProviderContainer(
            overrides: [databaseProvider.overrideWithValue(db)],
          );
          container.listen(reviewDueProvider, (_, _) {});
          await pumpEventQueue();
          await body();
          container.dispose();
        });

    bool isDue() => container.read(reviewDueProvider);

    test('is due only when an earlier day has unfinished tasks', () async {
      await tasks.create(title: 'undated');
      await tasks.create(title: 'done', plannedDate: today);
      await tasks.complete(await idOf('done'));
      await openAppOn(DateTime(2026, 12, 18, 9), () async {
        expect(isDue(), isFalse);
      });

      await tasks.create(title: 'open', plannedDate: today);
      await openAppOn(DateTime(2026, 12, 17, 23), () async {
        expect(isDue(), isFalse);
      });
      await openAppOn(DateTime(2026, 12, 18, 9), () async {
        expect(isDue(), isTrue);
      });
    });

    test('postponing lasts until the next day and moves nothing', () async {
      await tasks.create(title: 'open', plannedDate: today, isMain: true);
      final before = await db.select(db.tasks).getSingle();

      await openAppOn(DateTime(2026, 12, 18, 9), () async {
        await container
            .read(settingsRepositoryProvider)
            .setLastReviewDate(const LocalDate(2026, 12, 18));
        await pumpEventQueue();
        expect(isDue(), isFalse);
        final result = container.read(todayBoardProvider).requireValue;
        expect(titles(result.unfinished), ['open']);
      });
      await openAppOn(DateTime(2026, 12, 18, 18), () async {
        expect(isDue(), isFalse);
      });
      await openAppOn(DateTime(2026, 12, 19, 9), () async {
        expect(isDue(), isTrue);
      });
      expect(await db.select(db.tasks).getSingle(), before);
    });

    test('ends once each task is moved to a day or deleted', () async {
      for (final title in ['a', 'b', 'c']) {
        await tasks.create(title: title, plannedDate: today);
      }
      const newDay = LocalDate(2026, 12, 18);
      await openAppOn(DateTime(2026, 12, 18, 9), () async {
        await tasks.plan(await idOf('a'), newDay);
        await tasks.plan(await idOf('b'), newDay.addDays(3));
        await pumpEventQueue();
        expect(isDue(), isTrue);

        await tasks.delete(await idOf('c'));
        await pumpEventQueue();
        expect(isDue(), isFalse);
      });
      final result = await board(on: newDay);
      expect(titles(result.later), ['a']);
      expect(titles(result.upcoming), ['b']);
    });
  });
}
