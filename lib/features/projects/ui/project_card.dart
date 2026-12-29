import 'package:flutter/material.dart';

import '../../../core/time/local_date.dart';
import '../../../core/ui/context_extensions.dart';
import '../data/project_repository.dart';
import 'dashed_border.dart';
import 'project_actions.dart';
import 'project_dot.dart';

class ProjectCard extends StatelessWidget {
  const ProjectCard({
    super.key,
    required this.overview,
    required this.onOpen,
    this.inLimbo = false,
  });

  final ProjectOverview overview;
  final VoidCallback onOpen;
  final bool inLimbo;

  static const _radius = 10.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(_radius);
    final card = Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: inLimbo
            ? BorderSide.none
            : BorderSide(color: colors.outlineVariant),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 14),
          child: _buildContent(context),
        ),
      ),
    );
    if (!inLimbo) return card;
    return CustomPaint(
      foregroundPainter: DashedBorderPainter(
        color: colors.outline,
        radius: _radius,
      ),
      child: card,
    );
  }

  Widget _buildContent(BuildContext context) {
    final l10n = context.l10n;
    final project = overview.project;
    final small = context.texts.bodySmall;
    final days = LocalDate.of(
      project.lastActivityAt,
    ).daysUntil(LocalDate.today());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ProjectDot(color: project.color, size: 10, hollow: inLimbo),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: project.name,
                  children: [
                    const WidgetSpan(child: SizedBox(width: 8)),
                    TextSpan(text: '#${project.tag}', style: small),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.texts.titleMedium,
              ),
            ),
            ProjectMenu(project: project),
          ],
        ),
        const SizedBox(height: 6),
        _IconLine(
          icon: Icons.arrow_forward,
          label: l10n.nextStep,
          text: project.nextStep ?? l10n.noNextStep,
          style: project.nextStep == null ? small : context.texts.bodyMedium,
        ),
        if (overview.latestNote case final note? when note != project.nextStep)
          _IconLine(
            icon: Icons.history,
            label: l10n.latestNote,
            text: note,
            style: small,
          ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 14,
          children: [
            Text(l10n.openTasks(overview.openTaskCount), style: small),
            Text(l10n.activeDaysAgo(days), style: small),
          ],
        ),
        if (inLimbo) ...[
          const SizedBox(height: 14),
          LimboActions(projectId: project.id),
        ],
      ],
    );
  }
}

class _IconLine extends StatelessWidget {
  const _IconLine({
    required this.icon,
    required this.label,
    required this.text,
    required this.style,
  });

  final IconData icon;
  final String label;
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4, right: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Tooltip(
            message: label,
            child: Icon(icon, size: 14, semanticLabel: label),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
    ),
  );
}
