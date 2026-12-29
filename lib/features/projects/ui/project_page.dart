import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation.dart';
import '../../../core/database/models.dart';
import '../../../core/time/local_date.dart';
import '../../../core/ui/async_view.dart';
import '../../../core/ui/context_extensions.dart';
import '../../../core/ui/day_text.dart';
import '../../../core/ui/page_body.dart';
import '../../../core/ui/section.dart';
import '../../focus/logic/time_spent.dart';
import '../../focus/ui/focus_widgets.dart';
import '../../tasks/data/task_repository.dart';
import '../../tasks/logic/task_providers.dart';
import '../../tasks/ui/add_task_field.dart';
import '../../tasks/ui/task_row.dart';
import '../data/project_repository.dart';
import '../logic/project_board.dart';
import 'project_actions.dart';
import 'project_dot.dart';

class ProjectPage extends ConsumerStatefulWidget {
  const ProjectPage({super.key, required this.projectId});

  final String projectId;

  @override
  ConsumerState<ProjectPage> createState() => _ProjectPageState();
}

class _ProjectPageState extends ConsumerState<ProjectPage> {
  final _addFocus = FocusNode();

  @override
  void dispose() {
    _addFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(newItemRequestProvider, (_, _) => _addFocus.requestFocus());
    return AsyncView(
      value: ref.watch(projectProvider(widget.projectId)),
      builder: (overview) => overview == null
          ? const SizedBox.shrink()
          : _buildPage(context, overview),
    );
  }

  Widget _buildPage(BuildContext context, ProjectOverview overview) {
    final l10n = context.l10n;
    final project = overview.project;
    final tasks = ref.watch(projectTasksProvider(project.id)).value ?? const [];
    final inLimbo = isInLimbo(project, clock.now());
    return PageBody(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: PageBody.inset, top: 12),
              child: ProjectDot(
                color: project.color,
                size: 14,
                hollow: inLimbo,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(child: PageTitle(project.name)),
            const SizedBox(width: 8),
            ProjectMenu(project: project),
          ],
        ),
        const SizedBox(height: 16),
        _Properties(project: project, inLimbo: inLimbo),
        if (inLimbo) ...[
          const SizedBox(height: 12),
          PageNote(l10n.groupInLimboHint(limboAfter.inDays)),
          Padding(
            padding: const EdgeInsets.all(PageBody.inset),
            child: LimboActions(projectId: project.id),
          ),
        ],
        const SizedBox(height: 20),
        _WhereWasI(overview: overview),
        const SizedBox(height: 32),
        Section(
          title: l10n.projectTasks,
          trailing: '${tasks.length}',
          children: [
            if (tasks.isEmpty) PageNote(l10n.projectTasksEmpty),
            for (final item in tasks)
              TaskRow(
                key: ValueKey(item.task.id),
                item: item,
                showProject: false,
              ),
            AddTaskField(
              hint: l10n.addProjectTask,
              focusNode: _addFocus,
              onAdd: (title) async {
                await ref
                    .read(taskRepositoryProvider)
                    .create(title: title, projectId: project.id);
                return true;
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _Properties extends ConsumerWidget {
  const _Properties({required this.project, required this.inLimbo});

  final Project project;
  final bool inLimbo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final spent = watchTimeSpent(ref, project.id);
    final status = switch (project.status) {
      ProjectStatus.active when inLimbo => l10n.groupInLimbo,
      ProjectStatus.active => l10n.groupActive,
      ProjectStatus.paused => l10n.groupPaused,
      ProjectStatus.archived => l10n.groupArchived,
    };
    final properties = [
      (l10n.projectStatus, status),
      (l10n.projectTag, '#${project.tag}'),
      (
        l10n.lastActivity,
        dayText(context, LocalDate.of(project.lastActivityAt)),
      ),
      (
        l10n.focusTime,
        l10n.focusTimeBoth(
          durationText(l10n, spent.today),
          durationText(l10n, spent.total),
        ),
      ),
      if (project.folderPath case final folder?) (l10n.projectFolder, folder),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PageBody.inset),
      child: Column(
        children: [
          for (final (name, value) in properties)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(name, style: context.texts.bodySmall),
                  ),
                  Expanded(child: SelectableText(value)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The next step and the latest note, so that work can continue at once.
class _WhereWasI extends StatelessWidget {
  const _WhereWasI({required this.overview});

  final ProjectOverview overview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final nextStep = overview.project.nextStep;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: PageBody.inset),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.nextStep, style: context.texts.titleSmall),
          const SizedBox(height: 4),
          if (nextStep == null)
            Text(l10n.noNextStep, style: context.texts.bodySmall)
          else
            SelectableText(nextStep, style: context.texts.titleLarge),
          if (overview case ProjectOverview(
            :final latestNote?,
            :final latestNoteAt?,
          ) when latestNote != nextStep) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Text(l10n.latestNote, style: context.texts.titleSmall),
                const SizedBox(width: 10),
                Text(
                  dayText(context, LocalDate.of(latestNoteAt)),
                  style: context.texts.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 4),
            SelectableText(latestNote),
          ],
        ],
      ),
    );
  }
}
