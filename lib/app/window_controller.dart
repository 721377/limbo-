import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/change_queue.dart';
import '../core/platform/window_service.dart';

class WindowState {
  const WindowState(this.mode, {required this.visible});

  final WindowMode mode;
  final bool visible;

  bool isShowing(WindowMode mode) => visible && this.mode == mode;
}

final windowControllerProvider =
    NotifierProvider<WindowController, WindowState>(WindowController.new);

/// Decides which shape the window has and when it is hidden in the tray.
class WindowController extends Notifier<WindowState> {
  late WindowService _window;

  /// Each change has several native steps.
  final _changes = ChangeQueue();
  bool _panelOverMini = false;
  DateTime? _panelClosedAt;

  @override
  WindowState build() {
    _window = ref.watch(windowServiceProvider);
    return const WindowState(WindowMode.full, visible: true);
  }

  Future<void> openFull() => _show(WindowMode.full);

  Future<void> openMini() => _show(WindowMode.mini);

  Future<void> openPanel({bool activate = true}) {
    _panelOverMini = state.isShowing(WindowMode.mini);
    return _show(WindowMode.panel, activate: activate);
  }

  Future<void> togglePanel() async {
    if (state.isShowing(WindowMode.panel)) return closePanel();
    // Clicking the tray icon first takes the focus from an open panel, which
    // closes it. That click must not open it again.
    final closedAt = _panelClosedAt;
    if (closedAt != null &&
        clock.now().difference(closedAt) < const Duration(milliseconds: 400)) {
      return;
    }
    await openPanel();
  }

  Future<void> closePanel() async {
    _panelClosedAt = clock.now();
    if (_panelOverMini) {
      await _show(WindowMode.mini, activate: false);
    } else {
      await hide();
    }
  }

  Future<void> hide() => _changes.add(() async {
    await _window.hide();
    state = WindowState(state.mode, visible: false);
  });

  /// Makes room for the open sessions in the mini timer.
  Future<void> setSessionCount(int count) =>
      _changes.add(() => _window.setMiniRows(count.clamp(1, maxMiniRows)));

  /// For the close button of the window.
  void onClose() => hide();

  /// For when another window becomes active.
  void onBlur() {
    if (state.isShowing(WindowMode.panel) && !_changes.isChanging) closePanel();
  }

  Future<void> _show(WindowMode mode, {bool activate = true}) =>
      _changes.add(() async {
        // Hidden while it changes shape, so that no half-way state is seen.
        if (mode != state.mode && state.visible) await _window.hide();
        state = WindowState(mode, visible: true);
        await _window.show(mode, activate: activate);
      });
}
