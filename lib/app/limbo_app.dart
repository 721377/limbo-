import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/models.dart';
import '../features/settings/data/settings_repository.dart';
import '../l10n/app_localizations.dart';
import 'app_host.dart';
import 'app_info.dart';
import 'app_shell.dart';
import 'theme.dart';

class LimboApp extends ConsumerWidget {
  const LimboApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    // Wait for the saved theme, or a dark window would first flash white.
    if (settings.isLoading && !settings.hasValue) {
      return const SizedBox.shrink();
    }
    return MaterialApp(
      title: AppInfo.name,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: switch (settings.value?.theme) {
        ThemePreference.light => ThemeMode.light,
        ThemePreference.dark => ThemeMode.dark,
        ThemePreference.system || null => ThemeMode.system,
      },
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // British English gives dd/mm dates and weeks that start on Monday.
      supportedLocales: const [Locale('en', 'GB')],
      builder: (_, pages) => AppHost(full: pages!),
      home: const AppShell(),
    );
  }
}
