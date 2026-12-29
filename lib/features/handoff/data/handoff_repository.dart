import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/time/utc_now.dart';

final handoffRepositoryProvider = Provider(
  (ref) => HandoffRepository(ref.watch(databaseProvider)),
);

class HandoffRepository {
  HandoffRepository(this._db);

  final AppDatabase _db;

  /// Saves the note and makes it the next step of the project.
  Future<void> save({
    required String projectId,
    required String sessionId,
    required String text,
  }) {
    return _db.transaction(() async {
      final now = utcNow();
      await _db
          .into(_db.handoffNotes)
          .insert(
            HandoffNotesCompanion.insert(
              id: const Uuid().v4(),
              projectId: projectId,
              sessionId: Value(sessionId),
              body: text,
              createdAt: now,
            ),
          );
      await (_db.update(
        _db.projects,
      )..where((p) => p.id.equals(projectId))).write(
        ProjectsCompanion(nextStep: Value(text), lastActivityAt: Value(now)),
      );
    });
  }
}
