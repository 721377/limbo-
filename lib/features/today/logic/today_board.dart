import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/models.dart';
import '../../../core/time/local_date.dart';
import '../../../core/time/today_provider.dart';
import '../../settings/data/settings_repository.dart';
import '../../tasks/data/task_repository.dart';
import '../../tasks/logic/task_providers.dart';

/// The open tasks, sorted into the lists of the Today page.
class TodayBoard {
  const TodayBoard({
    required this.main,
    required this.later,
    required this.upcoming,
    required this.unfinished,
  });

  factory TodayBoard.from(List<TaskItem> open, LocalDate today) {
    final main = <TaskItem>[];
    final plannedToday = <TaskItem>[];
    final undated = <TaskItem>[];
    final upcoming = <TaskItem>[];
    final unfinished = <TaskItem>[];

    for (final item in open) {
      final date = item.task.plannedDate;
      if (date == null) {
        // Undated tasks wait inside a paused or archived project.
        final status = item.project?.status;
        if (status == null || status == ProjectStatus.active) undated.add(item);
      } else if (date < today) {
        unfinished.add(item);
      } else if (date > today) {
        upcoming.add(item);
      } else {
        (item.task.isMain ? main : plannedToday).add(item);
      }
    }

    int byDate(TaskItem a, TaskItem b) =>
        a.task.plannedDate!.compareTo(b.task.plannedDate!);
    return TodayBoard(
      main: main,
      later: [...plannedToday, ...undated],
      upcoming: upcoming..sort(byDate),
      unfinished: unfinished..sort(byDate),
    );
  }

  final List<TaskItem> main;
  final List<TaskItem> later;
  final List<TaskItem> upcoming;

  /// Planned for an earlier day. These stay here until the user decides.
  final List<TaskItem> unfinished;
}

final todayBoardProvider = Provider<AsyncValue<TodayBoard>>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(openTasksProvider)
      .whenData((open) => TodayBoard.from(open, today));
});

/// Whether to open the new-day review by itself: there are unfinished tasks,
/// and the user has not postponed the review today.
final reviewDueProvider = Provider<bool>((ref) {
  final board = ref.watch(todayBoardProvider).value;
  final settings = ref.watch(settingsProvider).value;
  if (board == null || settings == null) return false;
  return board.unfinished.isNotEmpty &&
      settings.lastReviewDate != ref.watch(todayProvider);
});
