import 'enums.dart';

/// Территория применения меры.
class Territory {
  const Territory({
    required this.code,
    required this.name,
    required this.level,
    this.parentCode,
  });

  final String code;
  final String name;
  final TerritoryLevel level;
  final String? parentCode;

  bool get isFederal => level == TerritoryLevel.federal;
  bool get isRegional => level == TerritoryLevel.regional;
  bool get isMunicipal => level == TerritoryLevel.municipal;

  @override
  String toString() => '$code ($name)';
}
