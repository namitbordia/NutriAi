/// Turns a date into text like 2026-11-27 (used as the key in the database).
String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Number of days in a row (ending today or yesterday) with at least one meal logged.
int currentStreak(Set<String> loggedDates) {
  var day = DateTime.now();
  if (!loggedDates.contains(dateKey(day))) {
    day = day.subtract(const Duration(days: 1));
  }
  var count = 0;
  while (loggedDates.contains(dateKey(day))) {
    count++;
    day = day.subtract(const Duration(days: 1));
  }
  return count;
}

/// 1.0 -> "1", 1.5 -> "1.5"
String prettyNumber(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
