import 'enums.dart';
import 'selection_history.dart';

/// Локальный профиль пользователя для персонализации подбора.
///
/// Профиль хранится только на устройстве. Он не содержит документов,
/// СНИЛС, адреса и других идентифицирующих сведений: только обращение,
/// возрастная группа, число детей, льготная категория, избранные меры
/// и история подборов.
class UserProfile {
  const UserProfile({
    this.name = '',
    this.childrenCount,
    this.ageGroup,
    this.beneficiaryCategory,
    this.territoryCode,
    this.favoriteMeasureCodes = const [],
    this.selectionHistory = const [],
    this.updatedAt,
  });

  /// Как обращаться к пользователю. Необязательное поле, не ФИО.
  final String name;
  final int? childrenCount;
  final AgeGroup? ageGroup;
  final BeneficiaryCategory? beneficiaryCategory;
  final String? territoryCode;
  final List<String> favoriteMeasureCodes;
  final List<SelectionHistoryEntry> selectionHistory;
  final DateTime? updatedAt;

  bool get hasName => name.trim().isNotEmpty;

  /// Есть ли ответы, которые можно использовать в подборе.
  bool get hasAnswers =>
      childrenCount != null || ageGroup != null || beneficiaryCategory != null;

  bool get hasFavorites => favoriteMeasureCodes.isNotEmpty;
  bool get hasHistory => selectionHistory.isNotEmpty;

  bool get isEmpty =>
      !hasName &&
      !hasAnswers &&
      !hasFavorites &&
      !hasHistory &&
      (territoryCode?.trim().isEmpty ?? true);

  bool isFavorite(String measureCode) =>
      favoriteMeasureCodes.contains(measureCode.trim());

  UserProfile copyWith({
    String? name,
    int? childrenCount,
    AgeGroup? ageGroup,
    BeneficiaryCategory? beneficiaryCategory,
    String? territoryCode,
    List<String>? favoriteMeasureCodes,
    List<SelectionHistoryEntry>? selectionHistory,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      name: name ?? this.name,
      childrenCount: childrenCount ?? this.childrenCount,
      ageGroup: ageGroup ?? this.ageGroup,
      beneficiaryCategory: beneficiaryCategory ?? this.beneficiaryCategory,
      territoryCode: territoryCode ?? this.territoryCode,
      favoriteMeasureCodes: favoriteMeasureCodes ?? this.favoriteMeasureCodes,
      selectionHistory: selectionHistory ?? this.selectionHistory,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Краткое описание для карточек и подсказок.
  String get summary {
    final parts = <String>[];
    if (childrenCount != null) {
      final count = childrenCount!;
      final value = count == 0
          ? 'без детей'
          : count >= 4
          ? 'детей: 4 и более'
          : 'детей: $count';
      parts.add(value);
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
      'name': name,
      if (childrenCount != null) 'children_count': childrenCount,
      if (ageGroup != null) 'age_group': ageGroup!.code,
      if (beneficiaryCategory != null)
        'beneficiary_category': beneficiaryCategory!.code,
      if (territoryCode != null) 'territory_code': territoryCode,
      if (favoriteMeasureCodes.isNotEmpty)
        'favorite_measure_codes': favoriteMeasureCodes,
      if (selectionHistory.isNotEmpty)
        'selection_history': [
          for (final entry in selectionHistory) entry.toJson(),
        ],
      if (updatedAt != null) 'updated_at': updatedAt!.toUtc().toIso8601String(),
    };
  }

  static UserProfile fromJson(Map<String, dynamic> json) {
    final rawChildren = json['children_count'];
    final children = rawChildren is int && rawChildren >= 0 && rawChildren <= 20
        ? rawChildren
        : null;
    final rawTerritory = json['territory_code'];
    final updatedAt = json['updated_at'];
    final rawHistory = json['selection_history'];
    return UserProfile(
      name: json['name'] is String ? (json['name'] as String).trim() : '',
      childrenCount: children,
      ageGroup: AgeGroup.fromCode(
        json['age_group'] is String ? json['age_group'] as String : null,
      ),
      beneficiaryCategory: BeneficiaryCategory.fromCode(
        json['beneficiary_category'] is String
            ? json['beneficiary_category'] as String
            : null,
      ),
      territoryCode: rawTerritory is String && rawTerritory.trim().isNotEmpty
          ? rawTerritory
          : null,
      favoriteMeasureCodes: _stringList(json['favorite_measure_codes']),
      selectionHistory: rawHistory is List
          ? [
              for (final item in rawHistory)
                if (item is Map<String, dynamic>)
                  ?SelectionHistoryEntry.fromJson(item),
            ]
          : const [],
      updatedAt: updatedAt is String ? DateTime.tryParse(updatedAt) : null,
    );
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) {
      return const [];
    }
    return [
      for (final item in value)
        if (item is String && item.trim().isNotEmpty) item.trim(),
    ];
  }
}
