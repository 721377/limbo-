import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/models.dart';
import '../core/platform/tray_service.dart';
import '../core/platform/window_service.dart';
import '../core/ui/context_extensions.dart';
import '../features/focus/logic/focus_controller.dart';
import '../features/focus/ui/mini_timer.dart';
import '../features/panel/ui/panel_view.dart';
import 'app_info.dart';
import 'window_controller.dart';

/// Connects the app to the window and the tray, and shows the content for the
/// current shape of the window.
class AppHost extends ConsumerStatefulWidget {
  const AppHost({super.key, required this.full});

  /// The normal pages, which stay alive while the window is small. That way
  /// nothing typed there is lost.
  final Widget full;

  @override
  ConsumerState<AppHost> createState() => _AppHostState();
}

class _AppHostState extends ConsumerState<AppHost> {
  Size _fullSize = const Size(1080, 760);
  Brightness? _brightness;
  bool _connected = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_connect());
  }

  Future<void> _connect() async {
    final window = ref.read(windowServiceProvider);
    final l10n = context.l10n;
    final brightness = Theme.of(context).brightness;
    if (!_connected) {
      _connected = true;
      final controller = ref.read(windowControllerProvider.notifier);
      await window.initialize(
        onClose: controller.onClose,
        onBlur: controller.onBlur,
      );
      await ref
          .read(trayServiceProvider)
          .show(
            tooltip: AppInfo.name,
            onClick: controller.togglePanel,
            menu: [
              TrayMenuItem(
                label: l10n.openApp(AppInfo.name),
                onSelected: controller.openFull,
              ),
              TrayMenuItem(label: l10n.quit, onSelected: _quit),
            ],
          );
    }
    if (brightness != _brightness) {
      _brightness = brightness;
      await window.setBrightness(brightness);
    }
  }

  Future<void> _quit() async {
    await ref.read(focusControllerProvider.notifier).prepareToQuit();
    await ref.read(trayServiceProvider).remove();
    await ref.read(windowServiceProvider).destroy();
  }

  void _onPrompts(List<FocusPrompt>? previous, List<FocusPrompt> prompts) {
    final prompt = prompts.where((p) => _isNew(p, previous ?? [])).firstOrNull;
    if (prompt == null) return;
    final window = ref.read(windowControllerProvider);
    if (window.isShowing(WindowMode.full) ||
        window.isShowing(WindowMode.panel)) {
      return;
    }
    // Take the keyboard only if the user has just clicked Stop.
    final askedByUser =
        prompt is NextStepPrompt && prompt.outcome != SessionOutcome.completed;
    ref
        .read(windowControllerProvider.notifier)
        .openPanel(activate: askedByUser && window.visible);
  }

  /// A resume question that only got shorter is not new.
  bool _isNew(FocusPrompt prompt, List<FocusPrompt> previous) =>
      switch (prompt) {
        ResumePrompt(:final sessions) => !previous.any(
          (p) => p is ResumePrompt && p.sessions.length >= sessions.length,
        ),
        NextStepPrompt() => !previous.contains(prompt),
      };

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(focusControllerProvider, _onPrompts)
      ..listen(
        openSessionsProvider.select((open) => open.value?.length ?? 0),
        (_, count) =>
            ref.read(windowControllerProvider.notifier).setSessionCount(count),
      );
    final mode = ref.watch(windowControllerProvider.select((w) => w.mode));
    final isFull = mode == WindowMode.full;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (isFull) _fullSize = constraints.biggest;
        return Stack(
          fit: StackFit.expand,
          children: [
            Offstage(
              offstage: !isFull,
              child: TickerMode(
                enabled: isFull,
                child: ExcludeFocus(
                  excluding: !isFull,
                  // Keeps its layout while the window itself is small.
                  child: OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: _fullSize.width,
                    maxWidth: _fullSize.width,
                    minHeight: _fullSize.height,
                    maxHeight: _fullSize.height,
                    child: widget.full,
                  ),
                ),
              ),
            ),
            if (!isFull)
              _SmallWindow(
                // A new navigator for each shape, or the old page would stay.
                key: ValueKey(mode),
                child: mode == WindowMode.mini
                    ? const MiniTimer()
                    : const PanelView(),
              ),
          ],
        );
      },
    );
  }
}

/// Gives a small window its own navigator, for tooltips, menus and dialogs.
class _SmallWindow extends StatelessWidget {
  const _SmallWindow({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => HeroControllerScope.none(
    child: Navigator(
      onGenerateRoute: (_) => PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => child,
        transitionDuration: Duration.zero,
      ),
    ),
  );
}
