import '../../data/models/enums.dart';
import '../../data/models/measure.dart';
import '../../data/models/rule.dart';
import 'profile.dart';
import 'tri_state.dart';

/// Результат одного условия.
class RuleOutcome {
  const RuleOutcome({
    required this.rule,
    required this.result,
    required this.explanation,
  });

  final Rule rule;
  final TriState result;
  final String explanation;

  String get resultLabel => switch (result) {
    TriState.yes => 'выполняется',
    TriState.no => 'не выполняется',
    TriState.unknown => 'недостаточно данных',
  };
}

/// Результат группы условий.
class GroupOutcome {
  const GroupOutcome({
    required this.group,
    required this.result,
    required this.rules,
  });

  final RuleGroup group;
  final TriState result;
  final List<RuleOutcome> rules;
}

/// Результат вычисления всех групп меры.
class RuleEvaluation {
  const RuleEvaluation({required this.result, required this.groups});

  final TriState result;
  final List<GroupOutcome> groups;

  bool get hasGroups => groups.isNotEmpty;

  List<RuleOutcome> get allRules =>
      groups.expand((group) => group.rules).toList(growable: false);

  List<RuleOutcome> get unknownRules =>
      allRules.where((rule) => rule.result.isUnknown).toList(growable: false);
}

/// Чистый движок правил. Не зависит от UI и хранилища.
class RuleEngine {
  const RuleEngine();

  RuleEvaluation evaluate(Measure measure, SelectionProfile profile) {
    final groups = measure.sortedRuleGroups
        .map((group) => _evaluateGroup(group, profile))
        .toList(growable: false);
    // Пустой набор условий означает, что приложение не может подтвердить
    // право на меру. Такой результат должен уходить в «Нужно уточнить»,
    // а не превращаться в «Подходит» по умолчанию.
    final overall = groups.isEmpty
        ? TriState.unknown
        : andAll(groups.map((group) => group.result));
    return RuleEvaluation(result: overall, groups: groups);
  }

  GroupOutcome _evaluateGroup(RuleGroup group, SelectionProfile profile) {
    final rules = group.rules
        .map((rule) => _evaluateRule(rule, profile))
        .toList(growable: false);
    final result = group.operator == RuleOperator.and
        ? andAll(rules.map((rule) => rule.result))
        : orAll(rules.map((rule) => rule.result));
    return GroupOutcome(group: group, result: result, rules: rules);
  }

  RuleOutcome _evaluateRule(Rule rule, SelectionProfile profile) {
    final fieldValue = _valueOf(rule.field, profile);
    if (fieldValue == null) {
      return RuleOutcome(
        rule: rule,
        result: TriState.unknown,
        explanation:
            '${rule.description}. Не хватает данных: ${rule.field.label.toLowerCase()}.',
      );
    }

    final result = _compare(rule, fieldValue);
    return RuleOutcome(
      rule: rule,
      result: result,
      explanation: '${rule.description}. ${_resultExplanation(result)}',
    );
  }

  Object? _valueOf(RuleField field, SelectionProfile profile) {
    return switch (field) {
      RuleField.childrenCount => profile.childrenCount,
      RuleField.ageGroup => profile.ageGroup?.code,
      RuleField.beneficiaryCategory => profile.beneficiaryCategory?.code,
      RuleField.incomeBelowMinimum => profile.incomeBelowMinimum,
      RuleField.childHasDisabilityOrHiv => profile.childHasDisabilityOrHiv,
      RuleField.newbornUnder6Months => profile.newbornUnder6Months,
      RuleField.difficultLifeSituation => profile.difficultLifeSituation,
      RuleField.housingCostsExceedLimit => profile.housingCostsExceedLimit,
      RuleField.burialGroundExists => profile.burialGroundExists,
      RuleField.burialApplicant => profile.burialApplicant,
      RuleField.specialMerit => profile.specialMerit,
    };
  }

  TriState _compare(Rule rule, Object fieldValue) {
    final expected = rule.value;
    switch (rule.op) {
      case RuleOp.gte:
        if (fieldValue is int && expected is int) {
          return fieldValue >= expected ? TriState.yes : TriState.no;
        }
        return TriState.unknown;
      case RuleOp.lte:
        if (fieldValue is int && expected is int) {
          return fieldValue <= expected ? TriState.yes : TriState.no;
        }
        return TriState.unknown;
      case RuleOp.eq:
        if (fieldValue is int && expected is int) {
          return fieldValue == expected ? TriState.yes : TriState.no;
        }
        if (fieldValue is String && expected is String) {
          return fieldValue == expected ? TriState.yes : TriState.no;
        }
        if (fieldValue is bool && expected is bool) {
          return fieldValue == expected ? TriState.yes : TriState.no;
        }
        return TriState.unknown;
      case RuleOp.inList:
        if (expected is! List) {
          return TriState.unknown;
        }
        return expected.contains(fieldValue) ? TriState.yes : TriState.no;
      case RuleOp.notIn:
        if (expected is! List) {
          return TriState.unknown;
        }
        return expected.contains(fieldValue) ? TriState.no : TriState.yes;
    }
  }

  String _resultExplanation(TriState result) {
    return switch (result) {
      TriState.yes => 'Условие выполняется.',
      TriState.no => 'Условие не выполняется.',
      TriState.unknown => 'Недостаточно данных для проверки условия.',
    };
  }
}
