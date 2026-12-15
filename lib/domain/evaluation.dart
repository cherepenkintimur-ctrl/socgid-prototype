import '../data/models/enums.dart';
import '../data/models/measure.dart';
import 'publication_filter.dart';
import 'rules/profile.dart';
import 'rules/rule_engine.dart';

/// Итог подбора для одной меры с объяснениями.
class MeasureEvaluation {
  const MeasureEvaluation({
    required this.measure,
    required this.rules,
    required this.publication,
    required this.status,
    required this.notes,
  });

  final Measure measure;
  final RuleEvaluation rules;
  final PublicationCheck publication;
  final EligibilityStatus status;
  final List<String> notes;

  bool get isEligible => status == EligibilityStatus.eligible;
  bool get needsCheck => status == EligibilityStatus.needsCheck;
  bool get isNotEligible => status == EligibilityStatus.notEligible;
}

/// Применяет трёхзначную логику, ручную проверку, доход и устаревание.
MeasureEvaluation evaluateMeasure({
  required Measure measure,
  required SelectionProfile profile,
  required PublicationCheck publication,
  required RuleEngine engine,
}) {
  final rules = engine.evaluate(measure, profile);
  final notes = <String>[];

  EligibilityStatus status;
  if (rules.result.isNo) {
    status = EligibilityStatus.notEligible;
  } else if (measure.manualCheckRequired || measure.incomeDependent) {
    status = EligibilityStatus.needsCheck;
  } else if (rules.result.isUnknown) {
    status = EligibilityStatus.needsCheck;
  } else {
    status = EligibilityStatus.eligible;
  }

  if (status == EligibilityStatus.eligible && publication.hasStaleWarning) {
    status = EligibilityStatus.needsCheck;
  }

  if (!rules.hasGroups) {
    notes.add(
      'Условия подбора не заданы. Право на меру нужно уточнить в КСЗН.',
    );
  } else if (rules.result.isUnknown) {
    final missing = rules.unknownRules
        .map((rule) => rule.rule.field.label.toLowerCase())
        .toSet()
        .join(', ');
    if (missing.isNotEmpty) {
      notes.add('Не хватает данных: $missing.');
    }
  }
  if (measure.manualCheckRequired) {
    final note = measure.manualCheckNote?.trim();
    notes.add(
      note == null || note.isEmpty
          ? 'Есть условия, которые проверяет КСЗН.'
          : 'Проверка в КСЗН: $note',
    );
  }
  if (measure.incomeDependent) {
    notes.add('Право зависит от дохода — сумму и право нужно уточнить в КСЗН.');
  }
  if (publication.verificationStale) {
    notes.add(
      'Сведения требуют повторной проверки: проверка старше 12 месяцев.',
    );
  }
  if (publication.validityConfirmationStale) {
    notes.add(
      'Требуется подтверждение срока действия: подтверждение старше 12 месяцев.',
    );
  }
  if (measure.verificationStatus == VerificationStatus.training) {
    notes.add(
      'Учебный пример, не проверено. Не является официальной консультацией.',
    );
  }

  return MeasureEvaluation(
    measure: measure,
    rules: rules,
    publication: publication,
    status: status,
    notes: notes,
  );
}
