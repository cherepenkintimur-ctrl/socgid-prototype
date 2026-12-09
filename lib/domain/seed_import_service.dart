import 'dart:convert';

import '../data/models/seed_data.dart';
import '../data/repositories/local_store.dart' show LocalStoreException;
import '../data/repositories/seed_override_store.dart';
import '../data/seed_mapper.dart';
import '../data/seed_validator.dart';

/// Результат проверки и применения импортированного seed.
class SeedImportResult {
  const SeedImportResult({
    required this.success,
    required this.message,
    this.report,
    this.seed,
  });

  final bool success;
  final String message;
  final SeedValidationReport? report;
  final SeedData? seed;
}

/// Импорт обновлённого набора данных с проверкой тех же правил,
/// что и у встроенного seed.
class SeedImportService {
  SeedImportService(this.store, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final SeedOverrideStore store;
  final DateTime Function() _clock;

  /// Загружает сохранённый набор, если он есть и проходит проверку.
  Future<SeedData?> loadStoredSeed() async {
    final stored = await store.load();
    if (stored == null) {
      return null;
    }
    final report = SeedValidator.validate(stored.json);
    if (report.hasErrors) {
      return null;
    }
    try {
      return SeedMapper.fromMap(stored.json);
    } on FormatException {
      return null;
    }
  }

  Future<StoredSeedOverride?> loadStoredInfo() => store.load();

  SeedValidationReport? validateText(String text) {
    final decoded = _decode(text);
    if (decoded == null) {
      return null;
    }
    return SeedValidator.validate(decoded);
  }

  Future<SeedImportResult> importFromText(String text) async {
    final decoded = _decode(text);
    if (decoded == null) {
      return const SeedImportResult(
        success: false,
        message:
            'Не удалось разобрать JSON. Проверьте скобки, кавычки и запятые.',
      );
    }
    final report = SeedValidator.validate(decoded);
    if (report.hasErrors) {
      return SeedImportResult(
        success: false,
        message: 'Набор не применён: найдены ошибки проверки.',
        report: report,
      );
    }
    final SeedData seed;
    try {
      seed = SeedMapper.fromMap(decoded);
    } on FormatException catch (error) {
      return SeedImportResult(
        success: false,
        message: 'Набор не применён: ${error.message}',
        report: report,
      );
    }
    try {
      await store.save(decoded, savedAt: _clock());
    } on LocalStoreException catch (error) {
      return SeedImportResult(
        success: false,
        message: error.message,
        report: report,
      );
    }
    return SeedImportResult(
      success: true,
      message: 'Набор данных обновлён и сохранён на устройстве.',
      report: report,
      seed: seed,
    );
  }

  Future<bool> reset() async {
    try {
      await store.clear();
      return true;
    } on LocalStoreException {
      return false;
    }
  }

  Map<String, dynamic>? _decode(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return decoded;
    } on FormatException {
      return null;
    }
  }
}
