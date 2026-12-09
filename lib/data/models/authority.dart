/// Орган или организация, в которую можно обратиться по мерам поддержки.
class Authority {
  const Authority({
    required this.code,
    required this.name,
    required this.shortName,
    required this.kind,
    required this.territoryCode,
    required this.address,
    required this.phone,
    required this.email,
    required this.website,
    required this.hours,
    required this.latitude,
    required this.longitude,
    required this.coordinatesNote,
    required this.sourceUrl,
    required this.accessedAt,
    required this.sortOrder,
    this.aliases = const [],
  });

  final String code;
  final String name;
  final String shortName;
  final AuthorityKind kind;
  final String territoryCode;
  final String address;
  final String phone;
  final String email;
  final String website;
  final String hours;

  /// Широта и долгота в десятичных градусах.
  final double latitude;
  final double longitude;

  /// Пояснение к точности координат.
  final String coordinatesNote;
  final String? sourceUrl;
  final DateTime? accessedAt;
  final int sortOrder;

  /// Как организация называется в карточках мер.
  final List<String> aliases;

  bool get hasCoordinates =>
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;

  bool get hasPhone => phone.trim().isNotEmpty;
  bool get hasEmail => email.trim().isNotEmpty;
  bool get hasWebsite => website.trim().isNotEmpty;

  String get kindLabel => kind.label;

  /// Совпадает ли строка `measure.authority` с этой организацией.
  bool matchesMeasureAuthority(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized.isEmpty) {
      return false;
    }
    if (name.toLowerCase() == normalized ||
        shortName.toLowerCase() == normalized) {
      return true;
    }
    return aliases.any((alias) => alias.trim().toLowerCase() == normalized);
  }

  @override
  String toString() => '$code ($shortName)';
}

/// Тип организации для фильтра справочника.
enum AuthorityKind {
  kszn('kszn', 'КСЗН'),
  mfc('mfc', 'МФЦ'),
  sfr('sfr', 'СФР'),
  kcson('kcson', 'КЦСОН'),
  administration('administration', 'Администрация'),
  other('other', 'Организация');

  const AuthorityKind(this.code, this.label);

  final String code;
  final String label;

  static AuthorityKind fromCode(String? code) {
    for (final value in values) {
      if (value.code == code) {
        return value;
      }
    }
    return AuthorityKind.other;
  }
}
