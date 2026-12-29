import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation.dart';
import '../../../core/ui/async_view.dart';
import '../../../core/ui/context_extensions.dart';
import '../../../core/ui/page_body.dart';
import '../../../core/ui/section.dart';
import '../data/project_repository.dart';
import '../logic/project_board.dart';
import 'project_card.dart';
import 'project_form.dart';

class ProjectsPage extends ConsumerWidget {
  const ProjectsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(newItemRequestProvider, (_, _) => showProjectForm(context));
    final l10n = context.l10n;
    return AsyncView(
      value: ref.watch(projectBoardProvider),
      builder: (board) => board.isEmpty
          ? const _EmptyProjects()
          : PageBody(
              maxWidth: 820,
              children: [
                Row(
                  children: [
                    Expanded(child: PageTitle(l10n.projectsTitle)),
                    const _NewProjectButton(),
                    const SizedBox(width: PageBody.inset),
                  ],
                ),
                const SizedBox(height: 28),
                if (board.inLimbo.isNotEmpty)
                  Section(
                    title: l10n.groupInLimbo,
                    hint: l10n.groupInLimboHint(limboAfter.inDays),
                    children: [_ProjectGrid(board.inLimbo, inLimbo: true)],
                  ),
                if (board.active.isNotEmpty)
                  Section(
                    title: l10n.groupActive,
                    children: [_ProjectGrid(board.active)],
                  ),
                if (board.paused.isNotEmpty)
                  Section(
                    title: l10n.groupPaused,
                    children: [_ProjectGrid(board.paused)],
                  ),
                if (board.archived.isNotEmpty)
                  Section(
                    title: l10n.groupArchived,
                    trailing: '${board.archived.length}',
                    collapsible: true,
                    initiallyOpen: false,
                    children: [_ProjectGrid(board.archived)],
                  ),
              ],
            ),
    );
  }
}

class _NewProjectButton extends StatelessWidget {
  const _NewProjectButton();

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Ctrl+N',
    child: FilledButton.icon(
      onPressed: () => showProjectForm(context),
      icon: const Icon(Icons.add, size: 18),
      label: Text(context.l10n.newProject),
    ),
  );
}

class _EmptyProjects extends StatelessWidget {
  const _EmptyProjects();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.projectsEmptyTitle, style: context.texts.headlineSmall),
            const SizedBox(height: 6),
            Text(
              l10n.projectsEmptyBody,
              textAlign: TextAlign.center,
              style: context.texts.bodySmall,
            ),
            const SizedBox(height: 16),
            const _NewProjectButton(),
          ],
        ),
      ),
    );
  }
}

/// Cards in as many equal columns as fit, each as tall as its content.
class _ProjectGrid extends ConsumerWidget {
  const _ProjectGrid(this.projects, {this.inLimbo = false});

  final List<ProjectOverview> projects;
  final bool inLimbo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const gap = 12.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PageBody.inset),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = (constraints.maxWidth / 340).floor().clamp(1, 3);
          final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final overview in projects)
                SizedBox(
                  key: ValueKey(overview.project.id),
                  width: width.floorToDouble(),
                  child: ProjectCard(
                    overview: overview,
                    inLimbo: inLimbo,
                    onOpen: () => ref
                        .read(navigationProvider.notifier)
                        .go(ProjectDestination(overview.project.id)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
