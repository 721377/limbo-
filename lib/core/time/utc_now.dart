import 'package:clock/clock.dart';

/// The current moment as stored in the database.
DateTime utcNow() => clock.now().toUtc();
