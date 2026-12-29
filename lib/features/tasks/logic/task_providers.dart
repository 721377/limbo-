import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/time/today_provider.dart';
import '../data/task_repository.dart';

final openTasksProvider = StreamProvider<List<TaskItem>>(
  (ref) => ref.watch(taskRepositoryProvider).watchOpen(),
);

final doneTodayProvider = StreamProvider<List<TaskItem>>(
  (ref) => ref
      .watch(taskRepositoryProvider)
      .watchCompletedOn(ref.watch(todayProvider)),
);

final projectTasksProvider =
    Provider.family<AsyncValue<List<TaskItem>>, String>(
      (ref, projectId) => ref
          .watch(openTasksProvider)
          .whenData(
            (all) => all.where((i) => i.task.projectId == projectId).toList(),
          ),
    );
