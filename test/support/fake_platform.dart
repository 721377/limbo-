import 'dart:ui';

import 'package:limbo/core/platform/tray_service.dart';
import 'package:limbo/core/platform/window_service.dart';

class FakeWindow implements WindowService {
  /// Null while the window is hidden.
  WindowMode? shown = WindowMode.full;
  bool activated = true;
  bool destroyed = false;
  int miniRows = 1;
  VoidCallback onClose = () {};
  VoidCallback onBlur = () {};

  @override
  Future<void> initialize({
    required VoidCallback onClose,
    required VoidCallback onBlur,
  }) async {
    this.onClose = onClose;
    this.onBlur = onBlur;
  }

  @override
  Future<void> show(WindowMode mode, {bool activate = true}) async {
    shown = mode;
    activated = activate;
  }

  @override
  Future<void> setMiniRows(int rows) async => miniRows = rows;

  @override
  Future<void> hide() async => shown = null;

  @override
  Future<void> startDragging() async {}

  @override
  Future<void> setBrightness(Brightness brightness) async {}

  @override
  Future<void> destroy() async => destroyed = true;
}

class FakeTray implements TrayService {
  VoidCallback click = () {};
  List<TrayMenuItem> _menu = [];
  bool removed = false;

  void select(String label) =>
      _menu.singleWhere((item) => item.label == label).onSelected();

  @override
  Future<void> show({
    required String tooltip,
    required VoidCallback onClick,
    required List<TrayMenuItem> menu,
  }) async {
    click = onClick;
    _menu = menu;
  }

  @override
  Future<void> remove() async => removed = true;
}
