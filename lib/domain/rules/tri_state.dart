/// Трёхзначная логика подбора: TRUE / FALSE / UNKNOWN.
enum TriState {
  yes('Да'),
  no('Нет'),
  unknown('Неизвестно');

  const TriState(this.label);

  final String label;

  bool get isYes => this == TriState.yes;
  bool get isNo => this == TriState.no;
  bool get isUnknown => this == TriState.unknown;
}

/// Логическое И для трёхзначных значений.
TriState andAll(Iterable<TriState> values) {
  var sawUnknown = false;
  for (final value in values) {
    if (value.isNo) {
      return TriState.no;
    }
    if (value.isUnknown) {
      sawUnknown = true;
    }
  }
  return sawUnknown ? TriState.unknown : TriState.yes;
}

/// Логическое ИЛИ для трёхзначных значений.
TriState orAll(Iterable<TriState> values) {
  var sawUnknown = false;
  for (final value in values) {
    if (value.isYes) {
      return TriState.yes;
    }
    if (value.isUnknown) {
      sawUnknown = true;
    }
  }
  return sawUnknown ? TriState.unknown : TriState.no;
}
