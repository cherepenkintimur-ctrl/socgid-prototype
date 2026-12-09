import '../../core/dates.dart';

/// Статус заявления в локальном трекере.
enum ApplicationStatus {
  planned('planned', 'Планирую'),
  submitted('submitted', 'Подано'),
  inReview('in_review', 'На рассмотрении'),
  needsDocuments('needs_documents', 'Нужны документы'),
  approved('approved', 'Одобрено'),
  rejected('rejected', 'Отказ'),
  closed('closed', 'Завершено');

  const ApplicationStatus(this.code, this.label);

  final String code;
  final String label;

  static ApplicationStatus fromCode(String? code) {
    for (final value in values) {
      if (value.code == code) {
        return value;
      }
    }
    return ApplicationStatus.planned;
  }
}

/// Запись о заявлении на меру поддержки. Хранится только на устройстве.
class ApplicationRecord {
  const ApplicationRecord({
    required this.id,
    required this.measureCode,
    required this.measureTitle,
    required this.authority,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.submittedAt,
    this.expectedAt,
    this.decisionAt,
    this.note = '',
  });

  final String id;
  final String measureCode;

  /// Снимок названия и органа: карточка остаётся понятной, даже если
  /// импортированный набор данных изменится.
  final String measureTitle;
  final String authority;
  final ApplicationStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? submittedAt;
  final DateTime? expectedAt;
  final DateTime? decisionAt;
  final String note;

  bool get isActive =>
      status == ApplicationStatus.planned ||
      status == ApplicationStatus.submitted ||
      status == ApplicationStatus.inReview ||
      status == ApplicationStatus.needsDocuments;

  bool get isFinished => !isActive;

  bool get isApproved => status == ApplicationStatus.approved;

  bool get isRejected => status == ApplicationStatus.rejected;

  bool isOverdue(DateTime today) {
    final expected = expectedAt;
    if (!isActive || expected == null) {
      return false;
    }
    return dateOnly(expected).isBefore(dateOnly(today));
  }

  int? daysUntilExpected(DateTime today) {
    final expected = expectedAt;
    if (expected == null) {
      return null;
    }
    return daysBetweenDates(today, expected);
  }

  ApplicationRecord copyWith({
    ApplicationStatus? status,
    DateTime? updatedAt,
    DateTime? submittedAt,
    DateTime? expectedAt,
    bool clearExpectedAt = false,
    DateTime? decisionAt,
    String? note,
  }) {
    return ApplicationRecord(
      id: id,
      measureCode: measureCode,
      measureTitle: measureTitle,
      authority: authority,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      submittedAt: submittedAt ?? this.submittedAt,
      expectedAt: clearExpectedAt ? null : (expectedAt ?? this.expectedAt),
      decisionAt: decisionAt ?? this.decisionAt,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'measure_code': measureCode,
      'measure_title': measureTitle,
      'authority': authority,
      'status': status.code,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
      if (submittedAt != null) 'submitted_at': dateKey(submittedAt!),
      if (expectedAt != null) 'expected_at': dateKey(expectedAt!),
      if (decisionAt != null) 'decision_at': dateKey(decisionAt!),
      if (note.trim().isNotEmpty) 'note': note,
    };
  }

  static ApplicationRecord? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final measureCode = json['measure_code'];
    if (id is! String || id.trim().isEmpty) {
      return null;
    }
    if (measureCode is! String || measureCode.trim().isEmpty) {
      return null;
    }
    final createdAt = _parseTimestamp(json['created_at']);
    final updatedAt = _parseTimestamp(json['updated_at']);
    return ApplicationRecord(
      id: id,
      measureCode: measureCode,
      measureTitle: json['measure_title'] is String
          ? json['measure_title'] as String
          : measureCode,
      authority: json['authority'] is String ? json['authority'] as String : '',
      status: ApplicationStatus.fromCode(
        json['status'] is String ? json['status'] as String : null,
      ),
      createdAt: createdAt ?? DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt:
          updatedAt ?? createdAt ?? DateTime.fromMillisecondsSinceEpoch(0),
      submittedAt: _parseDate(json['submitted_at']),
      expectedAt: _parseDate(json['expected_at']),
      decisionAt: _parseDate(json['decision_at']),
      note: json['note'] is String ? json['note'] as String : '',
    );
  }

  static DateTime? _parseDate(Object? value) {
    return value is String ? parseDateKey(value) : null;
  }

  static DateTime? _parseTimestamp(Object? value) {
    if (value is! String) {
      return null;
    }
    return DateTime.tryParse(value);
  }
}
