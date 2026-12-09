import '../models/category.dart';
import '../models/enums.dart';
import '../models/measure.dart';
import '../models/seed_data.dart';
import '../models/situation.dart';
import '../../domain/publication_filter.dart';
import '../../domain/territory_policy.dart';

/// Доступ к мере при прямом открытии по коду.
class MeasureAccess {
  const MeasureAccess({
    required this.state,
    this.measure,
    this.publication,
    this.message,
  });

  final MeasureAccessState state;
  final Measure? measure;
  final PublicationCheck? publication;
  final String? message;

  bool get canUseActions =>
      measure != null &&
      state != MeasureAccessState.wrongTerritory &&
      (publication?.canUseActions ?? false);

  bool get isNotFound =>
      state == MeasureAccessState.notFound || state == MeasureAccessState.draft;
}

/// Связь ситуации с мерой для экрана ситуации.
class SituationMeasureItem {
  const SituationMeasureItem({
    required this.measure,
    required this.relevanceNote,
    required this.publication,
  });

  final Measure measure;
  final String relevanceNote;
  final PublicationCheck publication;
}

/// Выборка мер с учётом территории и публикации.
class CatalogRepository {
  CatalogRepository({required this.seed, required this.today})
    : publicationFilter = PublicationFilter(
        seedStatus: seed.meta.status,
        today: today,
      ),
      territoryPolicy = TerritoryPolicy(seed);

  final SeedData seed;
  final DateTime today;
  final PublicationFilter publicationFilter;
  final TerritoryPolicy territoryPolicy;

  List<Measure> visibleMeasures({
    required String territoryCode,
    String? categoryCode,
    TerritoryLevel? level,
    String? situationCode,
  }) {
    final result = seed.measures.where((measure) {
      if (!territoryPolicy.isApplicable(measure, territoryCode)) {
        return false;
      }
      if (!publicationFilter.check(measure).visibleInLists) {
        return false;
      }
      if (categoryCode != null && measure.categoryCode != categoryCode) {
        return false;
      }
      if (level != null && measure.level != level) {
        return false;
      }
      if (situationCode != null &&
          !measure.situations.any(
            (link) => link.situationCode == situationCode,
          )) {
        return false;
      }
      return true;
    }).toList();

    result.sort((a, b) {
      final categoryA = seed.categoryByCode[a.categoryCode]?.sortOrder ?? 999;
      final categoryB = seed.categoryByCode[b.categoryCode]?.sortOrder ?? 999;
      final byCategory = categoryA.compareTo(categoryB);
      return byCategory != 0 ? byCategory : a.title.compareTo(b.title);
    });
    return result;
  }

  List<Measure> allVisibleMeasures(String territoryCode) {
    return visibleMeasures(territoryCode: territoryCode);
  }

  List<Category> visibleCategories(String territoryCode) {
    final used = visibleMeasures(territoryCode: territoryCode)
        .map((measure) => measure.categoryCode)
        .toSet();
    return seed.sortedCategories
        .where((category) => used.contains(category.code))
        .toList(growable: false);
  }

  int countForSituation(String situationCode, String territoryCode) {
    return visibleMeasures(
      territoryCode: territoryCode,
      situationCode: situationCode,
    ).length;
  }

  List<SituationMeasureItem> situationMeasures(
    String situationCode,
    String territoryCode,
  ) {
    final items = <SituationMeasureItem>[];
    for (final measure in seed.measuresForSituation(situationCode)) {
      if (!territoryPolicy.isApplicable(measure, territoryCode)) {
        continue;
      }
      final publication = publicationFilter.check(measure);
      if (!publication.visibleInLists) {
        continue;
      }
      final link = measure.situations.firstWhere(
        (item) => item.situationCode == situationCode,
        orElse: () => measure.situations.first,
      );
      items.add(
        SituationMeasureItem(
          measure: measure,
          relevanceNote: link.relevanceNote,
          publication: publication,
        ),
      );
    }
    items.sort((a, b) => a.measure.title.compareTo(b.measure.title));
    return items;
  }

  /// Прямое открытие карточки: существование, публикация, территория.
  MeasureAccess accessByCode(String measureCode, String territoryCode) {
    final measure = seed.measureByCode[measureCode];
    if (measure == null) {
      return const MeasureAccess(
        state: MeasureAccessState.notFound,
        message: 'Мера не найдена',
      );
    }

    final publication = publicationFilter.check(measure);
    if (!publication.visibleInLists) {
      return MeasureAccess(
        state: publication.state,
        measure: measure,
        publication: publication,
        message: publication.message,
      );
    }

    if (!territoryPolicy.isApplicable(measure, territoryCode)) {
      return MeasureAccess(
        state: MeasureAccessState.wrongTerritory,
        measure: measure,
        publication: publication,
        message: 'Мера не применима к выбранной территории',
      );
    }

    return MeasureAccess(
      state: publication.state,
      measure: measure,
      publication: publication,
      message: publication.message,
    );
  }

  List<LifeSituation> get sortedSituations => seed.sortedSituations;

  String categoryName(String code) => seed.categoryByCode[code]?.name ?? code;

  String levelLabel(TerritoryLevel level) {
    return switch (level) {
      TerritoryLevel.federal => 'Федеральная',
      TerritoryLevel.regional => 'Региональная',
      TerritoryLevel.municipal => 'Муниципальная',
    };
  }
}
