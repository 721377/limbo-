import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ui/context_extensions.dart';
import '../../projects/ui/project_dot.dart';
import '../data/focus_repository.dart';
import '../logic/focus_controller.dart';
import '../logic/session_time.dart';

/// Shows a question of the focus controller.
class FocusPromptView extends StatelessWidget {
  const FocusPromptView(this.prompt, {super.key});

  final FocusPrompt prompt;

  @override
  Widget build(BuildContext context) => switch (prompt) {
    final ResumePrompt prompt when prompt.sessions.length == 1 =>
      _ResumeQuestion(prompt.sessions.single),
    ResumePrompt(:final sessions) => _ResumeManyQuestion(sessions.length),
    final NextStepPrompt prompt => _NextStepQuestion(
      prompt,
      key: ValueKey(prompt.sessionId),
    ),
  };
}

class _ResumeQuestion extends ConsumerWidget {
  const _ResumeQuestion(this.interrupted);

  final ActiveSession interrupted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final focus = ref.read(focusControllerProvider.notifier);
    // The prompt holds the session from before it was paused.
    final active = (ref.watch(openSessionsProvider).value ?? const [])
        .firstWhere((a) => a.id == interrupted.id, orElse: () => interrupted);
    final left = formatCountdown(timeLeft(active.session, clock.now()));
    return _Question(
      title: l10n.interruptedTitle(active.item.task.title),
      body: l10n.interruptedBody(left),
      actions: [
        FilledButton(onPressed: focus.resumeAll, child: Text(l10n.resumeFocus)),
        OutlinedButton(onPressed: focus.endAll, child: Text(l10n.endSession)),
      ],
    );
  }
}

/// About several sessions, which are listed below the question.
class _ResumeManyQuestion extends ConsumerWidget {
  const _ResumeManyQuestion(this.count);

  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final focus = ref.read(focusControllerProvider.notifier);
    return _Question(
      title: l10n.interruptedManyTitle(count),
      body: l10n.interruptedManyBody,
      actions: [
        FilledButton(onPressed: focus.resumeAll, child: Text(l10n.resumeAll)),
        OutlinedButton(onPressed: focus.endAll, child: Text(l10n.endAll)),
      ],
    );
  }
}

class _Question extends StatelessWidget {
  const _Question({
    required this.title,
    required this.body,
    required this.actions,
  });

  final String title;
  final String body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(title, style: context.texts.titleMedium),
      const SizedBox(height: 2),
      Text(body, style: context.texts.bodySmall),
      const SizedBox(height: 12),
      Wrap(spacing: 6, runSpacing: 6, children: actions),
    ],
  );
}

class _NextStepQuestion extends ConsumerStatefulWidget {
  const _NextStepQuestion(this.prompt, {super.key});

  final NextStepPrompt prompt;

  @override
  ConsumerState<_NextStepQuestion> createState() => _NextStepQuestionState();
}

class _NextStepQuestionState extends ConsumerState<_NextStepQuestion> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _answer(String text) => ref
      .read(focusControllerProvider.notifier)
      .answerNextStep(widget.prompt, text);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final project = widget.prompt.project;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () => _answer(''),
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.nextStepQuestion,
                  style: context.texts.titleMedium,
                ),
              ),
              TextButton(onPressed: () => _answer(''), child: Text(l10n.skip)),
            ],
          ),
          // With several tasks it is not clear which one has ended.
          Row(
            children: [
              ProjectDot(color: project.color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${project.name}: ${widget.prompt.task.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.texts.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _text,
            autofocus: true,
            style: context.texts.bodyMedium,
            decoration: InputDecoration(
              fillColor: context.colors.surface,
              hintText: l10n.nextStepHint(project.name),
            ),
            onSubmitted: _answer,
          ),
        ],
      ),
    );
  }
}
