import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_info.dart';
import '../../../app/window_controller.dart';
import '../../../core/time/today_provider.dart';
import '../../../core/ui/context_extensions.dart';
import '../../../core/ui/page_body.dart';
import '../../focus/data/focus_repository.dart';
import '../../focus/logic/focus_controller.dart';
import '../../focus/logic/time_spent.dart';
import '../../focus/ui/focus_prompt_view.dart';
import '../../focus/ui/focus_widgets.dart';
import '../../focus/ui/start_button.dart';
import '../../projects/data/project_repository.dart';
import '../../projects/logic/project_board.dart';
import '../../projects/ui/project_dot.dart';
import '../../tasks/data/task_repository.dart';
import '../../tasks/logic/task_providers.dart';
import '../../tasks/ui/add_task_field.dart';
import '../../tasks/ui/check_circle.dart';
import '../../tasks/ui/main_limit.dart';
import '../../tasks/ui/task_actions.dart';
import '../../today/logic/today_board.dart';
import '../logic/current_project.dart';

/// The small panel opened from the tray: the current project with its focus
/// time, the open sessions, and today's main tasks.
class PanelView extends ConsumerWidget {
  const PanelView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final sessions = ref.watch(listedSessionsProvider);
    final current = ref.watch(currentProjectProvider);
    final main = ref.watch(todayBoardProvider).value?.main ?? const [];
    final today = ref.watch(todayProvider);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): ref
            .read(windowControllerProvider.notifier)
            .closePanel,
      },
      child: Focus(
        autofocus: true,
        child: Material(
          color: context.colors.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(current: current),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final prompt in ref.watch(shownPromptsProvider))
                        _Block(
                          FocusPromptView(prompt),
                          key: ValueKey(prompt.runtimeType),
                        ),
                      if (current == null)
                        PageNote(l10n.panelNoProjects)
                      else
                        _ProjectSummary(current),
                      if (sessions.isNotEmpty)
                        _Block(
                          Column(
                            children: [
                              for (final active in sessions)
                                _RunningSession(
                                  active,
                                  key: ValueKey(active.id),
                                ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 14),
                      _Title(
                        l10n.mainTasks,
                        l10n.mainTasksCount(main.length, maxMainTasks),
                      ),
                      for (final item in main)
                        _PanelTask(item, key: ValueKey(item.task.id)),
                      AddTaskField(
                        hint: l10n.addMainTask,
                        onAdd: (title) => saveWithMainLimit(
                          context,
                          title: title,
                          save: (answer) => ref
                              .read(taskRepositoryProvider)
                              .create(
                                title: title,
                                projectId: current?.project.id,
                                plannedDate: today,
                                isMain: true,
                                answer: answer,
                              ),
                        ),
                      ),
                      if (current != null) _OtherTasks(current.project.id),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.current});

  final ProjectOverview? current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final current = this.current;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: current == null
                ? const SizedBox.shrink()
                : Align(
                    alignment: Alignment.centerLeft,
                    child: _ProjectSwitch(current),
                  ),
          ),
          IconButton(
            tooltip: l10n.openApp(AppInfo.name),
            icon: const Icon(Icons.open_in_full, size: 16),
            onPressed: ref.read(windowControllerProvider.notifier).openFull,
          ),
        ],
      ),
    );
  }
}

class _ProjectSwitch extends ConsumerWidget {
  const _ProjectSwitch(this.current);

  final ProjectOverview current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      tooltip: context.l10n.switchProject,
      position: PopupMenuPosition.under,
      borderRadius: BorderRadius.circular(8),
      initialValue: current.project.id,
      onSelected: ref.read(chosenProjectProvider.notifier).choose,
      itemBuilder: (_) => [
        for (final item in ref.read(activeProjectsProvider))
          PopupMenuItem(
            value: item.project.id,
            child: Row(
              children: [
                ProjectDot(
                  color: item.project.color,
                  hollow: isInLimbo(item.project, clock.now()),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    item.project.name,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(PageBody.inset),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ProjectDot(color: current.project.color, size: 10),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                current.project.name,
                overflow: TextOverflow.ellipsis,
                style: context.texts.titleMedium,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.unfold_more, size: 16),
          ],
        ),
      ),
    );
  }
}

class _ProjectSummary extends ConsumerWidget {
  const _ProjectSummary(this.overview);

  final ProjectOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final spent = watchTimeSpent(ref, overview.project.id);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PageBody.inset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            durationText(l10n, spent.today),
            style: context.texts.headlineMedium,
          ),
          Wrap(
            spacing: 12,
            children: [
              Text(l10n.focusTimeToday, style: context.texts.bodySmall),
              Text(
                l10n.focusTimeTotal(durationText(l10n, spent.total)),
                style: context.texts.bodySmall,
              ),
            ],
          ),
          if (overview.project.nextStep case final nextStep?) ...[
            const SizedBox(height: 14),
            Text(l10n.nextStep, style: context.texts.titleSmall),
            const SizedBox(height: 2),
            Text(nextStep, maxLines: 3, overflow: TextOverflow.ellipsis),
          ],
        ],
      ),
    );
  }
}

class _RunningSession extends StatelessWidget {
  const _RunningSession(this.active, {super.key});

  final ActiveSession active;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (active.item.project case final project?) ...[
        ProjectDot(color: project.color),
        const SizedBox(width: 10),
      ],
      Expanded(
        child: Text(
          active.item.task.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      const SizedBox(width: 8),
      CountdownText(active.session),
      SessionButtons(active),
    ],
  );
}

/// Tasks of the project that can be started although they are not main tasks.
class _OtherTasks extends ConsumerWidget {
  const _OtherTasks(this.projectId);

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final tasks = [
      for (final item
          in ref.watch(projectTasksProvider(projectId)).value ?? const [])
        if (!(item.task.isMain && item.task.plannedDate == today)) item,
    ];
    if (tasks.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        _Title(context.l10n.panelOtherTasks),
        for (final item in tasks) _PanelTask(item, key: ValueKey(item.task.id)),
      ],
    );
  }
}

class _PanelTask extends ConsumerWidget {
  const _PanelTask(this.item, {super.key});

  final TaskItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final task = item.task;
    final project = item.project;
    return Row(
      children: [
        CheckCircle(
          done: false,
          color: project == null
              ? context.colors.outline
              : Color(project.color),
          tooltip: l10n.markDone,
          onTap: () => toggleDone(context, ref, task),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(task.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        StartButton(task),
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text, [this.trailing]);

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: PageBody.inset,
      vertical: 4,
    ),
    child: Row(
      children: [
        Flexible(child: Text(text, style: context.texts.titleSmall)),
        const SizedBox(width: 8),
        if (trailing case final trailing?)
          Text(trailing, style: context.texts.bodySmall),
      ],
    ),
  );
}

/// A tinted block that stands out from the rest of the panel.
class _Block extends StatelessWidget {
  const _Block(this.child, {super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(0, 10, 0, 6),
    padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
    decoration: BoxDecoration(
      color: context.colors.surfaceContainer,
      borderRadius: BorderRadius.circular(10),
    ),
    child: child,
  );
}
