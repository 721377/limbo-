import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/models.dart';
import '../../focus/data/focus_repository.dart';
import '../../focus/logic/focus_controller.dart';
import '../../projects/data/project_repository.dart';
import '../../projects/logic/project_board.dart';

/// The project chosen in the panel. Starting a session replaces the choice.
final chosenProjectProvider = NotifierProvider<ChosenProjectNotifier, String?>(
  ChosenProjectNotifier.new,
);

class ChosenProjectNotifier extends Notifier<String?> {
  @override
  String? build() {
    ref.listen(openSessionsProvider, (previous, next) {
      final before = {for (final active in previous?.value ?? []) active.id};
      final open = next.value ?? const [];
      if (open.any((active) => !before.contains(active.id))) state = null;
    });
    return null;
  }

  void choose(String projectId) => state = projectId;
}

final _lastProjectIdProvider = StreamProvider<String?>(
  (ref) => ref.watch(focusRepositoryProvider).watchLastProjectId(),
);

final activeProjectsProvider = Provider<List<ProjectOverview>>(
  (ref) => [
    for (final item in ref.watch(projectsProvider).value ?? const [])
      if (item.project.status == ProjectStatus.active) item,
  ],
);

/// The project that the panel is about: the one chosen there, else the one of
/// the latest open session, else the last one worked on.
final currentProjectProvider = Provider<ProjectOverview?>((ref) {
  final projects = ref.watch(activeProjectsProvider);
  final candidates = [
    ref.watch(chosenProjectProvider),
    for (final active
        in (ref.watch(openSessionsProvider).value ?? const []).reversed)
      active.item.project?.id,
    ref.watch(_lastProjectIdProvider).value,
  ];
  for (final id in candidates) {
    for (final item in projects) {
      if (item.project.id == id) return item;
    }
  }
  return projects.firstOrNull;
});
