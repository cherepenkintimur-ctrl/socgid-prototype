import '../data/models/measure.dart';
import '../data/models/seed_data.dart';
import '../data/repositories/catalog_repository.dart';

/// Результат локального поиска.
class SearchResult {
  const SearchResult({
    required this.measure,
    required this.matchedIn,
    required this.score,
  });

  final Measure measure;
  final String matchedIn;
  final int score;
}

/// Локальный поиск по публичным мерам. Запрос не сохраняется и не логируется.
class SearchService {
  SearchService({required this.seed, required this.catalog});

  final SeedData seed;
  final CatalogRepository catalog;

  static const Map<String, List<String>> _synonyms = {
    'детские': ['пособие на ребёнка', 'детское пособие', 'выплата на ребёнка'],
    'детский': ['пособие на ребёнка', 'выплата на ребёнка'],
    'коммуналка': ['жку', 'жилищно-коммунальные услуги', 'коммунальные услуги'],
    'инвалид': ['инвалидность', 'инвалид'],
    'многодетные': ['многодетная семья', 'многодетной семьи'],
    'пенсия': ['пенсия', 'пенсионное обеспечение'],
    'похороны': ['погребение', 'похороны'],
  };

  List<SearchResult> search(String query, String territoryCode) {
    final normalizedQuery = _normalize(query);
    if (normalizedQuery.isEmpty) {
      return const [];
    }

    final terms = _expandTerms(normalizedQuery);
    final results = <SearchResult>[];
    for (final measure in catalog.allVisibleMeasures(territoryCode)) {
      final fields = _searchableFields(measure);
      var score = 0;
      var matchedIn = '';
      for (final term in terms) {
        for (final field in fields) {
          if (field.value.contains(term)) {
            score += field.weight;
            if (matchedIn.isEmpty) {
              matchedIn = field.label;
            }
          }
        }
      }
      if (score > 0) {
        results.add(
          SearchResult(measure: measure, matchedIn: matchedIn, score: score),
        );
      }
    }
    results.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0
          ? byScore
          : a.measure.title.compareTo(b.measure.title);
    });
    return results.take(50).toList(growable: false);
  }

  List<_SearchField> _searchableFields(Measure measure) {
    final category = seed.categoryByCode[measure.categoryCode]?.name ?? '';
    final documentNames = measure.documents
        .map((link) => seed.documentByCode[link.documentCode]?.name ?? '')
        .join(' ');
    final situationTitles = measure.situations
        .map((link) => seed.situationByCode[link.situationCode]?.title ?? '')
        .join(' ');
    return [
      _SearchField(_normalize(measure.title), 6, 'названии меры'),
      _SearchField(_normalize(measure.shortDescription), 3, 'кратком описании'),
      _SearchField(_normalize(measure.fullDescription), 2, 'описании'),
      _SearchField(_normalize(measure.whoIsEligible), 2, 'условиях получения'),
      _SearchField(_normalize(category), 2, 'категории'),
      _SearchField(_normalize(documentNames), 3, 'документах'),
      _SearchField(_normalize(situationTitles), 2, 'жизненной ситуации'),
      _SearchField(
        _normalize(measure.applicationChannel),
        1,
        'порядке обращения',
      ),
      _SearchField(_normalize(measure.authority), 1, 'органе'),
    ];
  }

  List<String> _expandTerms(String query) {
    final terms = <String>{
      ...query.split(' ').where((term) => term.isNotEmpty),
    };
    for (final entry in _synonyms.entries) {
      if (query.contains(entry.key)) {
        for (final synonym in entry.value) {
          terms.addAll(_normalize(synonym).split(' '));
        }
      }
    }
    return terms.toList(growable: false);
  }

  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll('ё', 'е')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}

class _SearchField {
  const _SearchField(this.value, this.weight, this.label);

  final String value;
  final int weight;
  final String label;
}
