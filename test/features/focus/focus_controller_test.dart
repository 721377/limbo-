import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:limbo/core/database/app_database.dart';
import 'package:limbo/core/database/database_provider.dart';
import 'package:limbo/core/database/tables.dart';
import 'package:limbo/features/focus/data/focus_repository.dart';
import 'package:limbo/features/focus/logic/focus_controller.dart';
import 'package:limbo/features/focus/logic/worked_time.dart';
import 'package:limbo/features/projects/data/project_repository.dart';
import 'package:limbo/features/tasks/data/task_repository.dart';

import '../../support/test_database.dart';

const minute = Duration(minutes: 1);

void main() {
  late AppDatabase db;
  late ProviderContainer app;
  late DateTime now;

  /// Runs [body] with a clock that only [pass] and [sleep] move.
  void testFocus(
    String description,
    Future<void> Function(WidgetTester tester) body,
  ) {
    testWidgets(description, (tester) async {
      db = createTestDatabase();
      now = DateTime.utc(2026, 12, 17, 9);
      await withClock(Clock(() => now), () => body(tester));
    });
  }

  Future<void> openApp(WidgetTester tester) async {
    app = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    app.listen(focusControllerProvider, (_, _) {});
    await tester.pump(const Duration(milliseconds: 1));
  }

  /// Ends the app without any preparation, like a crash or a power cut.
  void killApp() => app.dispose();

  Future<void> pass(WidgetTester tester, Duration time) async {
    for (var done = Duration.zero; done < time; done += minute) {
      now = now.add(minute);
      await tester.pump(const Duration(seconds: 1));
    }
  }

  FocusController controller() => app.read(focusControllerProvider.notifier);
  List<FocusPrompt> prompts() => app.read(focusControllerProvider);
  FocusPrompt? prompt() => prompts().firstOrNull;
  Future<void> answer(String text) =>
      controller().answerNextStep(prompt()! as NextStepPrompt, text);

  Future<FocusSession> latest() async =>
      (await db.select(db.focusSessions).get()).last;

  Future<FocusSession> sessionOf(Task task) => (db.select(
    db.focusSessions,
  )..where((s) => s.taskId.equals(task.id))).getSingle();

  /// The lengths of the saved stretches, in minutes.
  Future<List<int>> intervals() async => [
    for (final row in await db.select(db.focusIntervals).get())
      row.endedAt.difference(row.startedAt).inMinutes,
  ];

  Future<void> togglePause([Task? task]) async => controller().togglePause(
    (task == null ? await latest() : await sessionOf(task)).id,
  );

  Future<void> stop([Task? task]) async => controller().stop(
    (task == null ? await latest() : await sessionOf(task)).id,
  );

  Future<Task> addTask(String title, {String? projectId, int? minutes}) async {
    await TaskRepository(db).create(title: title, projectId: projectId);
    await (db.update(db.tasks)..where((t) => t.title.equals(title))).write(
      TasksCompanion(estimateMinutes: Value(minutes)),
    );
    return (db.select(
      db.tasks,
    )..where((t) => t.title.equals(title))).getSingle();
  }

  Future<String> addProject(String tag) =>
      ProjectRepository(db).create(ProjectDraft(name: tag, tag: tag, color: 1));

  testFocus('runs for 25 minutes, then asks for the next step', (tester) async {
    final task = await addTask('A', projectId: await addProject('cash'));
    await openApp(tester);
    await controller().start(task);
    await pass(tester, minute * 24);
    expect(prompt(), isNull);
    expect((await latest()).endedAt, isNull);

    await pass(tester, minute);
    final session = await latest();
    expect(session.outcome, SessionOutcome.completed);
    expect(session.accumulatedSeconds, 25 * 60);
    expect(session.endedAt, DateTime.utc(2026, 12, 17, 9, 25));
    expect(await intervals(), [25]);
    expect(prompt(), isA<NextStepPrompt>());

    await answer('  Check the retry counter ');
    expect(prompt(), isNull);
    final note = await db.select(db.handoffNotes).getSingle();
    expect(note.body, 'Check the retry counter');
    expect(note.sessionId, session.id);
    final project = await db.select(db.projects).getSingle();
    expect(project.nextStep, 'Check the retry counter');
    app.dispose();
  });

  testFocus('a pause does not count', (tester) async {
    final task = await addTask('A');
    await openApp(tester);
    await controller().start(task);
    await pass(tester, minute * 10);
    await togglePause();
    await pass(tester, minute * 60);
    expect((await latest()).accumulatedSeconds, 10 * 60);

    await togglePause();
    await pass(tester, minute * 5);
    await stop();
    final session = await latest();
    expect(session.accumulatedSeconds, 15 * 60);
    expect(session.outcome, SessionOutcome.stopped);
    expect(await intervals(), [10, 5]);
    // Without a project there is nowhere to keep a next step.
    expect(prompt(), isNull);
    app.dispose();
  });

  testFocus('skipping the next step saves nothing', (tester) async {
    final task = await addTask('A', projectId: await addProject('cash'));
    await openApp(tester);
    await controller().start(task);
    await pass(tester, minute);
    await stop();
    await answer(' ');
    expect(prompt(), isNull);
    expect(await db.select(db.handoffNotes).get(), isEmpty);
    app.dispose();
  });

  testFocus('after a crash it offers to resume, without the time in between', (
    tester,
  ) async {
    final task = await addTask('A', projectId: await addProject('cash'));
    await openApp(tester);
    await controller().start(task);
    await pass(tester, minute * 10);
    killApp();
    now = now.add(const Duration(hours: 4));

    await openApp(tester);
    expect(prompt(), isA<ResumePrompt>());
    var session = await latest();
    expect(session.runningSince, isNull);
    expect(session.accumulatedSeconds, 10 * 60);

    await togglePause();
    await pass(tester, minute * 15);
    session = await latest();
    expect(session.outcome, SessionOutcome.completed);
    expect(session.accumulatedSeconds, 25 * 60);
    expect(await db.select(db.focusSessions).get(), hasLength(1));
    app.dispose();
  });

  testFocus('a paused session also comes back, and can be ended', (
    tester,
  ) async {
    final task = await addTask('A', projectId: await addProject('cash'));
    await openApp(tester);
    await controller().start(task);
    await pass(tester, minute * 3);
    await togglePause();
    killApp();
    now = now.add(const Duration(hours: 1));

    await openApp(tester);
    expect(prompt(), isA<ResumePrompt>());
    await stop();
    final session = await latest();
    expect(session.outcome, SessionOutcome.interrupted);
    expect(session.accumulatedSeconds, 3 * 60);
    expect(prompt(), isA<NextStepPrompt>());
    app.dispose();
  });

  testFocus('time asleep does not count', (tester) async {
    final task = await addTask('A');
    await openApp(tester);
    await controller().start(task);
    await pass(tester, minute * 5);
    now = now.add(const Duration(hours: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(prompt(), isA<ResumePrompt>());
    expect((await latest()).accumulatedSeconds, 5 * 60);
    app.dispose();
  });

  testFocus('uses the time of the task, or the one chosen at the start', (
    tester,
  ) async {
    final a = await addTask('A');
    final b = await addTask('B', minutes: 40);
    final c = await addTask('C', minutes: 40);
    await openApp(tester);
    await controller().start(a);
    await controller().start(b);
    await controller().start(c, minutes: 90);
    expect((await sessionOf(a)).plannedMinutes, 25);
    expect((await sessionOf(b)).plannedMinutes, 40);
    expect((await sessionOf(c)).plannedMinutes, 90);
    app.dispose();
  });

  testFocus('tasks run at the same time, each with its own pause and end', (
    tester,
  ) async {
    final a = await addTask('A', projectId: await addProject('cash'));
    final b = await addTask('B', minutes: 10);
    await openApp(tester);
    await controller().start(a);
    await pass(tester, minute * 5);
    await controller().start(b);
    await pass(tester, minute * 2);
    await togglePause(a);
    await pass(tester, minute * 8);

    // B ran out while A was paused.
    expect((await sessionOf(b)).outcome, SessionOutcome.completed);
    expect((await sessionOf(b)).accumulatedSeconds, 10 * 60);
    expect((await sessionOf(a)).accumulatedSeconds, 7 * 60);
    expect((await sessionOf(a)).endedAt, isNull);

    await togglePause(a);
    await pass(tester, minute * 18);
    expect((await sessionOf(a)).outcome, SessionOutcome.completed);
    app.dispose();
  });

  testFocus('starting a task again resumes it, without a second session', (
    tester,
  ) async {
    final a = await addTask('A');
    await openApp(tester);
    await controller().start(a);
    await controller().start(a);
    expect(await db.select(db.focusSessions).get(), hasLength(1));

    await pass(tester, minute);
    await togglePause(a);
    await controller().start(a, minutes: 90);
    final session = await sessionOf(a);
    expect(session.runningSince, isNotNull);
    expect(session.plannedMinutes, 25);
    app.dispose();
  });

  testFocus('clicks at the same moment are all carried out', (tester) async {
    final a = await addTask('A');
    final b = await addTask('B');
    await openApp(tester);
    await Future.wait([
      controller().start(a),
      controller().start(a),
      controller().start(b),
    ]);
    final sessions = await db.select(db.focusSessions).get();
    expect(sessions.map((s) => s.taskId), unorderedEquals([a.id, b.id]));
    app.dispose();
  });

  testFocus('asks for the next step once per project, one after another', (
    tester,
  ) async {
    final cash = await addProject('cash');
    final office = await addProject('office');
    final a = await addTask('A', projectId: cash);
    final b = await addTask('B', projectId: cash);
    final c = await addTask('C', projectId: office);
    await openApp(tester);
    for (final task in [a, b, c]) {
      await controller().start(task);
    }
    await pass(tester, minute * 25);
    expect(
      [for (final p in prompts()) (p as NextStepPrompt).project.id],
      [cash, office],
    );

    // The answer goes to the project of the question.
    await answer('Check the logs');
    expect((prompt()! as NextStepPrompt).project.id, office);
    await answer('');
    expect(prompt(), isNull);
    final projects = await db.select(db.projects).get();
    expect(
      {for (final p in projects) p.id: p.nextStep},
      {cash: 'Check the logs', office: null},
    );
    app.dispose();
  });

  testFocus('after a crash all tasks are resumed or ended together', (
    tester,
  ) async {
    final a = await addTask('A', projectId: await addProject('cash'));
    final b = await addTask('B', projectId: await addProject('office'));
    await openApp(tester);
    await controller().start(a);
    await pass(tester, minute * 5);
    await controller().start(b);
    await pass(tester, minute * 5);
    killApp();
    now = now.add(const Duration(hours: 4));

    await openApp(tester);
    expect((prompt()! as ResumePrompt).sessions, hasLength(2));
    expect(await intervals(), unorderedEquals([10, 5]));
    await controller().resumeAll();
    expect(prompt(), isNull);
    expect((await sessionOf(a)).runningSince, isNotNull);
    expect((await sessionOf(b)).runningSince, isNotNull);
    killApp();

    await openApp(tester);
    await controller().endAll();
    expect((await sessionOf(a)).outcome, SessionOutcome.interrupted);
    expect((await sessionOf(b)).outcome, SessionOutcome.interrupted);
    expect(prompts().whereType<ResumePrompt>(), isEmpty);
    expect(prompts(), hasLength(2));
    app.dispose();
  });

  testFocus('the question after a crash follows what is done with each task', (
    tester,
  ) async {
    final a = await addTask('A');
    final b = await addTask('B');
    await openApp(tester);
    await controller().start(a);
    await controller().start(b);
    killApp();

    await openApp(tester);
    await togglePause(a);
    final left = (prompt()! as ResumePrompt).sessions;
    expect(left.single.item.task.id, b.id);
    await stop(b);
    expect(prompt(), isNull);
    expect((await sessionOf(a)).runningSince, isNotNull);
    app.dispose();
  });

  testFocus('sleep does not change a task that was paused before', (
    tester,
  ) async {
    final a = await addTask('A');
    final b = await addTask('B');
    await openApp(tester);
    await controller().start(a);
    await controller().start(b);
    await pass(tester, minute);
    await togglePause(a);
    now = now.add(const Duration(hours: 2));
    await tester.pump(const Duration(seconds: 1));
    final asked = (prompt()! as ResumePrompt).sessions;
    expect(asked.single.item.task.id, b.id);
    app.dispose();
  });

  testFocus('adds up the time of a project, in total and for today', (
    tester,
  ) async {
    final cash = await addProject('cash');
    final a = await addTask('A', projectId: cash);
    final b = await addTask('B', projectId: cash);
    final other = await addTask('C', projectId: await addProject('office'));
    await openApp(tester);
    for (final (task, day, hour, minutes) in [
      (a, 16, 10, 10),
      (a, 17, 10, 5),
      (b, 17, 11, 7),
      (other, 17, 12, 9),
    ]) {
      now = DateTime.utc(2026, 12, day, hour);
      await controller().start(task);
      await pass(tester, minute * minutes);
      await stop();
    }
    app.dispose();

    // Closing a stream needs the real event loop.
    await tester.runAsync(() async {
      final sessions = FocusRepository(db);
      final intervals = await sessions.watchIntervals(projectId: cash).first;
      expect(workedTime(intervals), minute * 22);
      expect(
        workedTime(intervals, from: DateTime.utc(2026, 12, 17)),
        minute * 12,
      );
      expect(await sessions.watchLastProjectId().first, other.projectId);
    });
  });
}
