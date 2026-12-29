import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/window_controller.dart';
import '../../../core/ui/context_extensions.dart';
import '../../../core/ui/page_body.dart';
import '../../projects/ui/project_dot.dart';
import '../data/focus_repository.dart';
import '../logic/focus_controller.dart';
import 'focus_prompt_view.dart';
import 'focus_widgets.dart';

/// The open sessions and the questions about them, at the bottom of the full
/// window.
class FocusBar extends ConsumerWidget {
  const FocusBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(listedSessionsProvider);
    final sections = [
      for (final prompt in ref.watch(shownPromptsProvider))
        FocusPromptView(prompt, key: ValueKey(prompt.runtimeType)),
      if (sessions.isNotEmpty) _Sessions(sessions),
    ];
    if (sections.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surfaceContainer,
        border: Border(top: BorderSide(color: context.colors.outlineVariant)),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: PageBody.sidePadding(context) + PageBody.inset,
        vertical: 12,
      ),
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          // In line with the rows of the page above.
          maxWidth: PageBody.defaultWidth - 2 * PageBody.inset,
          // Many sessions must leave room for the page.
          maxHeight: MediaQuery.sizeOf(context).height * 0.4,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: sections,
          ),
        ),
      ),
    );
  }
}

class _Sessions extends ConsumerWidget {
  const _Sessions(this.sessions);

  final List<ActiveSession> sessions;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          spacing: 6,
          children: [
            for (final active in sessions)
              _SessionLine(active, key: ValueKey(active.id)),
          ],
        ),
      ),
      IconButton(
        tooltip: context.l10n.miniTimer,
        icon: const Icon(Icons.picture_in_picture_alt_outlined),
        onPressed: ref.read(windowControllerProvider.notifier).openMini,
      ),
    ],
  );
}

class _SessionLine extends StatelessWidget {
  const _SessionLine(this.active, {super.key});

  final ActiveSession active;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final project = active.item.project;
    return Row(
      children: [
        if (project != null) ...[
          ProjectDot(color: project.color),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                active.item.task.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.titleMedium,
              ),
              if (project?.nextStep case final nextStep?)
                Text(
                  '${l10n.nextStep}: $nextStep',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.bodySmall,
                ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        if (!active.isRunning) ...[
          Text(l10n.paused, style: context.texts.bodySmall),
          const SizedBox(width: 8),
        ],
        CountdownText(active.session, style: context.texts.titleLarge),
        const SizedBox(width: 8),
        SessionButtons(active),
      ],
    );
  }
}
