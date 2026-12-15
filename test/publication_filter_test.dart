import 'package:flutter_test/flutter_test.dart';
import 'package:socgid/data/models/enums.dart';
import 'package:socgid/domain/publication_filter.dart';

import 'support/fixtures.dart';

void main() {
  final today = DateTime(2026, 12, 2);
  final draftFilter = PublicationFilter(
    seedStatus: SeedStatus.draftSeed,
    today: today,
  );
  final verifiedFilter = PublicationFilter(
    seedStatus: SeedStatus.verified,
    today: today,
  );

  test('draft не виден в списках', () {
    final measure = buildMeasure(status: MeasureStatus.draft);
    final check = draftFilter.check(measure);
    expect(check.state, MeasureAccessState.draft);
    expect(check.visibleInLists, isFalse);
    expect(check.canUseActions, isFalse);
  });

  test('archived не виден в списках', () {
    final measure = buildMeasure(status: MeasureStatus.archived);
    final check = draftFilter.check(measure);
    expect(check.state, MeasureAccessState.archived);
    expect(check.visibleInLists, isFalse);
  });

  test('training виден только в draft_seed', () {
    final measure = buildMeasure();
    final draftCheck = draftFilter.check(measure);
    expect(draftCheck.state, MeasureAccessState.training);
    expect(draftCheck.visibleInLists, isTrue);
    expect(draftCheck.badge, 'Учебный пример');

    final verifiedCheck = verifiedFilter.check(measure);
    expect(verifiedCheck.state, MeasureAccessState.unverified);
    expect(verifiedCheck.visibleInLists, isFalse);
  });

  test('verified виден и получает бейдж проверки командой проекта', () {
    final measure = buildMeasure(
      verificationStatus: VerificationStatus.verified,
      verifiedAt: DateTime(2026, 11, 1),
      verifiedBy: 'Черепенькин Т.А., Ударцев Степан',
    );
    final check = verifiedFilter.check(measure);
    expect(check.state, MeasureAccessState.visible);
    expect(check.visibleInLists, isTrue);
    expect(check.badge, 'Проверено командой проекта по официальным источникам');
    expect(check.hasStaleWarning, isFalse);
  });

  test('истёкшая мера блокируется', () {
    final measure = buildMeasure(validTo: DateTime(2026, 12, 1));
    final check = draftFilter.check(measure);
    expect(check.state, MeasureAccessState.expired);
    expect(check.message, contains('утратила силу'));
  });

  test('мера со сроком действия сегодня ещё видна', () {
    final measure = buildMeasure(validTo: DateTime(2026, 12, 2));
    final check = draftFilter.check(measure);
    expect(check.state, MeasureAccessState.training);
    expect(check.visibleInLists, isTrue);
  });

  test('мера из будущего блокируется', () {
    final measure = buildMeasure(validFrom: DateTime(2026, 12, 3));
    final check = draftFilter.check(measure);
    expect(check.state, MeasureAccessState.future);
  });

  test('unverified не публикуется', () {
    final measure = buildMeasure(
      verificationStatus: VerificationStatus.unverified,
      verifiedAt: null,
      verifiedBy: null,
    );
    final check = draftFilter.check(measure);
    expect(check.state, MeasureAccessState.unverified);
    expect(check.visibleInLists, isFalse);
  });

  test('NULL-срок без подтверждения блокируется', () {
    final measure = buildMeasure(
      validFrom: null,
      validTo: null,
      validityConfirmed: false,
      validityConfirmedAt: null,
    );
    final check = draftFilter.check(measure);
    expect(check.state, MeasureAccessState.validityUnknown);
    expect(check.visibleInLists, isFalse);
  });

  test('NULL-срок с подтверждением виден', () {
    final measure = buildMeasure(
      validFrom: null,
      validTo: null,
      validityConfirmed: true,
      validityConfirmedAt: DateTime(2026, 11, 1),
    );
    final check = draftFilter.check(measure);
    expect(check.state, MeasureAccessState.training);
    expect(check.visibleInLists, isTrue);
  });

  test('подтверждение срока в будущем блокируется', () {
    final measure = buildMeasure(validityConfirmedAt: DateTime(2026, 12, 3));
    final check = draftFilter.check(measure);
    expect(check.state, MeasureAccessState.validityUnknown);
  });

  test('устаревшая проверка не скрывает меру, но даёт предупреждение', () {
    final measure = buildMeasure(
      verifiedAt: DateTime(2024, 1, 1),
      validityConfirmedAt: DateTime(2026, 11, 1),
    );
    final check = draftFilter.check(measure);
    expect(check.visibleInLists, isTrue);
    expect(check.verificationStale, isTrue);
    expect(check.hasStaleWarning, isTrue);
    expect(check.badge, 'Учебный пример');
  });

  test('устаревшее подтверждение срока даёт предупреждение', () {
    final measure = buildMeasure(
      verifiedAt: DateTime(2026, 11, 1),
      validityConfirmedAt: DateTime(2024, 1, 1),
    );
    final check = draftFilter.check(measure);
    expect(check.visibleInLists, isTrue);
    expect(check.validityConfirmationStale, isTrue);
    expect(check.hasStaleWarning, isTrue);
  });
}
