import 'package:flutter_test/flutter_test.dart';
import 'package:limbo/core/database/models.dart';
import 'package:limbo/features/focus/logic/worked_time.dart';

const minute = Duration(minutes: 1);

void main() {
  final start = DateTime.utc(2026, 12, 17, 9);
  DateTime at(int minutes) => start.add(minute * minutes);
  WorkInterval work(int from, int to) => WorkInterval(at(from), at(to));

  group('workedTime', () {
    test('adds up stretches that do not overlap', () {
      expect(workedTime([work(0, 10), work(30, 35)]), minute * 15);
      expect(workedTime([]), Duration.zero);
    });

    test('counts overlapping time once, in any order', () {
      expect(workedTime([work(5, 20), work(0, 10)]), minute * 20);
      expect(workedTime([work(0, 60), work(10, 20)]), minute * 60);
      expect(workedTime([work(0, 10), work(10, 20)]), minute * 20);
      expect(workedTime([work(0, 10), work(0, 10)]), minute * 10);
    });

    test('counts only the part inside the period', () {
      final all = [work(0, 30), work(40, 50)];
      expect(workedTime(all, from: at(20)), minute * 20);
      expect(workedTime(all, to: at(45)), minute * 35);
      expect(workedTime(all, from: at(10), to: at(20)), minute * 10);
      expect(workedTime(all, from: at(31), to: at(39)), Duration.zero);
    });
  });

  group('runningInterval', () {
    FocusSession session({int accumulated = 0, DateTime? runningSince}) =>
        FocusSession(
          id: 's',
          taskId: 't',
          plannedMinutes: 25,
          startedAt: start,
          accumulatedSeconds: accumulated,
          runningSince: runningSince,
        );

    test('is the time since the last pause', () {
      final interval = runningInterval(
        session(accumulated: 600, runningSince: at(30)),
        at(35),
      )!;
      expect(interval.start, at(30));
      expect(interval.end, at(35));
    });

    test('ends when the planned time is over', () {
      final interval = runningInterval(
        session(accumulated: 600, runningSince: at(30)),
        at(90),
      )!;
      expect(interval.end, at(45));
    });

    test('is nothing during a pause or with the clock set back', () {
      expect(runningInterval(session(accumulated: 600), at(35)), isNull);
      expect(runningInterval(session(runningSince: at(30)), at(20)), isNull);
    });
  });
}
