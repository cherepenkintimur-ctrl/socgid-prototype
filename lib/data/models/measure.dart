import 'enums.dart';
import 'rule.dart';
import 'source.dart';

/// Мера социальной поддержки.
class Measure {
  const Measure({
    required this.code,
    required this.title,
    required this.categoryCode,
    required this.territoryCode,
    required this.level,
    required this.situations,
    required this.shortDescription,
    required this.fullDescription,
    required this.whoIsEligible,
    required this.applicationChannel,
    required this.authority,
    required this.deadlineText,
    required this.processingText,
    required this.legalBasis,
    required this.incomeDependent,
    required this.documents,
    required this.sources,
    required this.ruleGroups,
    required this.status,
    required this.verifiedAt,
    required this.verifiedBy,
    required this.verificationStatus,
    required this.validFrom,
    required this.validTo,
    required this.manualCheckRequired,
    required this.manualCheckNote,
    required this.validityConfirmed,
    required this.validityConfirmedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String code;
  final String title;
  final String categoryCode;
  final String territoryCode;
  final TerritoryLevel level;
  final List<SituationLink> situations;
  final String shortDescription;
  final String fullDescription;
  final String whoIsEligible;
  final String applicationChannel;
  final String authority;
  final String deadlineText;
  final String processingText;
  final String legalBasis;
  final bool incomeDependent;
  final List<MeasureDocument> documents;
  final List<Source> sources;
  final List<RuleGroup> ruleGroups;
  final MeasureStatus status;
  final DateTime? verifiedAt;
  final String? verifiedBy;
  final VerificationStatus verificationStatus;
  final DateTime? validFrom;
  final DateTime? validTo;
  final bool manualCheckRequired;
  final String? manualCheckNote;
  final bool validityConfirmed;
  final DateTime? validityConfirmedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isPublished => status == MeasureStatus.published;
  bool get isDraft => status == MeasureStatus.draft;
  bool get isArchived => status == MeasureStatus.archived;
  bool get isTraining => verificationStatus == VerificationStatus.training;
  bool get isVerified => verificationStatus == VerificationStatus.verified;
  bool get isUnverified => verificationStatus == VerificationStatus.unverified;
  bool get hasNullValidityDate => validFrom == null || validTo == null;
  bool get hasSituations => situations.isNotEmpty;
  bool get hasDocuments => documents.isNotEmpty;
  bool get hasPrimarySource => sources.any((s) => s.isPrimary);

  Source? get primarySource {
    for (final source in sources) {
      if (source.isPrimary) {
        return source;
      }
    }
    return null;
  }

  List<Source> get sortedSources {
    final copy = [...sources]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return copy;
  }

  List<MeasureDocument> get sortedDocuments {
    final copy = [...documents]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return copy;
  }

  List<SituationLink> get sortedSituationLinks {
    final copy = [...situations]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return copy;
  }

  List<RuleGroup> get sortedRuleGroups {
    final copy = [...ruleGroups]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return copy;
  }

  /// Признак «проверка старше 12 месяцев».
  bool verificationStale(DateTime today) {
    final date = verifiedAt;
    if (date == null) {
      return false;
    }
    return date.isBefore(oneYearBefore(today));
  }

  /// Признак «подтверждение срока старше 12 месяцев».
  bool validityConfirmationStale(DateTime today) {
    final date = validityConfirmedAt;
    if (date == null) {
      return false;
    }
    return date.isBefore(oneYearBefore(today));
  }

  bool get hasStaleConfirmation =>
      validityConfirmed && validityConfirmedAt != null;
}

/// Календарная дата, отстоящая от [today] ровно на один год назад.
///
/// 29 февраля переносится на 28 февраля, чтобы сравнение оставалось
/// календарным и не зависело от високосности текущего года.
DateTime oneYearBefore(DateTime today) {
  final year = today.year - 1;
  final lastDayOfMonth = DateTime(year, today.month + 1, 0).day;
  final day = today.day > lastDayOfMonth ? lastDayOfMonth : today.day;
  return DateTime(year, today.month, day);
}
