import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/models.dart';
import '../../../core/time/today_provider.dart';
import '../../../core/ui/context_extensions.dart';
import '../../focus/logic/focus_controller.dart';
import '../data/task_repository.dart';
import 'main_limit.dart';

Future<void> toggleDone(BuildContext context, WidgetRef ref, Task task) async {
  final tasks = ref.read(taskRepositoryProvider);
  final focus = ref.read(focusControllerProvider.notifier);
  if (task.status == TaskStatus.open) {
    await tasks.complete(task.id);
    await focus.stopIfOn(task.id);
  } else {
    await saveWithMainLimit(
      context,
      title: task.title,
      save: (answer) => tasks.reopen(task.id, answer: answer),
    );
  }
}

/// Makes the task one of today's main tasks, or moves it back to Later.
Future<void> toggleMain(BuildContext context, WidgetRef ref, Task task) async {
  final tasks = ref.read(taskRepositoryProvider);
  final today = ref.read(todayProvider);
  if (task.isMain && task.plannedDate == today) {
    await tasks.moveToLater(task.id);
  } else {
    await saveWithMainLimit(
      context,
      title: task.title,
      save: (answer) => tasks.makeMain(task.id, today, answer: answer),
    );
  }
}

Future<void> deleteTask(BuildContext context, WidgetRef ref, Task task) async {
  final tasks = ref.read(taskRepositoryProvider);
  final focus = ref.read(focusControllerProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);
  final l10n = context.l10n;
  // The row is gone by the time of an undo, so use a context that stays.
  final navigator = Navigator.of(context);

  await tasks.delete(task.id);
  await focus.stopIfOn(task.id);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          l10n.taskDeleted(task.title),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        duration: const Duration(seconds: 8),
        persist: false,
        action: SnackBarAction(
          label: l10n.undo,
          onPressed: () => saveWithMainLimit(
            navigator.context,
            title: task.title,
            save: (answer) => tasks.undoDelete(task.id, answer: answer),
          ),
        ),
      ),
    );
}

Future<DateTime?> pickDay(BuildContext context, {DateTime? initial}) {
  final now = DateUtils.dateOnly(DateTime.now());
  return showDatePicker(
    context: context,
    firstDate: now,
    lastDate: DateTime(now.year + 5, 12, 31),
    initialDate: initial == null || initial.isBefore(now) ? now : initial,
  );
}
