/// Работа с календарными датами без времени.
library;

DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

/// Ключ календарной даты `YYYY-MM-DD`.
String dateKey(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}

/// Разбирает `YYYY-MM-DD` в локальную полночь.
DateTime? parseDateKey(String? value) {
  if (value == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    return null;
  }
  final parsed = DateTime.tryParse(value);
  if (parsed == null) {
    return null;
  }
  final normalized = dateOnly(parsed);
  if (normalized.year != parsed.year ||
      normalized.month != parsed.month ||
      normalized.day != parsed.day) {
    return null;
  }
  return normalized;
}

int daysBetweenDates(DateTime from, DateTime to) {
  final start = dateOnly(from);
  final end = dateOnly(to);
  return end.difference(start).inDays;
}

DateTime addDays(DateTime value, int days) {
  return DateTime(value.year, value.month, value.day + days);
}

bool isSameDate(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;
