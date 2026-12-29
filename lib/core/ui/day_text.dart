import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../time/local_date.dart';
import 'context_extensions.dart';

/// `Today`, `Tomorrow`, `Yesterday`, or a date such as `Thu 17 Dec`.
String dayText(BuildContext context, LocalDate date) {
  final today = LocalDate.today();
  final l10n = context.l10n;
  return switch (today.daysUntil(date)) {
    0 => l10n.dayToday,
    1 => l10n.dayTomorrow,
    -1 => l10n.dayYesterday,
    _ => DateFormat(
      date.year == today.year ? 'EEE d MMM' : 'd MMM y',
      _locale(context),
    ).format(date.toDateTime()),
  };
}

/// The full day, such as `Thursday 17 December`.
String longDayText(BuildContext context, LocalDate date) =>
    DateFormat('EEEE d MMMM', _locale(context)).format(date.toDateTime());

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toString();
