import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/models.dart';
import '../../../core/ui/context_extensions.dart';
import '../logic/focus_controller.dart';
import '../logic/session_time.dart';

/// Starts a focus session on a task, or continues it if it is paused. The
/// arrow starts it with another time, for this session only.
class StartButton extends ConsumerWidget {
  const StartButton(this.task, {super.key});

  final Task task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final session = ref
        .watch(openSessionsProvider)
        .value
        ?.where((active) => active.item.task.id == task.id)
        .firstOrNull;
    final start = ref.read(focusControllerProvider.notifier).start;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: l10n.startFocus,
          icon: const Icon(Icons.play_arrow_rounded, size: 20),
          onPressed: session != null && session.isRunning
              ? null
              : () => start(task),
        ),
        SizedBox(
          width: 20,
          child: PopupMenuButton<int>(
            tooltip: l10n.startFocusFor,
            enabled: session == null,
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.arrow_drop_down, size: 18),
            onSelected: (minutes) => start(task, minutes: minutes),
            itemBuilder: (_) => [
              for (final minutes in commonMinutes)
                PopupMenuItem(
                  value: minutes,
                  child: Text(l10n.minutesShort(minutes)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
