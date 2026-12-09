import 'package:flutter_test/flutter_test.dart';
import 'package:socgid/data/models/enums.dart';
import 'package:socgid/domain/territory_policy.dart';

import 'support/fixtures.dart';

void main() {
  final policy = TerritoryPolicy(buildTerritorySeed());

  test('федеральная мера применима на всех уровнях', () {
    final measure = buildMeasure(
      territoryCode: 'RF',
      level: TerritoryLevel.federal,
    );
    expect(policy.isApplicable(measure, 'RF'), isTrue);
    expect(policy.isApplicable(measure, '42'), isTrue);
    expect(policy.isApplicable(measure, '42-topki'), isTrue);
    expect(policy.isApplicable(measure, '42-other'), isTrue);
  });

  test('региональная мера применима в муниципалитетах региона', () {
    final measure = buildMeasure(
      territoryCode: '42',
      level: TerritoryLevel.regional,
    );
    expect(policy.isApplicable(measure, '42'), isTrue);
    expect(policy.isApplicable(measure, '42-topki'), isTrue);
    expect(policy.isApplicable(measure, '42-other'), isTrue);
    expect(policy.isApplicable(measure, 'RF'), isFalse);
  });

  test('муниципальная мера применима только в своём округе', () {
    final measure = buildMeasure(
      territoryCode: '42-topki',
      level: TerritoryLevel.municipal,
    );
    expect(policy.isApplicable(measure, '42-topki'), isTrue);
    expect(policy.isApplicable(measure, '42-other'), isFalse);
    expect(policy.isApplicable(measure, '42'), isFalse);
    expect(policy.isApplicable(measure, 'RF'), isFalse);
  });

  test('неизвестная территория не принимается', () {
    final measure = buildMeasure();
    expect(policy.isKnown('unknown'), isFalse);
    expect(policy.isApplicable(measure, 'unknown'), isFalse);
    expect(policy.labelFor('unknown'), 'unknown');
  });

  test('цепочка территорий включает родителей', () {
    final measure = buildMeasure(
      territoryCode: '42-topki',
      level: TerritoryLevel.municipal,
    );
    expect(policy.applicableCodesFor(measure), ['42-topki', '42', 'RF']);
  });

  test('список выбираемых территорий отсортирован по уровню', () {
    final levels = policy.selectableTerritories
        .map((item) => item.level)
        .toList();
    expect(levels.first, TerritoryLevel.federal);
    expect(levels.last, TerritoryLevel.municipal);
  });
}
