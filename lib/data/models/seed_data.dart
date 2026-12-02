import 'category.dart';
import 'document.dart';
import 'measure.dart';
import 'seed_meta.dart';
import 'situation.dart';
import 'source.dart';
import 'territory.dart';

/// Материализованный seed: все сущности и связи, доступные приложению.
class SeedData {
  SeedData({
    required this.meta,
    required this.territories,
    required this.categories,
    required this.situations,
    required this.documents,
    required this.measures,
  })  : territoryByCode = {for (final item in territories) item.code: item},
        categoryByCode = {for (final item in categories) item.code: item},
        situationByCode = {for (final item in situations) item.code: item},
        documentByCode = {for (final item in documents) item.code: item},
        measureByCode = {for (final item in measures) item.code: item};

  final SeedMeta meta;
  final List<Territory> territories;
  final List<Category> categories;
  final List<LifeSituation> situations;
  final List<Document> documents;
  final List<Measure> measures;

  final Map<String, Territory> territoryByCode;
  final Map<String, Category> categoryByCode;
  final Map<String, LifeSituation> situationByCode;
  final Map<String, Document> documentByCode;
  final Map<String, Measure> measureByCode;

  List<Category> get sortedCategories {
    final copy = [...categories]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return copy;
  }

  List<LifeSituation> get sortedSituations {
    final copy = [...situations]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return copy;
  }

  List<Document> get sortedDocuments {
    final copy = [...documents]..sort((a, b) => a.name.compareTo(b.name));
    return copy;
  }

  /// Все источники без повторов, отсортированные по названию.
  List<Source> get allSources {
    final byCode = <String, Source>{};
    for (final measure in measures) {
      for (final source in measure.sources) {
        byCode.putIfAbsent(source.code, () => source);
      }
    }
    final result = byCode.values.toList()..sort((a, b) => a.title.compareTo(b.title));
    return result;
  }

  Category? categoryOf(Measure measure) => categoryByCode[measure.categoryCode];

  Territory? territoryOf(Measure measure) => territoryByCode[measure.territoryCode];

  LifeSituation? situationOf(String code) => situationByCode[code];

  Document? documentOf(String code) => documentByCode[code];

  /// Меры, связанные с ситуацией, без фильтра публикации.
  List<Measure> measuresForSituation(String situationCode) {
    return measures.where((measure) {
      return measure.situations.any((link) => link.situationCode == situationCode);
    }).toList();
  }

  /// Все документы, которые встречаются хотя бы в одной мере.
  List<Document> get usedDocuments {
    final codes = <String>{};
    for (final measure in measures) {
      for (final link in measure.documents) {
        codes.add(link.documentCode);
      }
    }
    return sortedDocuments.where((document) => codes.contains(document.code)).toList();
  }
}
