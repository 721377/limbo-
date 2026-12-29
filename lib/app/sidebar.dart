import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/models.dart';
import '../core/ui/context_extensions.dart';
import '../core/ui/hover_surface.dart';
import '../features/projects/logic/project_board.dart';
import '../features/projects/ui/project_dot.dart';
import '../features/settings/data/settings_repository.dart';
import '../l10n/app_localizations.dart';
import 'app_info.dart';
import 'navigation.dart';

/// Pages and active projects. In a narrow window only the icons remain.
class Sidebar extends ConsumerWidget {
  const Sidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final narrow = MediaQuery.sizeOf(context).width < 720;
    final destination = ref.watch(navigationProvider);
    final go = ref.read(navigationProvider.notifier).go;
    final projects = [
      for (final item in ref.watch(projectsProvider).value ?? const [])
        if (item.project.status == ProjectStatus.active) item.project,
    ];

    return Container(
      width: narrow ? 52 : 232,
      color: context.colors.surfaceContainer,
      padding: const EdgeInsets.fromLTRB(8, 18, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!narrow)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 18),
              child: Text(AppInfo.name, style: context.texts.headlineSmall),
            ),
          _PageItem(
            icon: Icons.wb_twilight,
            label: l10n.navToday,
            shortcut: 'Ctrl+1',
            narrow: narrow,
            selected: destination is TodayDestination,
            onTap: () => go(const TodayDestination()),
          ),
          const SizedBox(height: 2),
          _PageItem(
            icon: Icons.grid_view_outlined,
            label: l10n.navProjects,
            shortcut: 'Ctrl+2',
            narrow: narrow,
            selected:
                destination is ProjectsDestination ||
                narrow && destination is ProjectDestination,
            onTap: () => go(const ProjectsDestination()),
          ),
          Expanded(
            child: narrow
                ? const SizedBox.shrink()
                : ListView(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    children: [
                      for (final project in projects)
                        HoverSurface(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          selected:
                              destination is ProjectDestination &&
                              destination.projectId == project.id,
                          onTap: () => go(ProjectDestination(project.id)),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 18,
                                child: Center(
                                  child: ProjectDot(
                                    color: project.color,
                                    hollow: isInLimbo(project, clock.now()),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  project.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          _ThemeSwitch(narrow: narrow),
        ],
      ),
    );
  }
}

class _PageItem extends StatelessWidget {
  const _PageItem({
    required this.icon,
    required this.label,
    required this.shortcut,
    required this.narrow,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String shortcut;
  final bool narrow;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      this.icon,
      size: 18,
      color: selected ? context.colors.onSurface : null,
    );
    return Tooltip(
      message: '$label ($shortcut)',
      child: HoverSurface(
        selected: selected,
        padding: EdgeInsets.symmetric(horizontal: narrow ? 0 : 10, vertical: 6),
        onTap: onTap,
        child: narrow
            ? Center(child: icon)
            : Row(
                children: [
                  icon,
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Light, Dark or the Windows setting.
class _ThemeSwitch extends ConsumerWidget {
  const _ThemeSwitch({required this.narrow});

  final bool narrow;

  static String _name(AppLocalizations l10n, ThemePreference theme) =>
      switch (theme) {
        ThemePreference.light => l10n.themeLight,
        ThemePreference.dark => l10n.themeDark,
        ThemePreference.system => l10n.themeSystem,
      };

  static const _order = [
    ThemePreference.light,
    ThemePreference.dark,
    ThemePreference.system,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.colors;
    final current =
        ref.watch(settingsProvider).value?.theme ?? ThemePreference.system;
    final choose = ref.read(settingsRepositoryProvider).setTheme;

    if (narrow) {
      return PopupMenuButton<ThemePreference>(
        tooltip: l10n.theme,
        icon: const Icon(Icons.contrast, size: 18),
        initialValue: current,
        onSelected: choose,
        itemBuilder: (_) => [
          for (final theme in _order)
            PopupMenuItem(value: theme, child: Text(_name(l10n, theme))),
        ],
      );
    }
    return Semantics(
      label: l10n.theme,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            for (final theme in _order)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: theme == current,
                  child: Material(
                    color: theme == current
                        ? colors.surface
                        : Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                      side: theme == current
                          ? BorderSide(color: colors.outlineVariant)
                          : BorderSide.none,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () => choose(theme),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          _name(l10n, theme),
                          textAlign: TextAlign.center,
                          style: theme == current
                              ? context.texts.labelMedium
                              : context.texts.labelSmall,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
