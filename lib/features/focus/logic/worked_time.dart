import '../../../core/database/models.dart';
import 'session_time.dart';

/// A stretch of focus time without a pause.
class WorkInterval {
  const WorkInterval(this.start, this.end);

  final DateTime start;
  final DateTime end;
}

/// The time covered by [intervals] between [from] and [to]. Tasks can run at
/// the same time, so time in more than one interval counts once.
Duration workedTime(
  Iterable<WorkInterval> intervals, {
  DateTime? from,
  DateTime? to,
}) {
  final sorted = intervals.toList()..sort((a, b) => a.start.compareTo(b.start));
  var total = Duration.zero;
  var countedUntil = from;
  for (final interval in sorted) {
    var start = interval.start;
    var end = interval.end;
    if (countedUntil != null && start.isBefore(countedUntil)) {
      start = countedUntil;
    }
    if (to != null && end.isAfter(to)) end = to;
    if (!end.isAfter(start)) continue;
    total += end.difference(start);
    countedUntil = end;
  }
  return total;
}

/// The stretch that is running now, which is not saved yet. Null if there is
/// none. It ends at the latest when the planned time is over.
WorkInterval? runningInterval(FocusSession session, DateTime now) {
  final since = session.runningSince;
  if (since == null) return null;
  final length =
      focusedTime(session, now) - Duration(seconds: session.accumulatedSeconds);
  return length > Duration.zero ? WorkInterval(since, since.add(length)) : null;
}
