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
    required this.seed,
    required this.catalog,
    required this.checklist,
    String? initialTerritoryCode,
  }) : _territoryCode = initialTerritoryCode ?? TerritoryPolicy.defaultCode;

  final SeedData seed;
  final CatalogRepository catalog;
  final ChecklistService checklist;

  String _territoryCode;

  String get territoryCode => _territoryCode;

  Territory? get territory => seed.territoryByCode[_territoryCode];

  SeedStatus get seedStatus => seed.meta.status;

  String get versionLabel => 'Версия $appVersion ($appBuildNumber)';

  void setTerritory(String code) {
    if (code == _territoryCode || !seed.territoryByCode.containsKey(code)) {
      return;
    }
    _territoryCode = code;
    notifyListeners();
  }
}
