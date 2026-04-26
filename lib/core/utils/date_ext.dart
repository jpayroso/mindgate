import 'package:intl/intl.dart';

extension DateOnlyExt on DateTime {
  DateTime get dateOnly => DateTime(year, month, day);

  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;

  /// Whole-day difference, ignoring time-of-day.
  int daysBetween(DateTime other) {
    final a = dateOnly;
    final b = other.dateOnly;
    return b.difference(a).inDays;
  }

  String get shortLabel => DateFormat('MMM d').format(this);
  String get weekdayLabel => DateFormat('EEE').format(this);
}
