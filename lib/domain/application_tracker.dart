import 'package:flutter/foundation.dart';

import '../core/dates.dart';
import '../data/models/application_record.dart';
import '../data/models/measure.dart';
import '../data/repositories/local_json_store.dart';
import '../data/repositories/local_store.dart' show LocalStoreException;

/// Трекер заявлений. Все записи хранятся только на устройстве.
class ApplicationTracker extends ChangeNotifier {
  ApplicationTracker(this.store, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const String fileName = 'applications.json';
  static const int schemaVersion = 1;

  final LocalJsonStore store;
  final DateTime Function() _clock;

  List<ApplicationRecord> _records = [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  bool get loading => _loading;
  bool get loaded => _loaded;
  String? get error => _error;

  /// Все записи, сначала обновлённые недавно.
  List<ApplicationRecord> get applications {
    final result = [..._records];
    result.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return List.unmodifiable(result);
  }

  List<ApplicationRecord> get active {
    final result = _records.where((item) => item.isActive).toList()
      ..sort((a, b) => _compareDeadline(a, b));
    return List.unmodifiable(result);
  }

  List<ApplicationRecord> get finished {
    final result = _records.where((item) => item.isFinished).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return List.unmodifiable(result);
  }

  int get activeCount => _records.where((item) => item.isActive).length;

  int overdueCount(DateTime today) =>
      _records.where((item) => item.isOverdue(today)).length;

  ApplicationRecord? byId(String id) {
    for (final record in _records) {
      if (record.id == id) {
        return record;
      }
    }
    return null;
  }

  ApplicationRecord? activeForMeasure(String measureCode) {
    for (final record in _records) {
      if (record.measureCode == measureCode && record.isActive) {
        return record;
      }
    }
    return null;
  }

  Future<void> load() async {
    if (_loading) {
      return;
    }
    _loading = true;
    notifyListeners();
    try {
      final decoded = await store.read(fileName);
      final rawList = decoded?['applications'];
      final result = <ApplicationRecord>[];
      if (rawList is List) {
        for (final item in rawList) {
          if (item is Map<String, dynamic>) {
            final record = ApplicationRecord.fromJson(item);
            if (record != null) {
              result.add(record);
            }
          }
        }
      }
      _records = result;
      _error = null;
    } on LocalStoreException catch (error) {
      _records = [];
      _error = error.message;
    } finally {
      _loading = false;
      _loaded = true;
      notifyListeners();
    }
  }

  Future<ApplicationRecord?> addForMeasure(
    Measure measure, {
    DateTime? expectedAt,
    String note = '',
  }) async {
    final existing = activeForMeasure(measure.code);
    if (existing != null) {
      return existing;
    }
    final now = _clock();
    final record = ApplicationRecord(
      id: _nextId(),
      measureCode: measure.code,
      measureTitle: measure.title,
      authority: measure.authority,
      status: ApplicationStatus.planned,
      createdAt: now.toUtc(),
      updatedAt: now.toUtc(),
      expectedAt: expectedAt == null ? null : dateOnly(expectedAt),
      note: note.trim(),
    );
    final saved = await _commit([..._records, record]);
    return saved ? record : null;
  }

  Future<bool> updateStatus(String id, ApplicationStatus status) async {
    final index = _records.indexWhere((item) => item.id == id);
    if (index == -1) {
      return false;
    }
    final previous = _records[index];
    final now = dateOnly(_clock());
    var next = previous.copyWith(status: status, updatedAt: _clock().toUtc());
    if (status == ApplicationStatus.submitted ||
        status == ApplicationStatus.inReview ||
        status == ApplicationStatus.needsDocuments) {
      next = next.copyWith(
        submittedAt: previous.submittedAt ?? now,
        expectedAt: previous.expectedAt ?? addDays(now, 30),
      );
    }
    if (status == ApplicationStatus.approved ||
        status == ApplicationStatus.rejected) {
      next = next.copyWith(
        submittedAt: previous.submittedAt ?? now,
        decisionAt: now,
      );
    }
    final copy = [..._records];
    copy[index] = next;
    return _commit(copy);
  }

  Future<bool> updateExpectedAt(String id, DateTime? expectedAt) async {
    final index = _records.indexWhere((item) => item.id == id);
    if (index == -1) {
      return false;
    }
    final copy = [..._records];
    copy[index] = copy[index].copyWith(
      expectedAt: expectedAt == null ? null : dateOnly(expectedAt),
      clearExpectedAt: expectedAt == null,
      updatedAt: _clock().toUtc(),
    );
    return _commit(copy);
  }

  Future<bool> updateNote(String id, String note) async {
    final index = _records.indexWhere((item) => item.id == id);
    if (index == -1) {
      return false;
    }
    final copy = [..._records];
    copy[index] = copy[index].copyWith(
      note: note.trim(),
      updatedAt: _clock().toUtc(),
    );
    return _commit(copy);
  }

  Future<bool> remove(String id) async {
    final copy = _records.where((item) => item.id != id).toList();
    if (copy.length == _records.length) {
      return false;
    }
    return _commit(copy);
  }

  Future<bool> clearAll() async {
    return _commit([]);
  }

  Future<bool> _commit(List<ApplicationRecord> next) async {
    try {
      await store.write(fileName, {
        'version': schemaVersion,
        'applications': [for (final record in next) record.toJson()],
      });
      _records = next;
      _error = null;
      notifyListeners();
      return true;
    } on LocalStoreException catch (error) {
      _error = error.message;
      notifyListeners();
      return false;
    }
  }

  String _nextId() {
    final base = _clock().microsecondsSinceEpoch;
    var candidate = 'app_$base';
    var suffix = 0;
    while (_records.any((item) => item.id == candidate)) {
      suffix++;
      candidate = 'app_${base}_$suffix';
    }
    return candidate;
  }

  int _compareDeadline(ApplicationRecord a, ApplicationRecord b) {
    final aDate = a.expectedAt;
    final bDate = b.expectedAt;
    if (aDate == null && bDate == null) {
      return b.createdAt.compareTo(a.createdAt);
    }
    if (aDate == null) {
      return 1;
    }
    if (bDate == null) {
      return -1;
    }
    return aDate.compareTo(bDate);
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }
}
