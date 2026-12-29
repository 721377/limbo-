import '../../../core/database/models.dart';

/// The lengths of a focus session that the app offers, in minutes.
const commonMinutes = [15, 25, 45, 60, 90];

// All results come from the saved timestamps, so they stay right if the app is
// busy, hidden or restarted.

/// Focus time so far, without pauses and never more than planned.
Duration focusedTime(FocusSession session, DateTime now) {
  final planned = Duration(minutes: session.plannedMinutes);
  final since = session.runningSince;
  var total = Duration(seconds: session.accumulatedSeconds);
  // The clock can be set back while a session runs.
  if (since != null && now.isAfter(since)) total += now.difference(since);
  return total > planned ? planned : total;
}

Duration timeLeft(FocusSession session, DateTime now) =>
    Duration(minutes: session.plannedMinutes) - focusedTime(session, now);

/// `18:24`, or `90:00` for sessions of more than an hour.
String formatCountdown(Duration left) {
  // Rounded up, so that a session starts at 25:00 and ends at 00:00.
  final seconds = (left.inMilliseconds / 1000).ceil();
  final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
  return '$minutes:${(seconds % 60).toString().padLeft(2, '0')}';
}
