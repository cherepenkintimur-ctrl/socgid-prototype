import 'dart:convert';

import 'package:flutter/services.dart';

import 'models/seed_data.dart';
import 'seed_mapper.dart';
import 'seed_validator.dart';

/// Ошибка загрузки или проверки seed. Блокирует запуск приложения.
class SeedValidationException implements Exception {
  SeedValidationException(this.report);

  final SeedValidationReport report;

  @override
  String toString() => report.toText();
}

/// Загрузка seed из ассетов приложения.
class SeedLoader {
  const SeedLoader({this.assetPath = defaultAssetPath});

  static const String defaultAssetPath = 'assets/seed/seed_socgid.json';

  final String assetPath;

  Future<SeedData> load({AssetBundle? bundle}) async {
    final source = await (bundle ?? rootBundle).loadString(assetPath);
    return SeedMapper.fromJsonString(source);
  }

  /// Загружает seed, проверяет его и только потом строит модели.
  Future<SeedData> loadValidated({AssetBundle? bundle}) async {
    final source = await (bundle ?? rootBundle).loadString(assetPath);
    final decoded = jsonDecode(source);
    final report = SeedValidator.validate(decoded);
    if (report.hasErrors) {
      throw SeedValidationException(report);
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Корень seed должен быть объектом JSON.');
    }
    return SeedMapper.fromMap(decoded);
  }
}
