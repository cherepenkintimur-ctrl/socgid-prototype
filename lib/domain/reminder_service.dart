import 'package:flutter/foundation.dart';

import '../core/dates.dart';
import '../data/models/reminder.dart';
import '../data/repositories/local_json_store.dart';
import '../data/repositories/local_store.dart' show LocalStoreException;

/// Планировщик локальных напоминаний.
///
/// Push-уведомлений нет: сроки подсвечиваются на главной и в разделе
/// «Напоминания», когда пользователь открывает приложение.
class ReminderService extends ChangeNotifier {
  ReminderService(this.store, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const String fileName = 'reminders.json';
  static const int schemaVersion = 1;

  final LocalJsonStore store;
  final DateTime Function() _clock;

  List<Reminder> _reminders = [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;

  bool get loading => _loading;
  bool get loaded => _loaded;
  String? get error => _error;

  List<Reminder> get pending {
    final result = _reminders.where((item) => !item.isDone).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return List.unmodifiable(result);
  }

  List<Reminder> get completed {
    final result = _reminders.where((item) => item.isDone).toList()
      ..sort((a, b) {
        final aDate = a.doneAt ?? a.dueDate;
        final bDate = b.doneAt ?? b.dueDate;
        return bDate.compareTo(aDate);
      });
    return List.unmodifiable(result);
  }

  int get pendingCount => _reminders.where((item) => !item.isDone).length;

  int overdueCount(DateTime today) =>
      _reminders.where((item) => item.isOverdue(today)).length;

  int todayCount(DateTime today) =>
      _reminders.where((item) => item.isToday(today)).length;

  /// Ближайшие напоминания в пределах [days] дней, включая просроченные.
  List<Reminder> upcoming(DateTime today, {int days = 7}) {
    final limit = dateOnly(today);
    final result = _reminders.where((item) {
      if (item.isDone) {
        return false;
      }
      return daysBetweenDates(limit, item.dueDate) <= days;
    }).toList()..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return List.unmodifiable(result);
  }

  Reminder? byId(String id) {
    for (final reminder in _reminders) {
      if (reminder.id == id) {
        return reminder;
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
      final rawList = decoded?['reminders'];
      final result = <Reminder>[];
      if (rawList is List) {
        for (final item in rawList) {
          if (item is Map<String, dynamic>) {
            final reminder = Reminder.fromJson(item);
            if (reminder != null) {
              result.add(reminder);
            }
          }
        }
      }
      _reminders = result;
      _error = null;
    } on LocalStoreException catch (error) {
      _reminders = [];
      _error = error.message;
    } finally {
      _loading = false;
      _loaded = true;
      notifyListeners();
    }
  }

  Future<Reminder?> create({
    required String title,
    required DateTime dueDate,
    String note = '',
    ReminderKind kind = ReminderKind.custom,
    String? measureCode,
    String? applicationId,
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) {
      return null;
    }
    final now = _clock();
    final reminder = Reminder(
      id: _nextId(),
      title: cleanTitle,
      note: note.trim(),
      kind: kind,
      dueDate: dateOnly(dueDate),
      createdAt: now.toUtc(),
      measureCode: measureCode,
      applicationId: applicationId,
    );
    final saved = await _commit([..._reminders, reminder]);
    return saved ? reminder : null;
  }

  Future<bool> toggleDone(String id) async {
    final index = _reminders.indexWhere((item) => item.id == id);
    if (index == -1) {
      return false;
    }
    final current = _reminders[index];
    final copy = [..._reminders];
    copy[index] = current.isDone
        ? current.copyWith(isDone: false, clearDoneAt: true)
        : current.copyWith(isDone: true, doneAt: _clock().toUtc());
    return _commit(copy);
  }

  Future<bool> snooze(String id, int days) async {
    final index = _reminders.indexWhere((item) => item.id == id);
    if (index == -1 || days <= 0) {
      return false;
    }
    final copy = [..._reminders];
    copy[index] = copy[index].copyWith(
      dueDate: addDays(copy[index].dueDate, days),
      isDone: false,
      clearDoneAt: true,
    );
    return _commit(copy);
  }

  Future<bool> update(
    String id, {
    required String title,
    required DateTime dueDate,
    String note = '',
  }) async {
    final index = _reminders.indexWhere((item) => item.id == id);
    if (index == -1 || title.trim().isEmpty) {
      return false;
    }
    final copy = [..._reminders];
    copy[index] = copy[index].copyWith(
      title: title.trim(),
      note: note.trim(),
      dueDate: dateOnly(dueDate),
    );
    return _commit(copy);
  }

  Future<bool> remove(String id) async {
    final copy = _reminders.where((item) => item.id != id).toList();
    if (copy.length == _reminders.length) {
      return false;
    }
    return _commit(copy);
  }

  Future<bool> clearCompleted() async {
    final copy = _reminders.where((item) => !item.isDone).toList();
    if (copy.length == _reminders.length) {
      return true;
    }
    return _commit(copy);
  }

  Future<bool> clearAll() async {
    return _commit([]);
  }

  Future<bool> _commit(List<Reminder> next) async {
    try {
      await store.write(fileName, {
        'version': schemaVersion,
        'reminders': [for (final reminder in next) reminder.toJson()],
      });
      _reminders = next;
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
    var candidate = 'rem_$base';
    var suffix = 0;
    while (_reminders.any((item) => item.id == candidate)) {
      suffix++;
      candidate = 'rem_${base}_$suffix';
    }
    return candidate;
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }
}
