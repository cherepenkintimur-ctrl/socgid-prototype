import '../data/models/measure.dart';
import '../data/models/seed_data.dart';
import '../data/models/territory.dart';

/// Иерархическая применимость территории.
class TerritoryPolicy {
  const TerritoryPolicy(this.seed);

  static const String defaultCode = '42-topki';

  final SeedData seed;

  bool isKnown(String code) => seed.territoryByCode.containsKey(code);

  String labelFor(String code) {
    final territory = seed.territoryByCode[code];
    return territory?.name ?? code;
  }

  Territory? territoryFor(String code) => seed.territoryByCode[code];

  /// Коды территории меры и всех её родителей.
  List<String> applicableCodesFor(Measure measure) {
    final result = <String>[];
    var current = seed.territoryByCode[measure.territoryCode];
    final visited = <String>{};
    while (current != null && visited.add(current.code)) {
      result.add(current.code);
      final parent = current.parentCode;
      current = parent == null ? null : seed.territoryByCode[parent];
    }
    return result;
  }

  bool isApplicable(Measure measure, String selectedTerritoryCode) {
    if (!isKnown(selectedTerritoryCode) ||
        !isKnown(measure.territoryCode)) {
      return false;
    }
    // Мера действует на своей территории и на всех вложенных: федеральная —
    // везде, региональная — во всех муниципалитетах региона, муниципальная —
    // только в своём округе. Поэтому ищем территорию меры среди территории
    // пользователя и её родителей.
    var current = seed.territoryByCode[selectedTerritoryCode];
    final visited = <String>{};
    while (current != null && visited.add(current.code)) {
      if (current.code == measure.territoryCode) {
        return true;
      }
      final parent = current.parentCode;
      current = parent == null ? null : seed.territoryByCode[parent];
    }
    return false;
  }

  /// Территории, которые можно выбрать в фильтре каталога.
  List<Territory> get selectableTerritories {
    final copy = [...seed.territories]
      ..sort((a, b) => a.level.index.compareTo(b.level.index));
    return copy;
  }
}
