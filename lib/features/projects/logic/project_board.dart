import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/models.dart';
import '../../../core/time/today_provider.dart';
import '../data/project_repository.dart';

const limboAfter = Duration(days: 14);

/// Whether an active project has been without activity for 14 days.
bool isInLimbo(Project project, DateTime now) =>
    project.status == ProjectStatus.active &&
    now.difference(project.lastActivityAt) >= limboAfter;

/// The projects page: every project in exactly one group.
class ProjectBoard {
  const ProjectBoard({
    required this.inLimbo,
    required this.active,
    required this.paused,
    required this.archived,
  });

  factory ProjectBoard.from(List<ProjectOverview> all, DateTime now) {
    List<ProjectOverview> withStatus(ProjectStatus status) => [
      for (final item in all)
        if (item.project.status == status) item,
    ];
    final active = withStatus(ProjectStatus.active);
    return ProjectBoard(
      inLimbo: [
        for (final item in active)
          if (isInLimbo(item.project, now)) item,
      ],
      active: [
        for (final item in active)
          if (!isInLimbo(item.project, now)) item,
      ],
      paused: withStatus(ProjectStatus.paused),
      archived: withStatus(ProjectStatus.archived),
    );
  }

  final List<ProjectOverview> inLimbo;
  final List<ProjectOverview> active;
  final List<ProjectOverview> paused;
  final List<ProjectOverview> archived;

  bool get isEmpty =>
      inLimbo.isEmpty && active.isEmpty && paused.isEmpty && archived.isEmpty;
}

final projectsProvider = StreamProvider<List<ProjectOverview>>(
  (ref) => ref.watch(projectRepositoryProvider).watchAll(),
);

final projectBoardProvider = Provider<AsyncValue<ProjectBoard>>((ref) {
  // Rebuilds each day, because projects enter limbo as time passes.
  ref.watch(todayProvider);
  return ref
      .watch(projectsProvider)
      .whenData((all) => ProjectBoard.from(all, clock.now()));
});

/// Null if there is no such project.
final projectProvider = Provider.family<AsyncValue<ProjectOverview?>, String>(
  (ref, id) => ref
      .watch(projectsProvider)
      .whenData((all) => all.where((p) => p.project.id == id).firstOrNull),
);
