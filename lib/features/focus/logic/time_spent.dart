import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/time/today_provider.dart';
import '../data/focus_repository.dart';
import 'focus_controller.dart';
import 'worked_time.dart';

typedef TimeSpent = ({Duration total, Duration today});

final _savedIntervalsProvider =
    StreamProvider.family<List<WorkInterval>, String>(
      (ref, projectId) => ref
          .watch(focusRepositoryProvider)
          .watchIntervals(projectId: projectId),
    );

/// Focus time of a project, including the sessions that are running now. Time
/// in which several of its tasks ran counts once.
TimeSpent watchTimeSpent(WidgetRef ref, String projectId) {
  final running = [
    for (final active in ref.watch(openSessionsProvider).value ?? const [])
      if (active.isRunning && active.item.task.projectId == projectId)
        active.session,
  ];
  if (running.isNotEmpty) ref.watch(secondsProvider);
  final now = clock.now();
  final intervals = [
    ...?ref.watch(_savedIntervalsProvider(projectId)).value,
    for (final session in running) ?runningInterval(session, now),
  ];
  return (
    total: workedTime(intervals),
    today: workedTime(intervals, from: ref.watch(todayProvider).toDateTime()),
  );
}
