import '../repositories/local_json_store.dart';
import '../repositories/local_store.dart' show LocalStoreException;

/// Сохранённый импортированный набор данных.
class StoredSeedOverride {
  const StoredSeedOverride({required this.json, required this.savedAt});

  final Map<String, dynamic> json;
  final DateTime? savedAt;
}

/// Хранение пользовательского seed поверх встроенного.
class SeedOverrideStore {
  SeedOverrideStore(this.store);

  static const String fileName = 'seed_override.json';
  static const int schemaVersion = 1;

  final LocalJsonStore store;

  Future<StoredSeedOverride?> load() async {
    try {
      final decoded = await store.read(fileName);
      if (decoded == null) {
        return null;
      }
      final rawSeed = decoded['seed'];
      if (rawSeed is! Map<String, dynamic>) {
        return null;
      }
      final savedAt = decoded['saved_at'] is String
          ? DateTime.tryParse(decoded['saved_at'] as String)
          : null;
      return StoredSeedOverride(json: rawSeed, savedAt: savedAt);
    } on LocalStoreException {
      // Повреждённый пользовательский набор не должен блокировать запуск.
      return null;
    }
  }

  Future<void> save(Map<String, dynamic> seed, {DateTime? savedAt}) {
    return store.write(fileName, {
      'version': schemaVersion,
      'saved_at': (savedAt ?? DateTime.now()).toUtc().toIso8601String(),
      'seed': seed,
    });
  }

  Future<void> clear() => store.delete(fileName);
}
