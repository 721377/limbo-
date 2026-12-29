import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:limbo/app/limbo_app.dart';
import 'package:limbo/core/database/app_database.dart';
import 'package:limbo/core/database/database_provider.dart';
import 'package:limbo/core/database/tables.dart';
import 'package:limbo/core/platform/tray_service.dart';
import 'package:limbo/core/platform/window_service.dart';
import 'package:limbo/core/time/local_date.dart';
import 'package:limbo/core/ui/labeled_field.dart';
import 'package:limbo/features/focus/data/focus_repository.dart';
import 'package:limbo/features/projects/data/project_repository.dart';
import 'package:limbo/features/tasks/data/task_repository.dart';
import 'package:limbo/features/tasks/ui/task_row.dart';

import 'support/fake_platform.dart';
import 'support/test_database.dart';

void main() {
  late AppDatabase db;
  late TaskRepository tasks;
  late ProjectRepository projects;
  late FakeWindow window;
  late FakeTray tray;

  setUp(() {
    db = createTestDatabase();
    tasks = TaskRepository(db);
    projects = ProjectRepository(db);
    window = FakeWindow();
    tray = FakeTray();
  });

  Future<void> openApp(WidgetTester tester, {Size? size}) async {
    tester.view
      ..physicalSize = size ?? const Size(1080, 760)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          windowServiceProvider.overrideWithValue(window),
          trayServiceProvider.overrideWithValue(tray),
        ],
        child: const LimboApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> add(WidgetTester tester, String hint, String title) async {
    await tester.enterText(find.widgetWithText(TextField, hint), title);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  Future<void> press(
    WidgetTester tester,
    LogicalKeyboardKey key, {
    bool ctrl = false,
  }) async {
    if (ctrl) await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(key);
    if (ctrl) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  Future<Task> find1(String title) =>
      (db.select(db.tasks)..where((t) => t.title.equals(title))).getSingle();

  Finder field(String label) => find.descendant(
    of: find.widgetWithText(LabeledField, label),
    matching: find.byType(TextFormField),
  );

  testWidgets('a fourth main task asks which one moves to Later', (
    tester,
  ) async {
    await openApp(tester);
    for (final title in ['A', 'B', 'C']) {
      await add(tester, 'Add a main task', title);
    }
    expect(find.text('3 of 3'), findsOneWidget);

    await add(tester, 'Add a main task', 'D');
    expect(find.text('Today already has 3 main tasks'), findsOneWidget);

    // Cancelling saves nothing and keeps the typed text.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await db.select(db.tasks).get(), hasLength(3));
    expect(find.widgetWithText(TextField, 'D'), findsOneWidget);

    await add(tester, 'Add a main task', 'D');
    await tester.tap(find.widgetWithText(OutlinedButton, 'B'));
    await tester.pumpAndSettle();
    expect(find.text('3 of 3'), findsOneWidget);
    expect((await find1('B')).isMain, isFalse);
    expect((await find1('D')).isMain, isTrue);
  });

  testWidgets('a task can be finished, deleted and restored by keyboard', (
    tester,
  ) async {
    await tasks.create(title: 'Write tests');
    await openApp(tester);
    Focus.of(tester.element(find.text('Write tests'))).requestFocus();
    await tester.pumpAndSettle();

    await press(tester, LogicalKeyboardKey.keyM);
    expect(find.text('1 of 3'), findsOneWidget);

    Focus.of(tester.element(find.text('Write tests'))).requestFocus();
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.delete);
    expect(find.text('Write tests'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 3'), findsOneWidget);

    Focus.of(tester.element(find.text('Write tests'))).requestFocus();
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.space);
    expect(find.text('Done today'), findsOneWidget);
    expect((await find1('Write tests')).status, TaskStatus.done);
  });

  testWidgets('the editor opens on a task that has a project', (tester) async {
    final id = await projects.create(
      const ProjectDraft(name: 'Cash desk', tag: 'cash', color: 0xFF2F9C95),
    );
    await tasks.create(title: 'Fix timeout', projectId: id);
    await openApp(tester);
    await tester.tap(find.text('Fix timeout'));
    await tester.pumpAndSettle();
    expect(find.text('Cash desk  #cash'), findsOneWidget);

    await tester.enterText(field('Focus time in minutes'), '45');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('45 min'), findsOneWidget);
    expect((await find1('Fix timeout')).projectId, id);
  });

  testWidgets('the new-day review waits for a decision on every task', (
    tester,
  ) async {
    final today = LocalDate.today();
    final yesterday = today.addDays(-1);
    await tasks.create(title: 'Old main', plannedDate: yesterday, isMain: true);
    await tasks.create(title: 'Old later', plannedDate: yesterday);
    await openApp(tester);
    expect(find.text('Left from earlier days'), findsOneWidget);

    await tester.tap(find.text('Today').last);
    await tester.pumpAndSettle();
    expect(find.text('Left from earlier days'), findsOneWidget);

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.text('1 unfinished task from an earlier day'), findsOneWidget);

    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Left from earlier days'), findsNothing);
    expect(find.textContaining('unfinished'), findsNothing);
    final moved = await (db.select(
      db.tasks,
    )..where((t) => t.deletedAt.isNull())).getSingle();
    expect(moved.plannedDate, today);
  });

  testWidgets('creates, opens and pauses a project', (tester) async {
    await openApp(tester);
    await press(tester, LogicalKeyboardKey.digit2, ctrl: true);
    expect(find.text('No projects yet'), findsOneWidget);

    await press(tester, LogicalKeyboardKey.keyN, ctrl: true);
    await tester.enterText(field('Name'), 'Cash Desk');
    await tester.enterText(field('Next step'), 'Check the VNE logs');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('#cash-desk', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Check the VNE logs'), findsOneWidget);

    // The same tag again is refused inside the form.
    await press(tester, LogicalKeyboardKey.keyN, ctrl: true);
    await tester.enterText(field('Name'), 'cash desk');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(
      find.text('Another project already uses #cash-desk'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cash Desk'));
    await tester.pumpAndSettle();
    await add(tester, 'Add a task to this project', 'Fix timeout');
    expect(find.text('Fix timeout'), findsOneWidget);

    await press(tester, LogicalKeyboardKey.escape);
    expect(find.textContaining('1 open task'), findsOneWidget);

    await tester.tap(find.byTooltip('Project actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();
    expect(find.text('Paused'), findsOneWidget);
  });

  testWidgets('a project in limbo offers its three actions', (tester) async {
    await withClock(
      Clock.fixed(DateTime.now().subtract(const Duration(days: 20))),
      () => projects.create(
        const ProjectDraft(name: 'Forgotten', tag: 'old', color: 0xFF8F63C4),
      ),
    );
    await openApp(tester);
    await press(tester, LogicalKeyboardKey.digit2, ctrl: true);
    expect(find.text('In Limbo'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Archive'), findsOneWidget);

    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    expect(find.text('In Limbo'), findsNothing);
    expect(find.text('Active'), findsOneWidget);
  });

  testWidgets('long texts fit in a small window', (tester) async {
    final long = 'A very long text that does not fit on one line ' * 4;
    final id = await projects.create(
      ProjectDraft(
        name: long,
        tag: 'long-tag-for-a-project',
        color: 0xFF8F63C4,
        nextStep: long,
        folderPath: 'C:\\$long',
      ),
    );
    final yesterday = LocalDate.today().addDays(-1);
    await tasks.create(title: long, projectId: id);
    await tasks.create(
      title: long,
      projectId: id,
      plannedDate: yesterday,
      isMain: true,
    );
    await (db.update(
      db.tasks,
    )).write(const TasksCompanion(estimateMinutes: Value(120)));

    // Any overflow fails the test.
    await openApp(tester, size: const Size(480, 560));
    await tester.ensureVisible(find.text('Not now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    await press(tester, LogicalKeyboardKey.digit2, ctrl: true);
    await tester.tap(find.textContaining('A very long').first);
    await tester.pumpAndSettle();
    expect(find.text('Next step'), findsOneWidget);
  });

  testWidgets('the chosen theme is applied and saved', (tester) async {
    await openApp(tester);
    Brightness current() =>
        Theme.of(tester.element(find.text('Main tasks'))).brightness;

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(current(), Brightness.dark);
    final saved = await db.select(db.settings).getSingle();
    expect(saved.theme, ThemePreference.dark);

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(current(), Brightness.light);
  });

  group('tray and panel', () {
    late String cash;
    late String office;

    setUp(() async {
      cash = await projects.create(
        const ProjectDraft(
          name: 'Cash desk',
          tag: 'cash',
          color: 0xFF2B918A,
          nextStep: 'Check the logs',
        ),
      );
      office = await projects.create(
        const ProjectDraft(name: 'Back office', tag: 'bo', color: 0xFF5878D2),
      );
      await tasks.create(
        title: 'Fix timeout',
        projectId: cash,
        plannedDate: LocalDate.today(),
        isMain: true,
      );
      await tasks.create(title: 'Export CSV', projectId: office);
    });

    /// Resizes the window like the real service does.
    Future<void> clickTray(WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 560);
      tray.click();
      await tester.pumpAndSettle();
    }

    testWidgets('a click on the tray icon opens and closes the panel', (
      tester,
    ) async {
      await openApp(tester);
      await clickTray(tester);
      expect(window.shown, WindowMode.panel);
      expect(find.text('Focus time today'), findsOneWidget);
      expect(find.text('Fix timeout'), findsOneWidget);

      tray.click();
      await tester.pumpAndSettle();
      expect(window.shown, isNull);
    });

    testWidgets('a click that takes the focus from the panel closes it', (
      tester,
    ) async {
      await openApp(tester);
      await clickTray(tester);
      window.onBlur();
      await tester.pump(const Duration(milliseconds: 50));
      tray.click();
      await tester.pumpAndSettle();
      expect(window.shown, isNull);

      await tester.pump(const Duration(seconds: 1));
      await clickTray(tester);
      expect(window.shown, WindowMode.panel);
    });

    testWidgets('switches project, tracks its time and asks the next step', (
      tester,
    ) async {
      await openApp(tester);
      await clickTray(tester);
      await tester.tap(find.byTooltip('Switch project'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cash desk').last);
      await tester.pumpAndSettle();
      expect(find.text('Check the logs'), findsOneWidget);
      expect(find.text('0 min'), findsOneWidget);

      await tester.tap(find.byTooltip('Start focus (S)').first);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('25:00'), findsOneWidget);
      await tester.pump(const Duration(minutes: 3));
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.text('3 min'), findsOneWidget);

      await tester.tap(find.byTooltip('Stop'));
      await tester.pumpAndSettle();
      expect(find.text('What is the next step?'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Try the emulator');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('What is the next step?'), findsNothing);
      expect(find.text('Try the emulator'), findsOneWidget);
      expect(find.text('3 min'), findsOneWidget);
    });

    testWidgets('the close button hides, and typed text is kept', (
      tester,
    ) async {
      await openApp(tester);
      await tester.enterText(
        find.widgetWithText(TextField, 'Add a task for later'),
        'Half a thought',
      );
      window.onClose();
      await tester.pumpAndSettle();
      expect(window.shown, isNull);

      await clickTray(tester);
      expect(find.text('Half a thought'), findsNothing);
      tester.view.physicalSize = const Size(1080, 760);
      tray.select('Open Limbo');
      await tester.pumpAndSettle();
      expect(window.shown, WindowMode.full);
      expect(find.text('Half a thought'), findsOneWidget);
    });

    testWidgets('a session that runs out does not take the keyboard', (
      tester,
    ) async {
      await openApp(tester);
      Focus.of(tester.element(find.text('Fix timeout'))).requestFocus();
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.keyS);
      window.onClose();
      await tester.pump(const Duration(milliseconds: 10));
      tester.view.physicalSize = const Size(360, 560);
      await tester.pump(const Duration(minutes: 26));
      await tester.pumpAndSettle();
      expect(window.shown, WindowMode.panel);
      expect(window.activated, isFalse);
      expect(find.text('What is the next step?'), findsOneWidget);
    });

    testWidgets('finishing the task ends its session', (tester) async {
      await openApp(tester);
      Focus.of(tester.element(find.text('Fix timeout'))).requestFocus();
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.keyS);
      expect(find.byTooltip('Mini timer'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.space);
      expect(find.byTooltip('Mini timer'), findsNothing);
      expect(find.text('What is the next step?'), findsOneWidget);
      final session = await db.select(db.focusSessions).getSingle();
      expect(session.outcome, SessionOutcome.stopped);
    });

    testWidgets('the mini timer shows the session and can stop it', (
      tester,
    ) async {
      await openApp(tester);
      Focus.of(tester.element(find.text('Fix timeout'))).requestFocus();
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.keyS);
      await tester.tap(find.byTooltip('Mini timer'));
      tester.view.physicalSize = const Size(300, 56);
      await tester.pumpAndSettle();
      expect(window.shown, WindowMode.mini);
      expect(find.text('Fix timeout'), findsOneWidget);

      await tester.tap(find.byTooltip('Stop'));
      tester.view.physicalSize = const Size(360, 560);
      await tester.pumpAndSettle();
      expect(window.shown, WindowMode.panel);
      expect(window.activated, isTrue);
      expect(find.text('What is the next step?'), findsOneWidget);
    });

    testWidgets('two tasks run at the same time and stop one by one', (
      tester,
    ) async {
      await openApp(tester);
      for (final title in ['Fix timeout', 'Export CSV']) {
        Focus.of(tester.element(find.text(title).first)).requestFocus();
        await tester.pumpAndSettle();
        await press(tester, LogicalKeyboardKey.keyS);
      }
      expect(find.byTooltip('Stop'), findsNWidgets(2));
      expect(find.byTooltip('Mini timer'), findsOneWidget);

      await tester.tap(find.byTooltip('Stop').last);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Stop'), findsOneWidget);
      expect(find.text('What is the next step?'), findsOneWidget);
      expect(find.text('Back office: Export CSV'), findsOneWidget);
      final open = await (db.select(
        db.focusSessions,
      )..where((s) => s.endedAt.isNull())).getSingle();
      expect(open.taskId, (await find1('Fix timeout')).id);
    });

    testWidgets('the panel and the mini timer show every running task', (
      tester,
    ) async {
      await openApp(tester);
      for (final title in ['Fix timeout', 'Export CSV']) {
        Focus.of(tester.element(find.text(title).first)).requestFocus();
        await tester.pumpAndSettle();
        await press(tester, LogicalKeyboardKey.keyS);
      }
      expect(window.miniRows, 2);
      await tester.tap(find.byTooltip('Mini timer'));
      tester.view.physicalSize = miniSize(2);
      await tester.pumpAndSettle();
      expect(find.text('Fix timeout'), findsOneWidget);
      expect(find.text('Export CSV'), findsOneWidget);
      expect(find.byTooltip('Pause'), findsNWidgets(2));

      await clickTray(tester);
      expect(find.byTooltip('Stop'), findsNWidgets(2));
    });

    testWidgets('a task starts with its own time or with another one', (
      tester,
    ) async {
      await openApp(tester);
      await tester.tap(find.text('Fix timeout'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, '45'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect((await find1('Fix timeout')).estimateMinutes, 45);

      await clickTray(tester);
      await tester.tap(find.byTooltip('Start focus (S)').first);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('45:00'), findsOneWidget);

      // The task of the other project, for 90 minutes this time only.
      await tester.tap(find.byTooltip('Switch project'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back office').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Start with another time').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('90 min'));
      await tester.pumpAndSettle();
      final session = await (db.select(
        db.focusSessions,
      )..where((s) => s.plannedMinutes.equals(90))).getSingle();
      expect(session.taskId, (await find1('Export CSV')).id);
      expect((await find1('Export CSV')).estimateMinutes, isNull);
    });

    testWidgets('the menu of a hovered row works after the mouse leaves it', (
      tester,
    ) async {
      await openApp(tester);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('Export CSV')));
      await tester.pumpAndSettle();
      final row = find.ancestor(
        of: find.text('Export CSV'),
        matching: find.byType(TaskRow),
      );
      final arrow = tester.getCenter(
        find.descendant(
          of: row,
          matching: find.byTooltip('Start with another time'),
        ),
      );
      await mouse.moveTo(arrow);
      await mouse.down(arrow);
      await mouse.up();
      await tester.pumpAndSettle();
      final choice = tester.getCenter(find.text('60 min'));
      await mouse.moveTo(choice);
      await tester.pumpAndSettle();
      await mouse.down(choice);
      await mouse.up();
      await tester.pumpAndSettle();
      final session = await db.select(db.focusSessions).getSingle();
      expect(session.plannedMinutes, 60);
      expect(find.byTooltip('Mini timer'), findsOneWidget);
    });

    testWidgets('after a restart one answer continues all tasks', (
      tester,
    ) async {
      for (final title in ['Fix timeout', 'Export CSV']) {
        await FocusRepository(db).start(await find1(title), minutes: 25);
      }
      await openApp(tester);
      expect(find.text('2 tasks were interrupted'), findsOneWidget);
      expect(find.byTooltip('Resume'), findsNWidgets(2));
      await tester.tap(find.text('Resume all'));
      await tester.pumpAndSettle();
      expect(find.text('2 tasks were interrupted'), findsNothing);
      expect(find.byTooltip('Pause'), findsNWidgets(2));
    });

    testWidgets('many running tasks fit in a small window', (tester) async {
      final long = 'A very long task title that does not fit on one line ' * 3;
      for (var i = 0; i < 8; i++) {
        await tasks.create(title: '$i $long', projectId: cash);
      }
      for (final task in await db.select(db.tasks).get()) {
        await FocusRepository(db).start(task, minutes: 25);
      }
      // Any overflow fails the test.
      await openApp(tester, size: const Size(480, 480));
      await tester.tap(find.text('Resume all'));
      await tester.pumpAndSettle();
      expect(window.miniRows, maxMiniRows);
      await tester.tap(find.byTooltip('Mini timer'));
      tester.view.physicalSize = miniSize(maxMiniRows);
      await tester.pumpAndSettle();
      await clickTray(tester);
      expect(find.byTooltip('Stop'), findsWidgets);
    });

    testWidgets('Quit records the session and ends the app', (tester) async {
      await openApp(tester);
      Focus.of(tester.element(find.text('Fix timeout'))).requestFocus();
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.keyS);
      await tester.pump(const Duration(seconds: 12));
      tray.select('Quit');
      await tester.pumpAndSettle();
      expect(window.destroyed, isTrue);
      expect(tray.removed, isTrue);
      final session = await db.select(db.focusSessions).getSingle();
      expect(
        session.lastSeenAt!.difference(session.startedAt).inSeconds,
        greaterThanOrEqualTo(12),
      );
    });
  });
}
