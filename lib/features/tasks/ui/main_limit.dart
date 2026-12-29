import 'package:flutter/material.dart';

import '../../../core/ui/context_extensions.dart';
import '../../../core/ui/day_text.dart';
import '../data/task_repository.dart';

/// Runs [save]. If that day already has three main tasks, asks which one moves
/// to Later and saves again. Returns false if the user cancels; nothing is
/// saved then.
Future<bool> saveWithMainLimit(
  BuildContext context, {
  required String title,
  required Future<void> Function(MoveToLater? answer) save,
}) async {
  MoveToLater? answer;
  while (true) {
    try {
      await save(answer);
      return true;
    } on MainTasksFullException catch (full) {
      if (!context.mounted) return false;
      answer = await showDialog<MoveToLater>(
        context: context,
        builder: (_) => _MainLimitDialog(full: full, incomingTitle: title),
      );
      if (answer == null) return false;
    }
  }
}

class _MainLimitDialog extends StatelessWidget {
  const _MainLimitDialog({required this.full, required this.incomingTitle});

  final MainTasksFullException full;
  final String incomingTitle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(
        l10n.mainLimitTitle(dayText(context, full.date), maxMainTasks),
      ),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.mainLimitBody),
              const SizedBox(height: 12),
              for (final (index, task) in full.current.indexed)
                _Option(
                  title: task.title,
                  autofocus: index == 0,
                  onTap: () => Navigator.pop(context, MoveCurrent(task.id)),
                ),
              _Option(
                title: incomingTitle,
                note: l10n.mainLimitIncoming,
                onTap: () => Navigator.pop(context, const MoveIncoming()),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.title,
    required this.onTap,
    this.note,
    this.autofocus = false,
  });

  final String title;
  final String? note;
  final bool autofocus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: OutlinedButton(
        autofocus: autofocus,
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: context.texts.bodyMedium),
            if (note case final note?)
              Text(note, style: context.texts.bodySmall),
          ],
        ),
      ),
    );
  }
}
