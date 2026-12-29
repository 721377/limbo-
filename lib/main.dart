import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:windows_single_instance/windows_single_instance.dart';

import 'app/app_info.dart';
import 'app/limbo_app.dart';
import 'app/window_controller.dart';

Future<void> main(List<String> arguments) async {
  WidgetsFlutterBinding.ensureInitialized();
  final container = ProviderContainer();
  // Starting the app again shows the window of the one that is running.
  await WindowsSingleInstance.ensureSingleInstance(
    arguments,
    AppInfo.dataFolder,
    bringWindowToFront: false,
    onSecondWindow: (_) =>
        container.read(windowControllerProvider.notifier).openFull(),
  );
  runApp(
    UncontrolledProviderScope(container: container, child: const LimboApp()),
  );
}
