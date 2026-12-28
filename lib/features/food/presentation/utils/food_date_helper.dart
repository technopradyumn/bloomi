/// Helpers for passing the selected Food Diary calendar date across routes
/// and resolving the timestamp used when saving meal entries.
String formatFoodDateParam(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime? parseFoodDateParam(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return null;
  return DateTime(parsed.year, parsed.month, parsed.day);
}

/// Returns `DateTime.now()` when [targetDate] is null or matches today;
/// otherwise returns [targetDate] combined with the current time of day so the
/// meal is saved under the date selected on the Food Diary calendar.
DateTime resolveMealTimestamp(DateTime? targetDate) {
  final now = DateTime.now();
  if (targetDate == null) return now;
  if (targetDate.year == now.year &&
      targetDate.month == now.month &&
      targetDate.day == now.day) {
    return now;
  }
  return DateTime(
    targetDate.year,
    targetDate.month,
    targetDate.day,
    now.hour,
    now.minute,
    now.second,
  );
}

String appendFoodDateQuery(DateTime? date) {
  if (date == null) return '';
  return '&date=${formatFoodDateParam(date)}';
}
