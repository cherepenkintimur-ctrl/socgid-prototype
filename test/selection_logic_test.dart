import 'package:flutter_test/flutter_test.dart';
import 'package:socgid/data/models/enums.dart';
import 'package:socgid/data/models/seed_data.dart';
import 'package:socgid/domain/evaluation.dart';
import 'package:socgid/domain/publication_filter.dart';
import 'package:socgid/domain/rules/profile.dart';
import 'package:socgid/domain/rules/rule_engine.dart';

import 'support/fixtures.dart';

void main() {
  late SeedData seed;
  late PublicationFilter publication;

  setUpAll(() async {
    seed = await loadSeed();
    publication = PublicationFilter(
      seedStatus: SeedStatus.verified,
      today: DateTime(2026, 12, 15),
    );
  });

  MeasureEvaluation evaluate(String code, SelectionProfile profile) {
    final measure = seed.measureByCode[code]!;
    return evaluateMeasure(
      measure: measure,
      profile: profile,
      publication: publication.check(measure),
      engine: const RuleEngine(),
    );
  }

  test('пособие на ребёнка не срабатывает по одному факту наличия детей', () {
    final result = evaluate(
      'child_benefit',
      const SelectionProfile(childrenCount: 1),
    );
    expect(result.status, EligibilityStatus.needsCheck);
    expect(result.isEligible, isFalse);
  });

  test('пособие при рождении учитывает возраст ребёнка', () {
    final olderChild = evaluate(
      'birth_benefit',
      const SelectionProfile(childrenCount: 1, newbornUnder6Months: false),
    );
    expect(olderChild.status, EligibilityStatus.notEligible);

    final newborn = evaluate(
      'birth_benefit',
      const SelectionProfile(childrenCount: 1, newbornUnder6Months: true),
    );
    expect(newborn.status, EligibilityStatus.eligible);
  });

  test('помощь малоимущим требует подтверждения дохода', () {
    final unknown = evaluate(
      'social_help_low_income',
      const SelectionProfile(),
    );
    expect(unknown.status, EligibilityStatus.needsCheck);

    final above = evaluate(
      'social_help_low_income',
      const SelectionProfile(incomeBelowMinimum: false),
    );
    expect(above.status, EligibilityStatus.notEligible);

    final below = evaluate(
      'social_help_low_income',
      const SelectionProfile(incomeBelowMinimum: true),
    );
    expect(below.status, EligibilityStatus.needsCheck);
  });

  test('экстренная помощь учитывает трудную жизненную ситуацию', () {
    final unknown = evaluate(
      'targeted_family_help',
      const SelectionProfile(ageGroup: AgeGroup.age18to59),
    );
    expect(unknown.status, EligibilityStatus.needsCheck);
    expect(
      unknown.notes.any(
        (note) => note.toLowerCase().contains('трудная жизненная'),
      ),
      isTrue,
    );

    final no = evaluate(
      'targeted_family_help',
      const SelectionProfile(
        ageGroup: AgeGroup.age18to59,
        difficultLifeSituation: false,
      ),
    );
    expect(no.status, EligibilityStatus.notEligible);
  });

  test('пособие на погребение проверяет основание и заявителя', () {
    final incomplete = evaluate(
      'funeral_benefit',
      const SelectionProfile(burialGroundExists: true),
    );
    expect(incomplete.status, EligibilityStatus.needsCheck);

    final noGround = evaluate(
      'funeral_benefit',
      const SelectionProfile(burialGroundExists: false, burialApplicant: true),
    );
    expect(noGround.status, EligibilityStatus.notEligible);

    final full = evaluate(
      'funeral_benefit',
      const SelectionProfile(burialGroundExists: true, burialApplicant: true),
    );
    expect(full.status, EligibilityStatus.needsCheck);
  });
}
