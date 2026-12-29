import 'package:flutter_test/flutter_test.dart';
import 'package:limbo/core/time/local_date.dart';

void main() {
  test('is written as yyyy-mm-dd and read back', () {
    const date = LocalDate(2026, 3, 7);
    expect(date.toString(), '2026-03-07');
    expect(LocalDate.parse('2026-03-07'), date);
  });

  test('adds days across months, years and daylight saving changes', () {
    expect(
      const LocalDate(2026, 12, 31).addDays(1),
      const LocalDate(2027, 1, 1),
    );
    expect(
      const LocalDate(2028, 2, 28).addDays(1),
      const LocalDate(2028, 2, 29),
    );
    // Clocks change in Italy on 29 March and 25 October 2026.
    expect(
      const LocalDate(2026, 3, 28).addDays(2),
      const LocalDate(2026, 3, 30),
    );
    expect(
      const LocalDate(2026, 10, 24).daysUntil(const LocalDate(2026, 10, 26)),
      2,
    );
  });

  test('uses the local day of a UTC moment', () {
    final localEvening = DateTime(2026, 5, 4, 23, 59);
    expect(LocalDate.of(localEvening.toUtc()), const LocalDate(2026, 5, 4));
  });

  test('compares by day', () {
    const a = LocalDate(2026, 9, 30);
    const b = LocalDate(2026, 10, 1);
    expect(a < b, isTrue);
    expect(b > a, isTrue);
  });
}
