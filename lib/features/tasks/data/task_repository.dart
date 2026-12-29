import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/tables.dart';
import '../../../core/time/local_date.dart';
import '../../../core/time/utc_now.dart';

final taskRepositoryProvider = Provider(
  (ref) => TaskRepository(ref.watch(databaseProvider)),
);

const maxMainTasks = 3;

class TaskItem {
  const TaskItem(this.task, this.project);

  final Task task;
  final Project? project;
}

/// Thrown instead of saving when a day would get a fourth main task. Ask the
/// user which task moves to Later, then repeat the call with the answer.
class MainTasksFullException implements Exception {
  const MainTasksFullException(this.date, this.current);

  final LocalDate date;
  final List<Task> current;
}

/// The user's answer to [MainTasksFullException].
sealed class MoveToLater {
  const MoveToLater();
}

/// One of the current main tasks makes room.
class MoveCurrent extends MoveToLater {
  const MoveCurrent(this.taskId);

  final String taskId;
}

/// The task being saved goes to Later itself.
class MoveIncoming extends MoveToLater {
  const MoveIncoming();
}

/// Every method that can make a task a main task throws
/// [MainTasksFullException] if that day already has three open ones.
class TaskRepository {
  TaskRepository(this._db);

  final AppDatabase _db;

  Stream<List<TaskItem>> watchOpen() =>
      _watch(_db.tasks.status.equalsValue(TaskStatus.open));

  Stream<List<TaskItem>> watchCompletedOn(LocalDate day) => _watch(
    _db.tasks.completedAt.isBiggerOrEqualValue(day.toDateTime().toUtc()) &
        _db.tasks.completedAt.isSmallerThanValue(
          day.addDays(1).toDateTime().toUtc(),
        ),
  );

  Stream<List<TaskItem>> _watch(Expression<bool> filter) {
    final query =
        _db.select(_db.tasks).join([
            leftOuterJoin(
              _db.projects,
              _db.projects.id.equalsExp(_db.tasks.projectId),
            ),
          ])
          ..where(filter & _db.tasks.deletedAt.isNull())
          ..orderBy([OrderingTerm(expression: _db.tasks.createdAt)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          TaskItem(row.readTable(_db.tasks), row.readTableOrNull(_db.projects)),
      ],
    );
  }

  Future<void> create({
    required String title,
    String? projectId,
    LocalDate? plannedDate,
    bool isMain = false,
    MoveToLater? answer,
  }) {
    return _db.transaction(() async {
      await _db
          .into(_db.tasks)
          .insert(
            TasksCompanion.insert(
              id: const Uuid().v4(),
              title: title,
              status: TaskStatus.open,
              projectId: Value(projectId),
              plannedDate: Value(plannedDate),
              isMain: Value(
                isMain && await _claimMainSlot(plannedDate!, answer),
              ),
              createdAt: utcNow(),
            ),
          );
      await _touchProject(projectId);
    });
  }

  Future<void> edit(
    String id, {
    required String title,
    required String? projectId,
    required LocalDate? plannedDate,
    required int? estimateMinutes,
    MoveToLater? answer,
  }) {
    return _db.transaction(() async {
      final task = await _get(id);
      await _write(
        id,
        TasksCompanion(
          title: Value(title),
          projectId: Value(projectId),
          estimateMinutes: Value(estimateMinutes),
          plannedDate: Value(plannedDate),
          isMain: Value(await _staysMain(task, plannedDate, answer)),
        ),
      );
    });
  }

  Future<void> makeMain(String id, LocalDate date, {MoveToLater? answer}) {
    return _db.transaction(() async {
      if (!await _claimMainSlot(date, answer, taskId: id)) return;
      await _write(
        id,
        TasksCompanion(plannedDate: Value(date), isMain: const Value(true)),
      );
    });
  }

  Future<void> moveToLater(String id) =>
      _write(id, const TasksCompanion(isMain: Value(false)));

  /// Moves a task to another day. A main task stays a main task.
  Future<void> plan(String id, LocalDate date, {MoveToLater? answer}) {
    return _db.transaction(() async {
      final task = await _get(id);
      await _write(
        id,
        TasksCompanion(
          plannedDate: Value(date),
          isMain: Value(await _staysMain(task, date, answer)),
        ),
      );
    });
  }

  Future<void> complete(String id) {
    return _db.transaction(() async {
      final task = await _get(id);
      await _write(
        id,
        TasksCompanion(
          status: const Value(TaskStatus.done),
          completedAt: Value(utcNow()),
        ),
      );
      await _touchProject(task.projectId);
    });
  }

  Future<void> reopen(String id, {MoveToLater? answer}) => _bringBack(
    id,
    const TasksCompanion(
      status: Value(TaskStatus.open),
      completedAt: Value(null),
    ),
    answer,
  );

  Future<void> delete(String id) =>
      _write(id, TasksCompanion(deletedAt: Value(utcNow())));

  Future<void> undoDelete(String id, {MoveToLater? answer}) =>
      _bringBack(id, const TasksCompanion(deletedAt: Value(null)), answer);

  Future<void> _bringBack(
    String id,
    TasksCompanion changes,
    MoveToLater? answer,
  ) {
    return _db.transaction(() async {
      final task = await _get(id);
      final isMain = await _staysMain(task, task.plannedDate, answer);
      await _write(id, changes.copyWith(isMain: Value(isMain)));
    });
  }

  Future<bool> _staysMain(
    Task task,
    LocalDate? date,
    MoveToLater? answer,
  ) async =>
      task.isMain &&
      date != null &&
      await _claimMainSlot(date, answer, taskId: task.id);

  /// Returns whether the task may be a main task on [date], after applying the
  /// user's [answer]. Call this inside a transaction.
  Future<bool> _claimMainSlot(
    LocalDate date,
    MoveToLater? answer, {
    String? taskId,
  }) async {
    switch (answer) {
      case MoveIncoming():
        return false;
      case MoveCurrent(:final taskId):
        await moveToLater(taskId);
      case null:
        break;
    }
    final current =
        await (_db.select(_db.tasks)
              ..where(
                (t) =>
                    t.isMain.equals(true) &
                    t.plannedDate.equalsValue(date) &
                    t.status.equalsValue(TaskStatus.open) &
                    t.deletedAt.isNull() &
                    t.id.equals(taskId ?? '').not(),
              )
              ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
            .get();
    if (current.length >= maxMainTasks) {
      throw MainTasksFullException(date, current);
    }
    return true;
  }

  Future<Task> _get(String id) =>
      (_db.select(_db.tasks)..where((t) => t.id.equals(id))).getSingle();

  Future<void> _write(String id, TasksCompanion changes) =>
      (_db.update(_db.tasks)..where((t) => t.id.equals(id))).write(changes);

  Future<void> _touchProject(String? id) async {
    if (id == null) return;
    await (_db.update(_db.projects)..where((p) => p.id.equals(id))).write(
      ProjectsCompanion(lastActivityAt: Value(utcNow())),
    );
  }
}
