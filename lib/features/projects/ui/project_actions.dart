import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/models.dart';
import '../../../core/ui/context_extensions.dart';
import '../data/project_repository.dart';
import 'project_form.dart';

/// The three answers to a project in limbo.
class LimboActions extends ConsumerWidget {
  const LimboActions({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final projects = ref.read(projectRepositoryProvider);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        OutlinedButton(
          onPressed: () => projects.resume(projectId),
          child: Text(l10n.resume),
        ),
        OutlinedButton(
          onPressed: () => projects.pause(projectId),
          child: Text(l10n.pause),
        ),
        OutlinedButton(
          onPressed: () => projects.archive(projectId),
          child: Text(l10n.archive),
        ),
      ],
    );
  }
}

class ProjectMenu extends ConsumerWidget {
  const ProjectMenu({super.key, required this.project});

  final Project project;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final projects = ref.read(projectRepositoryProvider);
    final status = project.status;
    return PopupMenuButton<VoidCallback>(
      tooltip: l10n.projectActions,
      icon: const Icon(Icons.more_horiz, size: 18),
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: () => showProjectForm(context, project: project),
          child: Text(l10n.edit),
        ),
        if (status != ProjectStatus.active)
          PopupMenuItem(
            value: () => projects.resume(project.id),
            child: Text(l10n.resume),
          ),
        if (status == ProjectStatus.active)
          PopupMenuItem(
            value: () => projects.pause(project.id),
            child: Text(l10n.pause),
          ),
        if (status != ProjectStatus.archived)
          PopupMenuItem(
            value: () => projects.archive(project.id),
            child: Text(l10n.archive),
          ),
      ],
    );
  }
}
