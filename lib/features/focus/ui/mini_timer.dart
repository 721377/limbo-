import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/window_controller.dart';
import '../../../core/platform/window_service.dart';
import '../../../core/ui/context_extensions.dart';
import '../data/focus_repository.dart';
import '../logic/focus_controller.dart';
import 'focus_widgets.dart';

/// Only the tasks with their time left, pause and stop. Drag it to move it and
/// double-click it to open the app.
class MiniTimer extends ConsumerWidget {
  const MiniTimer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(openSessionsProvider).value ?? const [];
    return Material(
      color: context.colors.surface,
      child: sessions.isEmpty
          ? const _DragArea(child: SizedBox.expand())
          : Center(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final active in sessions)
                    _MiniRow(active, key: ValueKey(active.id)),
                ],
              ),
            ),
    );
  }
}

class _MiniRow extends StatelessWidget {
  const _MiniRow(this.active, {super.key});

  final ActiveSession active;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: miniRowHeight,
    child: Row(
      children: [
        Expanded(
          // Not around the buttons: waiting for a double click would delay
          // every click on them.
          child: _DragArea(
            child: Padding(
              padding: const EdgeInsets.only(left: 16, right: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      active.item.task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 10),
                  CountdownText(active.session),
                ],
              ),
            ),
          ),
        ),
        SessionButtons(active),
        const SizedBox(width: 8),
      ],
    ),
  );
}

class _DragArea extends ConsumerWidget {
  const _DragArea({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanStart: (_) => ref.read(windowServiceProvider).startDragging(),
    onDoubleTap: ref.read(windowControllerProvider.notifier).openFull,
    child: child,
  );
}
