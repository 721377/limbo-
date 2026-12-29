import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/platform/window_service.dart';
import '../features/focus/logic/focus_controller.dart';
import '../features/focus/ui/focus_bar.dart';
import '../features/projects/ui/project_page.dart';
import '../features/projects/ui/projects_page.dart';
import '../features/today/logic/today_board.dart';
import '../features/today/ui/today_page.dart';
import 'navigation.dart';
import 'sidebar.dart';
import 'window_controller.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  @override
  void initState() {
    super.initState();
    // Not a Shortcuts widget, because these must work when nothing has focus.
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        ref.read(windowControllerProvider).mode != WindowMode.full) {
      return false;
    }
    final dialogOpen = !(ModalRoute.of(context)?.isCurrent ?? true);
    if (dialogOpen) return false;

    final navigation = ref.read(navigationProvider.notifier);
    final keyboard = HardwareKeyboard.instance;
    // AltGr is reported as Ctrl+Alt, so Alt must not be down.
    if (keyboard.isControlPressed && !keyboard.isAltPressed) {
      switch (event.logicalKey) {
        case LogicalKeyboardKey.digit1:
          navigation.go(const TodayDestination());
        case LogicalKeyboardKey.digit2:
          navigation.go(const ProjectsDestination());
        case LogicalKeyboardKey.keyN:
          ref.read(newItemRequestProvider.notifier).send();
        default:
          return false;
      }
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape &&
        !ref.read(focusControllerProvider).any((p) => p is NextStepPrompt) &&
        ref.read(navigationProvider) is ProjectDestination) {
      navigation.go(const ProjectsDestination());
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(reviewDueProvider, (_, due) {
      if (due) {
        ref.read(navigationProvider.notifier).go(const TodayDestination());
      }
    });
    final destination = ref.watch(navigationProvider);
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Sidebar(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: switch (destination) {
                    TodayDestination() => const TodayPage(),
                    ProjectsDestination() => const ProjectsPage(),
                    ProjectDestination(:final projectId) => ProjectPage(
                      key: ValueKey(projectId),
                      projectId: projectId,
                    ),
                  },
                ),
                const FocusBar(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
