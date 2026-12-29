import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/tables.dart';
import '../../../core/time/utc_now.dart';
import '../../tasks/data/task_repository.dart';
import '../logic/session_time.dart';
import '../logic/worked_time.dart';

final focusRepositoryProvider = Provider(
  (ref) => FocusRepository(ref.watch(databaseProvider)),
);

/// A session that has not ended, with its task.
class ActiveSession {
  const ActiveSession(this.session, this.item);

  final FocusSession session;
  final TaskItem item;

  String get id => session.id;
  bool get isRunning => session.runningSince != null;
}

class FocusRepository {
  FocusRepository(this._db);

  final AppDatabase _db;

  /// The sessions that have not ended, the oldest first.
  Stream<List<ActiveSession>> watchOpen() => _open().watch();

  Future<List<ActiveSession>> getOpen() => _open().get();

  Selectable<ActiveSession> _open() {
    final sessions = _db.focusSessions;
    final query =
        _db.select(sessions).join([
            innerJoin(_db.tasks, _db.tasks.id.equalsExp(sessions.taskId)),
            leftOuterJoin(
              _db.projects,
              _db.projects.id.equalsExp(_db.tasks.projectId),
            ),
          ])
          ..where(sessions.endedAt.isNull())
          ..orderBy([
            OrderingTerm(expression: sessions.startedAt),
            OrderingTerm(expression: sessions.rowId),
          ]);
    return query.map(
      (row) => ActiveSession(
        row.readTable(sessions),
        TaskItem(row.readTable(_db.tasks), row.readTableOrNull(_db.projects)),
      ),
    );
  }

  /// Fails if the task has a session that has not ended.
  Future<void> start(Task task, {required int minutes}) {
    return _db.transaction(() async {
      final now = utcNow();
      await _db
          .into(_db.focusSessions)
          .insert(
            FocusSessionsCompanion.insert(
              id: const Uuid().v4(),
              taskId: task.id,
              plannedMinutes: minutes,
              startedAt: now,
              runningSince: Value(now),
              lastSeenAt: Value(now),
            ),
          );
      await _touchProjectOf(task.id, now);
    });
  }

  /// Stops counting at [at], which is earlier than now if the app was closed.
  Future<void> pause(FocusSession session, {required DateTime at}) =>
      _db.transaction(
        () => _stopCounting(session, at, const FocusSessionsCompanion()),
      );

  Future<void> resume(FocusSession session) {
    final now = utcNow();
    return _write(
      session.id,
      FocusSessionsCompanion(runningSince: Value(now), lastSeenAt: Value(now)),
    );
  }

  /// Records that the app still runs the sessions that are not paused.
  Future<void> markSeen(DateTime at) =>
      (_db.update(_db.focusSessions)..where((s) => s.runningSince.isNotNull()))
          .write(FocusSessionsCompanion(lastSeenAt: Value(at)));

  Future<void> end(
    FocusSession session, {
    required SessionOutcome outcome,
    required DateTime at,
  }) {
    return _db.transaction(() async {
      await _stopCounting(
        session,
        at,
        FocusSessionsCompanion(endedAt: Value(at), outcome: Value(outcome)),
      );
      await _touchProjectOf(session.taskId, at);
    });
  }

  /// The saved stretches of work on a project. Those that are running now are
  /// not included.
  Stream<List<WorkInterval>> watchIntervals({required String projectId}) {
    final query = _db.select(_db.focusIntervals).join([
      innerJoin(
        _db.focusSessions,
        _db.focusSessions.id.equalsExp(_db.focusIntervals.sessionId),
        useColumns: false,
      ),
      innerJoin(
        _db.tasks,
        _db.tasks.id.equalsExp(_db.focusSessions.taskId),
        useColumns: false,
      ),
    ])..where(_db.tasks.projectId.equals(projectId));
    return query.map((row) {
      final interval = row.readTable(_db.focusIntervals);
      return WorkInterval(interval.startedAt, interval.endedAt);
    }).watch();
  }

  /// The project of the latest session, or null.
  Stream<String?> watchLastProjectId() {
    final query =
        _db.selectOnly(_db.focusSessions).join([
            innerJoin(
              _db.tasks,
              _db.tasks.id.equalsExp(_db.focusSessions.taskId),
              useColumns: false,
            ),
          ])
          ..addColumns([_db.tasks.projectId])
          ..where(_db.tasks.projectId.isNotNull())
          ..orderBy([
            OrderingTerm(
              expression: _db.focusSessions.startedAt,
              mode: OrderingMode.desc,
            ),
          ])
          ..limit(1);
    return query.watchSingleOrNull().map(
      (row) => row?.read(_db.tasks.projectId),
    );
  }

  /// Saves the stretch that was running until [at], together with [changes].
  /// Call this inside a transaction.
  Future<void> _stopCounting(
    FocusSession session,
    DateTime at,
    FocusSessionsCompanion changes,
  ) async {
    if (runningInterval(session, at) case final interval?) {
      await _db
          .into(_db.focusIntervals)
          .insert(
            FocusIntervalsCompanion.insert(
              id: const Uuid().v4(),
              sessionId: session.id,
              startedAt: interval.start,
              endedAt: interval.end,
            ),
          );
    }
    await _write(
      session.id,
      changes.copyWith(
        accumulatedSeconds: Value(focusedTime(session, at).inSeconds),
        runningSince: const Value(null),
      ),
    );
  }

  Future<void> _write(String id, FocusSessionsCompanion changes) => (_db.update(
    _db.focusSessions,
  )..where((s) => s.id.equals(id))).write(changes);

  Future<void> _touchProjectOf(String taskId, DateTime at) async {
    final task = await (_db.select(
      _db.tasks,
    )..where((t) => t.id.equals(taskId))).getSingle();
    final projectId = task.projectId;
    if (projectId == null) return;
    await (_db.update(_db.projects)..where((p) => p.id.equals(projectId)))
        .write(ProjectsCompanion(lastActivityAt: Value(at)));
  }
}
