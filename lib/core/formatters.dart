/// Форматирование дат и текста для интерфейса и PDF.
library;

String formatDate(DateTime? date) {
  if (date == null) {
    return 'не установлена';
  }
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day.$month.${date.year}';
}

String formatDateOrDash(DateTime? date) =>
    date == null ? '—' : formatDate(date);

String formatDateIso(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

String formatDateTimeIso(DateTime date) {
  final utc = date.toUtc();
  final month = utc.month.toString().padLeft(2, '0');
  final day = utc.day.toString().padLeft(2, '0');
  final hour = utc.hour.toString().padLeft(2, '0');
  final minute = utc.minute.toString().padLeft(2, '0');
  final second = utc.second.toString().padLeft(2, '0');
  return '${utc.year}-$month-${day}T$hour:$minute:${second}Z';
}

String pluralize(int count, String one, String few, String many) {
  final mod100 = count % 100;
  final mod10 = count % 10;
  if (mod100 >= 11 && mod100 <= 14) {
    return '$count $many';
  }
  if (mod10 == 1) {
    return '$count $one';
  }
  if (mod10 >= 2 && mod10 <= 4) {
    return '$count $few';
  }
  return '$count $many';
}

String measuresCount(int count) => pluralize(count, 'мера', 'меры', 'мер');

String documentsCount(int count) =>
    pluralize(count, 'документ', 'документа', 'документов');

String normalizeSpaces(String value) =>
    value.replaceAll(RegExp(r'\s+'), ' ').trim();
