import 'dart:ui';

import 'package:tray_manager/tray_manager.dart';

import '../tray_service.dart';

class WindowsTrayService with TrayListener implements TrayService {
  VoidCallback? _onClick;

  @override
  Future<void> show({
    required String tooltip,
    required VoidCallback onClick,
    required List<TrayMenuItem> menu,
  }) async {
    _onClick = onClick;
    trayManager.addListener(this);
    await trayManager.setIcon('assets/tray_icon.ico');
    await trayManager.setToolTip(tooltip);
    await trayManager.setContextMenu(
      Menu(
        items: [
          for (final item in menu)
            MenuItem(label: item.label, onClick: (_) => item.onSelected()),
        ],
      ),
    );
  }

  @override
  Future<void> remove() => trayManager.destroy();

  @override
  void onTrayIconMouseDown() => _onClick?.call();

  @override
  void onTrayIconRightMouseDown() => trayManager.popUpContextMenu(
    // Without this the menu stays open after a click elsewhere.
    // ignore: deprecated_member_use
    bringAppToFront: true,
  );
}
