import 'package:drift/drift.dart';

import '../time/local_date.dart';

enum ProjectStatus { active, paused, archived }

enum TaskStatus { open, done }

enum ReminderStatus { pending, fired, dismissed }

enum ThemePreference { system, light, dark }

/// How a focus session ended: the time ran out, the user stopped it, or the
/// app was closed and the user chose not to resume it.
enum SessionOutcome { completed, stopped, interrupted }

/// Stores a day as `yyyy-mm-dd`, which also sorts correctly as text.
class LocalDateConverter extends TypeConverter<LocalDate, String> {
  const LocalDateConverter();

  @override
  LocalDate fromSql(String fromDb) => LocalDate.parse(fromDb);

  @override
  String toSql(LocalDate value) => value.toString();
}

// All DateTime columns hold UTC.

class Projects extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// Lowercase and without the leading `#`.
  TextColumn get tag => text().unique()();
  IntColumn get color => integer()();
  TextColumn get status => textEnum<ProjectStatus>()();
  TextColumn get nextStep => text().nullable()();
  TextColumn get folderPath => text().nullable()();

  /// Whether starting a task also opens [folderPath] in the editor.
  BoolColumn get openOnStart => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get lastActivityAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text().nullable().references(Projects, #id)();
  TextColumn get title => text()();
  TextColumn get status => textEnum<TaskStatus>()();
  TextColumn get plannedDate =>
      text().map(const LocalDateConverter()).nullable()();

  /// One of the main tasks of [plannedDate].
  BoolColumn get isMain => boolean().withDefault(const Constant(false))();

  /// The length of a focus session on this task. Null uses the default.
  IntColumn get estimateMinutes => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();

  /// Deleted tasks are hidden, not removed, so their sessions keep a project.
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (is_main = 0 OR planned_date IS NOT NULL)',
  ];
}

/// The index allows only one open session for each task. Sessions of different
/// tasks can run at the same time.
@TableIndex.sql('''
  CREATE UNIQUE INDEX one_open_session_per_task
  ON focus_sessions (task_id) WHERE ended_at IS NULL
''')
class FocusSessions extends Table {
  TextColumn get id => text()();
  TextColumn get taskId => text().references(Tasks, #id)();
  IntColumn get plannedMinutes => integer()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime().nullable()();

  /// Focus time before [runningSince].
  IntColumn get accumulatedSeconds =>
      integer().withDefault(const Constant(0))();

  /// Null while the session is paused.
  DateTimeColumn get runningSince => dateTime().nullable()();

  /// Last time the app was known to be running this session, so time with the
  /// app closed is not counted as focus.
  DateTimeColumn get lastSeenAt => dateTime().nullable()();
  TextColumn get outcome => textEnum<SessionOutcome>().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// The stretches of a session without its pauses. Tasks can run at the same
/// time, so the time worked is the union of these, not the sum. The stretch
/// that is running now is not here yet: it began at [FocusSessions.runningSince].
class FocusIntervals extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text().references(FocusSessions, #id)();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class HandoffNotes extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text().references(Projects, #id)();
  TextColumn get sessionId =>
      text().nullable().references(FocusSessions, #id)();
  TextColumn get body => text().named('text')();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class Reminders extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get taskId => text().nullable().references(Tasks, #id)();
  TextColumn get projectId => text().nullable().references(Projects, #id)();
  DateTimeColumn get dueAt => dateTime()();
  TextColumn get status => textEnum<ReminderStatus>()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Always exactly one row, created with the database.
@DataClassName('AppSettings')
class Settings extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get hotkey =>
      text().withDefault(const Constant('ctrl+alt+space'))();
  IntColumn get focusMinutes => integer().withDefault(const Constant(25))();
  BoolColumn get startWithWindows =>
      boolean().withDefault(const Constant(false))();
  TextColumn get theme => textEnum<ThemePreference>().withDefault(
    Constant(ThemePreference.system.name),
  )();

  /// The last day the user closed the new-day review with tasks left in it.
  TextColumn get lastReviewDate =>
      text().map(const LocalDateConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (id = 1)'];
}
