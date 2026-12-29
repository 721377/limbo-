import 'package:flutter_test/flutter_test.dart';
import 'package:limbo/core/database/models.dart';
import 'package:limbo/features/focus/logic/session_time.dart';

void main() {
  final start = DateTime.utc(2026, 12, 17, 9);
  DateTime at(int minutes, [int seconds = 0]) =>
      start.add(Duration(minutes: minutes, seconds: seconds));

  FocusSession session({int accumulated = 0, DateTime? runningSince}) =>
      FocusSession(
        id: 's',
        taskId: 't',
        plannedMinutes: 25,
        startedAt: start,
        accumulatedSeconds: accumulated,
        runningSince: runningSince,
      );

  test('a running session counts from its saved start', () {
    final running = session(runningSince: start);
    expect(focusedTime(running, at(10)), const Duration(minutes: 10));
    expect(timeLeft(running, at(10)), const Duration(minutes: 15));
  });

  test('a paused session does not count', () {
    final paused = session(accumulated: 600);
    expect(focusedTime(paused, at(10)), const Duration(minutes: 10));
    expect(focusedTime(paused, at(600)), const Duration(minutes: 10));
  });

  test('after a pause both stretches count, the pause does not', () {
    final resumed = session(accumulated: 600, runningSince: at(30));
    expect(focusedTime(resumed, at(35)), const Duration(minutes: 15));
  });

  test('never counts more than planned, or less than nothing left', () {
    final running = session(runningSince: start);
    expect(focusedTime(running, at(500)), const Duration(minutes: 25));
    expect(timeLeft(running, at(500)), Duration.zero);
  });

  test('setting the clock back does not remove focus time', () {
    final resumed = session(accumulated: 600, runningSince: at(30));
    expect(focusedTime(resumed, at(5)), const Duration(minutes: 10));
  });

  test('formats the countdown', () {
    expect(formatCountdown(const Duration(minutes: 25)), '25:00');
    expect(formatCountdown(const Duration(minutes: 5, seconds: 7)), '05:07');
    expect(formatCountdown(const Duration(milliseconds: 200)), '00:01');
    expect(formatCountdown(Duration.zero), '00:00');
    expect(formatCountdown(const Duration(minutes: 90)), '90:00');
  });
}
