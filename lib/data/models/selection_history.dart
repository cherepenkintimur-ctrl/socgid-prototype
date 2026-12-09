import 'enums.dart';

/// Одна запись истории подборов. Хранится только на устройстве.
///
/// Название ситуации сохраняется снимком, чтобы история оставалась
/// читаемой даже после импорта нового набора данных.
class SelectionHistoryEntry {
  const SelectionHistoryEntry({
    required this.id,
    required this.createdAt,
    required this.situationCode,
    required this.situationTitle,
    required this.eligibleCodes,
    required this.needsCheckCodes,
    this.childrenCount,
    this.ageGroup,
    this.beneficiaryCategory,
  });

  final String id;
  final DateTime createdAt;
  final String situationCode;
  final String situationTitle;
  final int? childrenCount;
  final AgeGroup? ageGroup;
  final BeneficiaryCategory? beneficiaryCategory;
  final List<String> eligibleCodes;
  final List<String> needsCheckCodes;

  int get eligibleCount => eligibleCodes.length;
  int get needsCheckCount => needsCheckCodes.length;

  String get answersSummary {
    final parts = <String>[];
    if (childrenCount != null) {
      parts.add('детей: $childrenCount');
    }
    if (ageGroup != null) {
      parts.add(ageGroup!.label);
    }
    if (beneficiaryCategory != null &&
        beneficiaryCategory != BeneficiaryCategory.none) {
      parts.add(beneficiaryCategory!.label);
    }
    return parts.join(' · ');
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'created_at': createdAt.toUtc().toIso8601String(),
      'situation_code': situationCode,
      'situation_title': situationTitle,
      'eligible_codes': eligibleCodes,
      'needs_check_codes': needsCheckCodes,
      if (childrenCount != null) 'children_count': childrenCount,
      if (ageGroup != null) 'age_group': ageGroup!.code,
      if (beneficiaryCategory != null)
        'beneficiary_category': beneficiaryCategory!.code,
    };
  }

  static SelectionHistoryEntry? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final createdAt = json['created_at'] is String
        ? DateTime.tryParse(json['created_at'] as String)
        : null;
    final situationCode = json['situation_code'];
    final situationTitle = json['situation_title'];
    if (id is! String || id.trim().isEmpty) {
      return null;
    }
    if (createdAt == null) {
      return null;
    }
    if (situationCode is! String || situationCode.trim().isEmpty) {
      return null;
    }
    if (situationTitle is! String || situationTitle.trim().isEmpty) {
      return null;
    }
    return SelectionHistoryEntry(
      id: id,
      createdAt: createdAt,
      situationCode: situationCode,
      situationTitle: situationTitle,
      eligibleCodes: _stringList(json['eligible_codes']),
      needsCheckCodes: _stringList(json['needs_check_codes']),
      childrenCount: json['children_count'] is int
          ? json['children_count'] as int
          : null,
      ageGroup: AgeGroup.fromCode(
        json['age_group'] is String ? json['age_group'] as String : null,
      ),
      beneficiaryCategory: BeneficiaryCategory.fromCode(
        json['beneficiary_category'] is String
            ? json['beneficiary_category'] as String
            : null,
      ),
    );
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) {
      return const [];
    }
    return [
      for (final item in value)
        if (item is String && item.trim().isNotEmpty) item,
    ];
  }
}
