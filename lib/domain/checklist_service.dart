import 'package:flutter/foundation.dart';

import '../../data/repositories/local_store.dart';

/// Состояние чек-листа и его локальное сохранение.
class ChecklistService extends ChangeNotifier {
  ChecklistService(this.store);

  final LocalStore store;

  Map<String, ChecklistState> _states = {};
  final Set<String> _dirtyMeasures = {};
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  bool get loading => _loading;
  bool get loaded => _loaded;
  String? get error => _error;

  Future<void> load() async {
    if (_loading) {
      return;
    }
    _loading = true;
    notifyListeners();
    try {
      _states = await store.loadChecklist();
      _dirtyMeasures.clear();
      _error = null;
    } on LocalStoreException catch (error) {
      _states = {};
      _dirtyMeasures.clear();
      _error = error.message;
    } finally {
      _loading = false;
      _loaded = true;
      notifyListeners();
    }
  }

  ChecklistState stateFor(String measureCode, Iterable<String> documentCodes) {
    final state = _states.putIfAbsent(measureCode, ChecklistState.new);
    if (state.setDocuments(documentCodes)) {
      _dirtyMeasures.add(measureCode);
    }
    return state;
  }

  /// Удаляет отметки по документам, которых больше нет в актуальной мере,
  /// и сохраняет очищенное состояние. Вызывается при открытии чек-листа.
  Future<bool> reconcileMeasure(
    String measureCode,
    Iterable<String> documentCodes,
  ) async {
    final state = _states[measureCode];
    if (state == null) {
      return true;
    }
    final changed = state.setDocuments(documentCodes);
    final dirty = _dirtyMeasures.remove(measureCode) || changed;
    if (!dirty) {
      return true;
    }
    notifyListeners();
    try {
      await store.saveChecklist(_states);
      _error = null;
      return true;
    } on LocalStoreException catch (error) {
      _dirtyMeasures.add(measureCode);
      _error = error.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> setMark(
    String measureCode,
    Iterable<String> documentCodes,
    String documentCode,
    ChecklistMark mark,
  ) async {
    final state = stateFor(measureCode, documentCodes);
    final previous = state.marks[documentCode];
    state.marks[documentCode] = mark;
    notifyListeners();
    try {
      await store.saveChecklist(_states);
      _dirtyMeasures.remove(measureCode);
      _error = null;
      return true;
    } on LocalStoreException catch (error) {
      if (previous == null) {
        state.marks.remove(documentCode);
      } else {
        state.marks[documentCode] = previous;
      }
      _error = error.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> resetMeasure(String measureCode) async {
    final previous = _states.remove(measureCode);
    _dirtyMeasures.remove(measureCode);
    notifyListeners();
    try {
      await store.saveChecklist(_states);
      _error = null;
      return true;
    } on LocalStoreException catch (error) {
      if (previous != null) {
        _states[measureCode] = previous;
      }
      _error = error.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> clearAll() async {
    final previous = _states;
    final previousDirty = {..._dirtyMeasures};
    _states = {};
    _dirtyMeasures.clear();
    notifyListeners();
    try {
      await store.clearAll();
      _error = null;
      return true;
    } on LocalStoreException catch (error) {
      _states = previous;
      _dirtyMeasures
        ..clear()
        ..addAll(previousDirty);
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
