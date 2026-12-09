import '../../core/dates.dart';

/// Тип напоминания: о мере, о заявлении или своё.
enum ReminderKind {
  measure('measure', 'Мера'),
  application('application', 'Заявление'),
  custom('custom', 'Своё');

  const ReminderKind(this.code, this.label);

  final String code;
  final String label;

  static ReminderKind fromCode(String? code) {
    for (final value in values) {
      if (value.code == code) {
        return value;
      }
    }
    return ReminderKind.custom;
  }
}

/// Локальное напоминание. Приложение не отправляет push-уведомления:
/// напоминание показывается на главной и в разделе «Напоминания».
class Reminder {
  const Reminder({
    required this.id,
    required this.title,
    required this.kind,
    required this.dueDate,
    required this.createdAt,
    this.note = '',
    this.measureCode,
    this.applicationId,
    this.isDone = false,
    this.doneAt,
  });

  final String id;
  final String title;
  final String note;
  final ReminderKind kind;
  final DateTime dueDate;
  final DateTime createdAt;
  final String? measureCode;
  final String? applicationId;
  final bool isDone;
  final DateTime? doneAt;

  bool isOverdue(DateTime today) =>
      !isDone && dateOnly(dueDate).isBefore(dateOnly(today));

  bool isToday(DateTime today) => !isDone && isSameDate(dueDate, today);

  /// Дней до срока: 0 — сегодня, отрицательное — просрочено.
  int daysLeft(DateTime today) => daysBetweenDates(today, dueDate);

  String get kindLabel => kind.label;

  Reminder copyWith({
    String? title,
    String? note,
    DateTime? dueDate,
    bool? isDone,
    DateTime? doneAt,
    bool clearDoneAt = false,
  }) {
    return Reminder(
      id: id,
      title: title ?? this.title,
      note: note ?? this.note,
      kind: kind,
      dueDate: dueDate ?? this.dueDate,
      createdAt: createdAt,
      measureCode: measureCode,
      applicationId: applicationId,
      isDone: isDone ?? this.isDone,
      doneAt: clearDoneAt ? null : (doneAt ?? this.doneAt),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'note': note,
      'kind': kind.code,
      'due_date': dateKey(dueDate),
      'created_at': createdAt.toUtc().toIso8601String(),
      if (measureCode != null) 'measure_code': measureCode,
      if (applicationId != null) 'application_id': applicationId,
      'is_done': isDone,
      if (doneAt != null) 'done_at': doneAt!.toUtc().toIso8601String(),
    };
  }

  static Reminder? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final dueDate = json['due_date'] is String
        ? parseDateKey(json['due_date'] as String)
        : null;
    if (id is! String || id.trim().isEmpty) {
      return null;
    }
    if (title is! String || title.trim().isEmpty) {
      return null;
    }
    if (dueDate == null) {
      return null;
    }
    final createdAt = json['created_at'] is String
        ? DateTime.tryParse(json['created_at'] as String)
        : null;
    final doneAt = json['done_at'] is String
        ? DateTime.tryParse(json['done_at'] as String)
        : null;
    return Reminder(
      id: id,
      title: title,
      note: json['note'] is String ? json['note'] as String : '',
      kind: ReminderKind.fromCode(
        json['kind'] is String ? json['kind'] as String : null,
      ),
      dueDate: dueDate,
      createdAt:
          createdAt ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      measureCode: json['measure_code'] is String
          ? json['measure_code'] as String
          : null,
      applicationId: json['application_id'] is String
          ? json['application_id'] as String
          : null,
      isDone: json['is_done'] == true,
      doneAt: doneAt,
    );
  }
}
