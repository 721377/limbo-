import 'dart:ffi' hide Size;

import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

import '../window_service.dart';

class WindowsWindowService with WindowListener implements WindowService {
  static const _fullSize = Size(1080, 760);
  static const _fullMinimum = Size(480, 480);

  /// window_manager cannot remove a maximum, so this is larger than any screen.
  static const _noMaximum = Size(30000, 30000);
  static const _panelSize = Size(360, 560);

  /// Space between a small window and the edges of the screen.
  static const _margin = 12.0;

  VoidCallback? _onClose;
  VoidCallback? _onBlur;
  WindowMode _mode = WindowMode.full;
  Rect? _fullBounds;
  bool _fullMaximized = false;
  Offset? _miniPosition;
  int _miniRows = 1;

  @override
  Future<void> initialize({
    required VoidCallback onClose,
    required VoidCallback onBlur,
  }) async {
    _onClose = onClose;
    _onBlur = onBlur;
    await windowManager.ensureInitialized();
    // Also creates what setSkipTaskbar needs. Without it that call crashes.
    await windowManager.waitUntilReadyToShow();
    windowManager.addListener(this);
    await windowManager.setPreventClose(true);
    await windowManager.setMinimumSize(_fullMinimum);
  }

  @override
  void onWindowClose() => _onClose?.call();

  @override
  void onWindowBlur() => _onBlur?.call();

  @override
  Future<void> show(WindowMode mode, {bool activate = true}) async {
    if (mode != _mode) {
      await _rememberPlace();
      _mode = mode;
      await _withoutTakingFocus(
        () => switch (mode) {
          WindowMode.full => _shapeFull(),
          WindowMode.mini => _shapeSmall(
            miniSize(_miniRows),
            at: _miniPosition,
          ),
          WindowMode.panel => _shapeSmall(_panelSize),
        },
      );
    }
    if (activate) {
      await windowManager.show();
      await windowManager.focus();
    } else {
      await _showWithoutActivating();
    }
  }

  @override
  Future<void> setMiniRows(int rows) async {
    final growth = miniSize(rows).height - miniSize(_miniRows).height;
    _miniRows = rows;
    if (growth == 0) return;
    // The mini timer is usually near the taskbar, so it grows upwards. At the
    // top of the screen it must not leave it.
    Offset moved(Offset from) => Offset(
      from.dx,
      from.dy >= 0 && from.dy < growth ? 0 : from.dy - growth,
    );
    if (_mode == WindowMode.mini) {
      await _withoutTakingFocus(() async {
        final position = await windowManager.getPosition();
        await _fixSize(miniSize(rows));
        await windowManager.setPosition(moved(position));
      });
    } else if (_miniPosition case final position?) {
      _miniPosition = moved(position);
    }
  }

  @override
  Future<void> hide() => windowManager.hide();

  @override
  Future<void> startDragging() => windowManager.startDragging();

  @override
  Future<void> setBrightness(Brightness brightness) =>
      windowManager.setBrightness(brightness);

  @override
  Future<void> destroy() => windowManager.destroy();

  Future<void> _rememberPlace() async {
    switch (_mode) {
      case WindowMode.full:
        _fullMaximized = await windowManager.isMaximized();
        if (_fullMaximized) await windowManager.unmaximize();
        _fullBounds = await windowManager.getBounds();
      case WindowMode.mini:
        _miniPosition = await windowManager.getPosition();
      case WindowMode.panel:
        break;
    }
  }

  Future<void> _shapeFull() async {
    await windowManager.setAlwaysOnTop(false);
    await windowManager.setSkipTaskbar(false);
    await windowManager.setTitleBarStyle(TitleBarStyle.normal);
    await windowManager.setMaximumSize(_noMaximum);
    await windowManager.setMinimumSize(_fullMinimum);
    if (_fullBounds case final bounds?) {
      await windowManager.setBounds(bounds);
    } else {
      await windowManager.setSize(_fullSize);
      await windowManager.center();
    }
    if (_fullMaximized) await windowManager.maximize();
  }

  Future<void> _shapeSmall(Size size, {Offset? at}) async {
    await windowManager.setTitleBarStyle(
      TitleBarStyle.hidden,
      windowButtonVisibility: false,
    );
    await _fixSize(size);
    if (at != null) {
      await windowManager.setPosition(at);
    } else {
      await windowManager.setAlignment(Alignment.bottomRight);
      final corner = await windowManager.getPosition();
      await windowManager.setPosition(corner - const Offset(_margin, _margin));
    }
    await windowManager.setSkipTaskbar(true);
    await windowManager.setAlwaysOnTop(true);
  }

  /// Equal limits keep the size fixed. A window that is not resizable would
  /// lose its shadow and round corners.
  Future<void> _fixSize(Size size) async {
    await windowManager.setMinimumSize(size);
    await windowManager.setMaximumSize(size);
    await windowManager.setSize(size);
  }

  /// window_manager activates the window whenever it moves or resizes it, even
  /// while it is hidden. Then the keys that the user types in another app would
  /// be lost. Windows does not do that to a window with this style.
  Future<void> _withoutTakingFocus(Future<void> Function() change) async {
    const extendedStyle = -20;
    const noActivate = 0x08000000;
    final window = await windowManager.getId();
    _setWindowLong(
      window,
      extendedStyle,
      _getWindowLong(window, extendedStyle) | noActivate,
    );
    try {
      await change();
    } finally {
      _setWindowLong(
        window,
        extendedStyle,
        _getWindowLong(window, extendedStyle) & ~noActivate,
      );
    }
  }

  /// window_manager always activates the window that it shows.
  Future<void> _showWithoutActivating() async {
    const showNoActivate = 4;
    _showWindow(await windowManager.getId(), showNoActivate);
  }
}

final _user32 = DynamicLibrary.open('user32.dll');

final _showWindow = _user32
    .lookupFunction<Int32 Function(IntPtr, Int32), int Function(int, int)>(
      'ShowWindow',
    );

final _getWindowLong = _user32
    .lookupFunction<IntPtr Function(IntPtr, Int32), int Function(int, int)>(
      'GetWindowLongPtrW',
    );

final _setWindowLong = _user32
    .lookupFunction<
      IntPtr Function(IntPtr, Int32, IntPtr),
      int Function(int, int, int)
    >('SetWindowLongPtrW');
