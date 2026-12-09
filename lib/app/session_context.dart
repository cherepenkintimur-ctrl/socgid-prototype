import 'package:flutter/foundation.dart';

import '../core/app_info.dart';
import '../data/models/enums.dart';
import '../data/models/seed_data.dart';
import '../data/models/territory.dart';
import '../data/repositories/catalog_repository.dart';
import '../domain/checklist_service.dart';
import '../domain/territory_policy.dart';

/// Состояние сеанса: seed, выбранная территория и чек-лист.
class SessionContext extends ChangeNotifier {
  SessionContext({
    required SeedData seed,
    required CatalogRepository catalog,
    required this.checklist,
    String? initialTerritoryCode,
    // ignore: prefer_initializing_formals
  }) : _seed = seed,
       // ignore: prefer_initializing_formals
       _catalog = catalog,
       _territoryCode = initialTerritoryCode ?? TerritoryPolicy.defaultCode;

  SeedData _seed;
  CatalogRepository _catalog;
  final ChecklistService checklist;

  String _territoryCode;

  SeedData get seed => _seed;
  CatalogRepository get catalog => _catalog;

  String get territoryCode => _territoryCode;

  Territory? get territory => _seed.territoryByCode[_territoryCode];

  SeedStatus get seedStatus => _seed.meta.status;

  String get versionLabel => 'Версия $appVersion ($appBuildNumber)';

  /// Применяет импортированный набор данных без перезапуска приложения.
  void replaceSeed(SeedData seed) {
    _seed = seed;
    _catalog = CatalogRepository(seed: seed, today: DateTime.now());
    if (!seed.territoryByCode.containsKey(_territoryCode)) {
      _territoryCode = TerritoryPolicy.defaultCode;
    }
    notifyListeners();
  }

  void setTerritory(String code) {
    if (code == _territoryCode || !_seed.territoryByCode.containsKey(code)) {
      return;
    }
    _territoryCode = code;
    notifyListeners();
  }
}
