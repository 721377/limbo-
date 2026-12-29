import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/tables.dart';
import '../../../core/time/utc_now.dart';

final projectRepositoryProvider = Provider(
  (ref) => ProjectRepository(ref.watch(databaseProvider)),
);

/// A project with what its card shows.
class ProjectOverview {
  const ProjectOverview({
    required this.project,
    required this.openTaskCount,
    this.latestNote,
    this.latestNoteAt,
  });

  final Project project;
  final int openTaskCount;
  final String? latestNote;
  final DateTime? latestNoteAt;
}

/// The fields of the project form.
class ProjectDraft {
  const ProjectDraft({
    required this.name,
    required this.tag,
    required this.color,
    this.nextStep,
    this.folderPath,
  });

  final String name;
  final String tag;
  final int color;
  final String? nextStep;
  final String? folderPath;
}

class TagTakenException implements Exception {
  const TagTakenException(this.tag);

  final String tag;
}

class ProjectRepository {
  ProjectRepository(this._db);

  final AppDatabase _db;

  Stream<List<ProjectOverview>> watchAll() {
    return _db
        .customSelect(
          '''
          SELECT p.*,
            (SELECT COUNT(*) FROM tasks t
              WHERE t.project_id = p.id AND t.status = 'open'
                AND t.deleted_at IS NULL) AS open_task_count,
            n.text AS latest_note,
            n.created_at AS latest_note_at
          FROM projects p
          LEFT JOIN handoff_notes n ON n.id = (
            SELECT id FROM handoff_notes
            WHERE project_id = p.id ORDER BY created_at DESC LIMIT 1)
          ORDER BY p.name COLLATE NOCASE
          ''',
          readsFrom: {_db.projects, _db.tasks, _db.handoffNotes},
        )
        .watch()
        .map(
          (rows) => [
            for (final row in rows)
              ProjectOverview(
                project: _db.projects.map(row.data),
                openTaskCount: row.read<int>('open_task_count'),
                latestNote: row.readNullable<String>('latest_note'),
                latestNoteAt: row.readNullable<DateTime>('latest_note_at'),
              ),
          ],
        );
  }

  /// Throws [TagTakenException] if another project uses the tag.
  Future<String> create(ProjectDraft draft) {
    return _db.transaction(() async {
      await _checkTagIsFree(draft.tag);
      final id = const Uuid().v4();
      final now = utcNow();
      await _db
          .into(_db.projects)
          .insert(
            ProjectsCompanion.insert(
              id: id,
              name: draft.name,
              tag: draft.tag,
              color: draft.color,
              status: ProjectStatus.active,
              nextStep: Value(draft.nextStep),
              folderPath: Value(draft.folderPath),
              createdAt: now,
              lastActivityAt: now,
            ),
          );
      return id;
    });
  }

  /// Throws [TagTakenException] if another project uses the tag.
  Future<void> edit(String id, ProjectDraft draft) {
    return _db.transaction(() async {
      await _checkTagIsFree(draft.tag, exceptId: id);
      await _update(
        id,
        ProjectsCompanion(
          name: Value(draft.name),
          tag: Value(draft.tag),
          color: Value(draft.color),
          nextStep: Value(draft.nextStep),
          folderPath: Value(draft.folderPath),
          lastActivityAt: Value(utcNow()),
        ),
      );
    });
  }

  /// Makes the project active and starts its 14 days again.
  Future<void> resume(String id) => _update(
    id,
    ProjectsCompanion(
      status: const Value(ProjectStatus.active),
      lastActivityAt: Value(utcNow()),
    ),
  );

  Future<void> pause(String id) =>
      _update(id, const ProjectsCompanion(status: Value(ProjectStatus.paused)));

  Future<void> archive(String id) => _update(
    id,
    const ProjectsCompanion(status: Value(ProjectStatus.archived)),
  );

  Future<void> _update(String id, ProjectsCompanion changes) =>
      (_db.update(_db.projects)..where((p) => p.id.equals(id))).write(changes);

  Future<void> _checkTagIsFree(String tag, {String? exceptId}) async {
    final owner = await (_db.select(
      _db.projects,
    )..where((p) => p.tag.equals(tag))).getSingleOrNull();
    if (owner != null && owner.id != exceptId) throw TagTakenException(tag);
  }
}
