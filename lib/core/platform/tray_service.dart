import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'windows/windows_tray_service.dart';

class TrayMenuItem {
  const TrayMenuItem({required this.label, required this.onSelected});

  final String label;
  final VoidCallback onSelected;
}

/// The icon next to the clock, or in the hidden icons of the taskbar.
abstract interface class TrayService {
  Future<void> show({
    required String tooltip,
    required VoidCallback onClick,
    required List<TrayMenuItem> menu,
  });

  Future<void> remove();
}

final trayServiceProvider = Provider<TrayService>(
  (ref) => WindowsTrayService(),
);
