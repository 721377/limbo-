import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/time/local_date.dart';
import '../../../core/time/today_provider.dart';
import '../../../core/ui/context_extensions.dart';
import '../../../core/ui/day_text.dart';
import '../../../core/ui/page_body.dart';
import '../../tasks/data/task_repository.dart';
import '../../tasks/ui/main_limit.dart';
import '../../tasks/ui/task_actions.dart';

/// The new-day review: one decision for each task left from earlier days.
class ReviewView extends StatelessWidget {
  const ReviewView({super.key, required this.tasks, required this.onPostpone});

  final List<TaskItem> tasks;
  final VoidCallback onPostpone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PageBody(
      children: [
        PageTitle(l10n.reviewTitle),
        const SizedBox(height: 6),
        PageNote(l10n.reviewBody),
        const SizedBox(height: 20),
        for (final item in tasks) ...[
          _ReviewRow(key: ValueKey(item.task.id), item: item),
          const Divider(),
        ],
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: onPostpone,
            child: Text(l10n.reviewLater),
          ),
        ),
      ],
    );
  }
}

class _ReviewRow extends ConsumerWidget {
  const _ReviewRow({super.key, required this.item});

  final TaskItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final task = item.task;

    Future<void> planFor(LocalDate date) => saveWithMainLimit(
      context,
      title: task.title,
      save: (answer) =>
          ref.read(taskRepositoryProvider).plan(task.id, date, answer: answer),
    );

    final details = [
      dayText(context, task.plannedDate!),
      if (task.isMain) l10n.mainTask,
      if (item.project case final project?) '#${project.tag}',
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: PageBody.inset,
        vertical: 12,
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(task.title, style: context.texts.bodyLarge),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 12,
                  children: [
                    for (final text in details)
                      Text(text, style: context.texts.bodySmall),
                  ],
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              OutlinedButton(
                onPressed: () => planFor(ref.read(todayProvider)),
                child: Text(l10n.reviewToday),
              ),
              OutlinedButton(
                onPressed: () async {
                  final picked = await pickDay(context);
                  if (picked != null) await planFor(LocalDate.of(picked));
                },
                child: Text(l10n.reviewOtherDate),
              ),
              TextButton(
                onPressed: () => deleteTask(context, ref, task),
                child: Text(l10n.delete),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
