import 'enums.dart';

/// Условие подбора.
class Rule {
  const Rule({
    required this.field,
    required this.op,
    required this.value,
    required this.description,
    required this.sortOrder,
    required this.groupCode,
  });

  final RuleField field;
  final RuleOp op;

  /// Целое число, строка или список строк/чисел.
  /// Тип проверяется `SeedValidator` до запуска приложения.
  final Object value;
  final String description;
  final int sortOrder;
  final String groupCode;
}

/// Группа условий. Группы соединяются через AND.
class RuleGroup {
  const RuleGroup({
    required this.code,
    required this.operator,
    required this.sortOrder,
    required this.rules,
  });

  final String code;
  final RuleOperator operator;
  final int sortOrder;
  final List<Rule> rules;
}

/// Связь меры с жизненной ситуацией.
class SituationLink {
  const SituationLink({
    required this.situationCode,
    required this.relevanceNote,
    required this.sortOrder,
  });

  final String situationCode;
  final String relevanceNote;
  final int sortOrder;
}

/// Связь меры с документом.
class MeasureDocument {
  const MeasureDocument({
    required this.documentCode,
    required this.required,
    required this.copies,
    required this.validityText,
    required this.note,
    required this.sortOrder,
  });

  final String documentCode;
  final bool required;
  final int copies;
  final String validityText;
  final String note;
  final int sortOrder;
}
