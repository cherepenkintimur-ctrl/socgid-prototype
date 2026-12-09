import 'package:flutter/foundation.dart';

import '../data/models/selection_history.dart';
import '../data/models/user_profile.dart';
import '../data/repositories/local_json_store.dart';
import '../data/repositories/local_store.dart' show LocalStoreException;

/// Локальный профиль. Хранит ответы для подбора, избранные меры
/// и историю подборов. Все данные остаются на устройстве.
class ProfileService extends ChangeNotifier {
  ProfileService(this.store, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const String fileName = 'profile.json';
  static const int schemaVersion = 1;
  static const int maxHistoryEntries = 20;

  final LocalJsonStore store;
  final DateTime Function() _clock;

  UserProfile _profile = const UserProfile();
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  UserProfile get profile => _profile;
  bool get loading => _loading;
  bool get loaded => _loaded;
  String? get error => _error;
  bool get isEmpty => _profile.isEmpty;

  Future<void> load() async {
    if (_loading) {
      return;
    }
    _loading = true;
    notifyListeners();
    try {
      final decoded = await store.read(fileName);
      final raw = decoded?['profile'];
      _profile = raw is Map<String, dynamic>
          ? UserProfile.fromJson(raw)
          : const UserProfile();
      _error = null;
    } on LocalStoreException catch (error) {
      _profile = const UserProfile();
      _error = error.message;
    } finally {
      _loading = false;
      _loaded = true;
      notifyListeners();
    }
  }

  Future<bool> save(UserProfile profile) async {
    final next = UserProfile(
      name: profile.name.trim(),
      childrenCount: profile.childrenCount,
      ageGroup: profile.ageGroup,
      beneficiaryCategory: profile.beneficiaryCategory,
      territoryCode: profile.territoryCode,
      favoriteMeasureCodes: profile.favoriteMeasureCodes,
      selectionHistory: profile.selectionHistory,
      updatedAt: _clock().toUtc(),
    );
    return _persist(next);
  }

  /// Добавляет меру в избранное или убирает её оттуда.
  Future<bool> toggleFavorite(String measureCode) async {
    final code = measureCode.trim();
    if (code.isEmpty) {
      return false;
    }
    final favorites = [..._profile.favoriteMeasureCodes];
    if (favorites.contains(code)) {
      favorites.remove(code);
    } else {
      favorites.add(code);
    }
    return _persist(
      _profile.copyWith(
        favoriteMeasureCodes: favorites,
        updatedAt: _clock().toUtc(),
      ),
    );
  }

  /// Сохраняет снимок результата подбора. Хранятся последние 20 записей.
  Future<bool> recordSelection(SelectionHistoryEntry entry) async {
    final history = [entry, ..._profile.selectionHistory];
    return _persist(
      _profile.copyWith(
        selectionHistory: history.length > maxHistoryEntries
            ? history.sublist(0, maxHistoryEntries)
            : history,
        updatedAt: _clock().toUtc(),
      ),
    );
  }

  Future<bool> clearHistory() async {
    return _persist(
      _profile.copyWith(
        selectionHistory: const [],
        updatedAt: _clock().toUtc(),
      ),
    );
  }

  Future<bool> _persist(UserProfile next) async {
    try {
      await store.write(fileName, {
        'version': schemaVersion,
        'profile': next.toJson(),
      });
      _profile = next;
      _error = null;
      notifyListeners();
      return true;
    } on LocalStoreException catch (error) {
      _error = error.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> clear() async {
    try {
      await store.delete(fileName);
      _profile = const UserProfile();
      _error = null;
      notifyListeners();
      return true;
    } on LocalStoreException catch (error) {
      _error = error.message;
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }
}
