import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/models.dart';
import '../../../core/ui/context_extensions.dart';
import '../../../l10n/app_localizations.dart';
import '../data/focus_repository.dart';
import '../logic/focus_controller.dart';
import '../logic/session_time.dart';

/// `1 h 24 min`, or `24 min` for less than an hour.
String durationText(AppLocalizations l10n, Duration time) => time.inHours == 0
    ? l10n.durationMinutes(time.inMinutes)
    : l10n.durationHours(time.inHours, time.inMinutes % 60);

/// The time left of a session, such as `18:24`.
class CountdownText extends ConsumerWidget {
  const CountdownText(this.session, {super.key, this.style});

  final FocusSession session;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (session.runningSince != null) ref.watch(secondsProvider);
    return Text(
      formatCountdown(timeLeft(session, clock.now())),
      style: (style ?? context.texts.titleMedium)?.copyWith(
        // Digits of equal width, so that the text does not move each second.
        fontFeatures: const [FontFeature.tabularFigures()],
        color: session.runningSince == null
            ? context.colors.onSurfaceVariant
            : null,
      ),
    );
  }
}

/// Pause or resume, and stop.
class SessionButtons extends ConsumerWidget {
  const SessionButtons(this.active, {super.key});

  final ActiveSession active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final focus = ref.read(focusControllerProvider.notifier);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: active.isRunning ? l10n.pauseFocus : l10n.resumeFocus,
          icon: Icon(
            active.isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
            size: 20,
          ),
          onPressed: () => focus.togglePause(active.id),
        ),
        IconButton(
          tooltip: l10n.stopFocus,
          icon: const Icon(Icons.stop_rounded, size: 20),
          onPressed: () => focus.stop(active.id),
        ),
      ],
    );
  }
}
