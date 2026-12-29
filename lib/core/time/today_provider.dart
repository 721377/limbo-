import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local_date.dart';

/// The current day. It changes while the app is open, because the app can run
/// for days at a time.
final todayProvider = NotifierProvider<TodayNotifier, LocalDate>(
  TodayNotifier.new,
);

class TodayNotifier extends Notifier<LocalDate> {
  @override
  LocalDate build() {
    // A timer set for midnight would be late if the PC sleeps, so check often.
    final timer = Timer.periodic(const Duration(minutes: 1), (_) => refresh());
    final lifecycle = AppLifecycleListener(onResume: refresh);
    ref.onDispose(() {
      timer.cancel();
      lifecycle.dispose();
    });
    return LocalDate.today();
  }

  void refresh() => state = LocalDate.today();
}
