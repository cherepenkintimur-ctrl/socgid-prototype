import 'package:flutter_test/flutter_test.dart';
import 'package:socgid/data/models/enums.dart';
import 'package:socgid/domain/evaluation.dart';
import 'package:socgid/domain/publication_filter.dart';
import 'package:socgid/domain/rules/profile.dart';
import 'package:socgid/domain/rules/rule_engine.dart';
import 'package:socgid/domain/rules/tri_state.dart';

import 'support/fixtures.dart';

void main() {
  const engine = RuleEngine();
  final today = DateTime(2026, 12, 2);
  final publication = PublicationFilter(
    seedStatus: SeedStatus.draftSeed,
    today: today,
  );

  final largeFamilyGroup = buildGroup(
    code: 'rg_large',
    rules: [
      buildRule(
        field: RuleField.childrenCount,
        op: RuleOp.gte,
        value: 3,
        description: 'Трое или больше детей',
        groupCode: 'rg_large',
      ),
      buildRule(
        field: RuleField.beneficiaryCategory,
        op: RuleOp.eq,
        value: 'large_family',
        description: 'Многодетная семья',
        groupCode: 'rg_large',
        sortOrder: 2,
      ),
    ],
  );

  group('RuleEngine', () {
    test('AND: все условия выполнены', () {
      final measure = buildMeasure(ruleGroups: [largeFamilyGroup]);
      final result = engine.evaluate(
        measure,
        const SelectionProfile(
          childrenCount: 3,
          ageGroup: AgeGroup.age18to59,
          beneficiaryCategory: BeneficiaryCategory.largeFamily,
        ),
      );
      expect(result.result, TriState.yes);
    });

    test('AND: одно условие FALSE даёт FALSE', () {
      final measure = buildMeasure(ruleGroups: [largeFamilyGroup]);
      final result = engine.evaluate(
        measure,
        const SelectionProfile(
          childrenCount: 1,
          beneficiaryCategory: BeneficiaryCategory.largeFamily,
        ),
      );
      expect(result.result, TriState.no);
    });

    test('AND: FALSE и UNKNOWN дают FALSE', () {
      final measure = buildMeasure(
        ruleGroups: [
          buildGroup(
            rules: [
              buildRule(value: 3, description: 'Дети'),
              buildRule(
                field: RuleField.ageGroup,
                op: RuleOp.inList,
                value: ['18_59', '60_plus'],
                description: 'Возраст',
                sortOrder: 2,
              ),
            ],
          ),
        ],
      );
      final result = engine.evaluate(
        measure,
        const SelectionProfile(childrenCount: 1),
      );
      expect(result.result, TriState.no);
    });

    test('AND: TRUE и UNKNOWN дают UNKNOWN', () {
      final measure = buildMeasure(
        ruleGroups: [
          buildGroup(
            rules: [
              buildRule(value: 3, description: 'Дети'),
              buildRule(
                field: RuleField.ageGroup,
                op: RuleOp.inList,
                value: ['18_59', '60_plus'],
                description: 'Возраст',
                sortOrder: 2,
              ),
            ],
          ),
        ],
      );
      final result = engine.evaluate(
        measure,
        const SelectionProfile(childrenCount: 3),
      );
      expect(result.result, TriState.unknown);
      expect(result.unknownRules, hasLength(1));
    });

    test('OR: достаточно одного TRUE', () {
      final measure = buildMeasure(
        ruleGroups: [
          buildGroup(
            code: 'rg_or',
            operator: RuleOperator.or,
            rules: [
              buildRule(
                field: RuleField.beneficiaryCategory,
                op: RuleOp.eq,
                value: 'disabled',
                description: 'Инвалидность',
                groupCode: 'rg_or',
              ),
              buildRule(
                field: RuleField.ageGroup,
                op: RuleOp.eq,
                value: '60_plus',
                description: '60 лет и старше',
                groupCode: 'rg_or',
                sortOrder: 2,
              ),
            ],
          ),
        ],
      );
      final result = engine.evaluate(
        measure,
        const SelectionProfile(
          ageGroup: AgeGroup.age60plus,
          beneficiaryCategory: BeneficiaryCategory.none,
        ),
      );
      expect(result.result, TriState.yes);
    });

    test('OR: FALSE и UNKNOWN дают UNKNOWN', () {
      final measure = buildMeasure(
        ruleGroups: [
          buildGroup(
            code: 'rg_or',
            operator: RuleOperator.or,
            rules: [
              buildRule(
                field: RuleField.beneficiaryCategory,
                op: RuleOp.eq,
                value: 'disabled',
                description: 'Инвалидность',
                groupCode: 'rg_or',
              ),
              buildRule(
                field: RuleField.ageGroup,
                op: RuleOp.eq,
                value: '60_plus',
                description: '60 лет и старше',
                groupCode: 'rg_or',
                sortOrder: 2,
              ),
            ],
          ),
        ],
      );
      final result = engine.evaluate(
        measure,
        const SelectionProfile(beneficiaryCategory: BeneficiaryCategory.none),
      );
      expect(result.result, TriState.unknown);
    });

    test('мера без групп требует уточнения, а не считается подходящей', () {
      final result = engine.evaluate(buildMeasure(), const SelectionProfile());
      expect(result.result, TriState.unknown);
      expect(result.hasGroups, isFalse);
    });

    test('логическое условие: true, false и «не знаю»', () {
      final measure = buildMeasure(
        ruleGroups: [
          buildGroup(
            rules: [
              buildRule(
                field: RuleField.newbornUnder6Months,
                op: RuleOp.eq,
                value: true,
                description: 'Ребёнку нет 6 месяцев',
              ),
            ],
          ),
        ],
      );

      expect(
        engine
            .evaluate(
              measure,
              const SelectionProfile(newbornUnder6Months: true),
            )
            .result,
        TriState.yes,
      );
      expect(
        engine
            .evaluate(
              measure,
              const SelectionProfile(newbornUnder6Months: false),
            )
            .result,
        TriState.no,
      );
      expect(
        engine.evaluate(measure, const SelectionProfile()).result,
        TriState.unknown,
      );
    });

    test('неподтверждённое обязательное условие не даёт «Подходит»', () {
      final measure = buildMeasure(
        ruleGroups: [
          buildGroup(
            rules: [
              buildRule(
                field: RuleField.incomeBelowMinimum,
                op: RuleOp.eq,
                value: true,
                description: 'Доход ниже прожиточного минимума',
              ),
            ],
          ),
        ],
      );
      final evaluation = evaluateMeasure(
        measure: measure,
        profile: const SelectionProfile(),
        publication: publication.check(measure),
        engine: engine,
      );
      expect(evaluation.status, EligibilityStatus.needsCheck);
      expect(evaluation.isEligible, isFalse);
    });
  });

  group('evaluateMeasure', () {
    test('eligible при TRUE без ручной проверки и дохода', () {
      final measure = buildMeasure(ruleGroups: [largeFamilyGroup]);
      final evaluation = evaluateMeasure(
        measure: measure,
        profile: const SelectionProfile(
          childrenCount: 3,
          beneficiaryCategory: BeneficiaryCategory.largeFamily,
        ),
        publication: publication.check(measure),
        engine: engine,
      );
      expect(evaluation.status, EligibilityStatus.eligible);
      expect(evaluation.isEligible, isTrue);
    });

    test('UNKNOWN даёт needsCheck', () {
      final measure = buildMeasure(ruleGroups: [largeFamilyGroup]);
      final evaluation = evaluateMeasure(
        measure: measure,
        profile: const SelectionProfile(childrenCount: 3),
        publication: publication.check(measure),
        engine: engine,
      );
      expect(evaluation.status, EligibilityStatus.needsCheck);
    });

    test('FALSE даёт notEligible даже при ручной проверке', () {
      final measure = buildMeasure(
        ruleGroups: [largeFamilyGroup],
        manualCheckRequired: true,
        manualCheckNote: 'Нужна справка о составе семьи.',
      );
      final evaluation = evaluateMeasure(
        measure: measure,
        profile: const SelectionProfile(
          childrenCount: 1,
          beneficiaryCategory: BeneficiaryCategory.largeFamily,
        ),
        publication: publication.check(measure),
        engine: engine,
      );
      expect(evaluation.status, EligibilityStatus.notEligible);
      expect(evaluation.notes.any((note) => note.contains('КСЗН')), isTrue);
    });

    test('incomeDependent даёт needsCheck при TRUE', () {
      final measure = buildMeasure(incomeDependent: true);
      final evaluation = evaluateMeasure(
        measure: measure,
        profile: const SelectionProfile(),
        publication: publication.check(measure),
        engine: engine,
      );
      expect(evaluation.status, EligibilityStatus.needsCheck);
      expect(evaluation.notes.any((note) => note.contains('доход')), isTrue);
    });

    test('manualCheckRequired даёт needsCheck и пояснение', () {
      final measure = buildMeasure(
        manualCheckRequired: true,
        manualCheckNote: 'Проверить состав семьи в КСЗН.',
      );
      final evaluation = evaluateMeasure(
        measure: measure,
        profile: const SelectionProfile(),
        publication: publication.check(measure),
        engine: engine,
      );
      expect(evaluation.status, EligibilityStatus.needsCheck);
      expect(
        evaluation.notes.any((note) => note.contains('состав семьи')),
        isTrue,
      );
    });

    test('устаревшая проверка переводит eligible в needsCheck', () {
      final measure = buildMeasure(
        verifiedAt: DateTime(2024, 1, 1),
        validityConfirmedAt: DateTime(2026, 11, 1),
      );
      final check = publication.check(measure);
      expect(check.verificationStale, isTrue);
      final evaluation = evaluateMeasure(
        measure: measure,
        profile: const SelectionProfile(),
        publication: check,
        engine: engine,
      );
      expect(evaluation.status, EligibilityStatus.needsCheck);
      expect(
        evaluation.notes.any((note) => note.contains('повторной проверки')),
        isTrue,
      );
    });
  });
}
