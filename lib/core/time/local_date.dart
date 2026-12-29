import 'package:clock/clock.dart';

/// A calendar day without a time or time zone, such as a task's planned date.
class LocalDate implements Comparable<LocalDate> {
  const LocalDate(this.year, this.month, this.day);

  factory LocalDate.of(DateTime moment) {
    final local = moment.toLocal();
    return LocalDate(local.year, local.month, local.day);
  }

  factory LocalDate.today() => LocalDate.of(clock.now());

  /// Reads the `yyyy-mm-dd` form written by [toString].
  factory LocalDate.parse(String text) {
    final parts = text.split('-').map(int.parse).toList();
    return LocalDate(parts[0], parts[1], parts[2]);
  }

  final int year;
  final int month;
  final int day;

  LocalDate addDays(int days) {
    // UTC has no daylight saving changes, so every day has 24 hours.
    final moved = DateTime.utc(year, month, day + days);
    return LocalDate(moved.year, moved.month, moved.day);
  }

  int daysUntil(LocalDate other) => DateTime.utc(
    other.year,
    other.month,
    other.day,
  ).difference(DateTime.utc(year, month, day)).inDays;

  /// Midnight at the start of this day, in local time.
  DateTime toDateTime() => DateTime(year, month, day);

  @override
  int compareTo(LocalDate other) => toString().compareTo(other.toString());

  bool operator <(LocalDate other) => compareTo(other) < 0;
  bool operator >(LocalDate other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';
}
