import 'enums.dart';

/// Минимальный блок контактов КСЗН из `_meta.contacts`.
class SeedContacts {
  const SeedContacts({
    required this.name,
    required this.phone,
    required this.address,
    required this.mode,
    required this.sourceUrl,
    required this.accessedAt,
  });

  final String name;
  final String phone;
  final String address;
  final String mode;
  final String? sourceUrl;
  final DateTime? accessedAt;

  bool get hasUnconfirmedValues =>
      phone.toLowerCase().contains('уточняется') ||
      address.toLowerCase().contains('уточняется') ||
      mode.toLowerCase().contains('уточняется');
}

/// Служебные сведения seed.
class SeedMeta {
  const SeedMeta({
    required this.version,
    required this.createdAt,
    required this.status,
    required this.warning,
    required this.region,
    required this.municipality,
    required this.authors,
    required this.schema,
    required this.verificationNote,
    required this.demoNote,
    required this.publicationRule,
    required this.updatedAt,
    required this.ruleCount,
    required this.groupCount,
    required this.measureCount,
    required this.sourceCount,
    required this.contacts,
  });

  final String version;
  final DateTime createdAt;
  final SeedStatus status;
  final String warning;
  final String region;
  final String municipality;
  final List<String> authors;
  final String schema;
  final String verificationNote;
  final String demoNote;
  final String publicationRule;
  final DateTime updatedAt;
  final int ruleCount;
  final int groupCount;
  final int measureCount;
  final int sourceCount;
  final SeedContacts contacts;

  bool get isDraftSeed => status == SeedStatus.draftSeed;
  bool get isVerifiedSeed => status == SeedStatus.verified;
}
