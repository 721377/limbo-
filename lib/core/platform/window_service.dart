import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'windows/windows_window_service.dart';

/// The shapes of the one app window.
enum WindowMode {
  /// The normal window.
  full,

  /// The small timer that stays above other windows.
  mini,

  /// The panel above the taskbar, opened from the tray icon.
  panel,
}

/// The mini timer shows this many tasks. With more tasks it scrolls.
const maxMiniRows = 4;

const miniRowHeight = 44.0;

/// The size of the mini timer with [rows] tasks.
Size miniSize(int rows) => Size(320, 12 + miniRowHeight * rows);

abstract interface class WindowService {
  /// Takes over the close button: it calls [onClose] and nothing else.
  /// [onBlur] is called when another window becomes active.
  Future<void> initialize({
    required VoidCallback onClose,
    required VoidCallback onBlur,
  });

  /// Without [activate] the keyboard stays with the app the user is in.
  Future<void> show(WindowMode mode, {bool activate = true});

  /// Changes the height of the mini timer, now or for the next time.
  Future<void> setMiniRows(int rows);

  Future<void> hide();

  /// Moves the window with the mouse until the button is released.
  Future<void> startDragging();

  /// The color of the title bar.
  Future<void> setBrightness(Brightness brightness);

  /// Closes the window and ends the app.
  Future<void> destroy();
}

final windowServiceProvider = Provider<WindowService>(
  (ref) => WindowsWindowService(),
);
