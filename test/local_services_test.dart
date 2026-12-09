import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:socgid/data/models/application_record.dart';
import 'package:socgid/data/models/enums.dart';
import 'package:socgid/data/models/measure.dart';
import 'package:socgid/data/models/selection_history.dart';
import 'package:socgid/data/models/user_profile.dart';
import 'package:socgid/data/repositories/local_json_store.dart';
import 'package:socgid/data/repositories/seed_override_store.dart';
import 'package:socgid/domain/application_tracker.dart';
import 'package:socgid/domain/profile_service.dart';
import 'package:socgid/domain/reminder_service.dart';
import 'package:socgid/domain/seed_import_service.dart';

import 'support/fixtures.dart';

void main() {
  late Directory directory;
  late LocalJsonStore store;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('socgid_services_');
    store = LocalJsonStore(directory: directory);
  });

  tearDown(() async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });

  test('профиль сохраняется, перечитывается и удаляется', () async {
    final clock = DateTime(2026, 12, 7, 10, 30);
    final service = ProfileService(store, clock: () => clock);
    await service.load();
    expect(service.profile.isEmpty, isTrue);

    final saved = await service.save(
      const UserProfile(
        name: ' Анна ',
        childrenCount: 2,
        ageGroup: AgeGroup.age18to59,
        beneficiaryCategory: BeneficiaryCategory.largeFamily,
        territoryCode: '42-topki',
      ),
    );
    expect(saved, isTrue);
    expect(service.profile.name, 'Анна');
    expect(service.profile.updatedAt, clock.toUtc());
    expect(service.profile.hasAnswers, isTrue);

    final reloaded = ProfileService(LocalJsonStore(directory: directory));
    await reloaded.load();
    expect(reloaded.profile.name, 'Анна');
    expect(reloaded.profile.childrenCount, 2);
    expect(reloaded.profile.ageGroup, AgeGroup.age18to59);
    expect(
      reloaded.profile.beneficiaryCategory,
      BeneficiaryCategory.largeFamily,
    );
    expect(reloaded.profile.territoryCode, '42-topki');

    expect(await reloaded.clear(), isTrue);
    expect(reloaded.profile.isEmpty, isTrue);
    final empty = ProfileService(LocalJsonStore(directory: directory));
    await empty.load();
    expect(empty.profile.isEmpty, isTrue);
  });

  test('профиль хранит избранное и историю подборов', () async {
    final clock = DateTime(2026, 12, 7, 11, 15);
    final service = ProfileService(store, clock: () => clock);
    await service.load();

    expect(await service.toggleFavorite(' measure_1 '), isTrue);
    expect(await service.toggleFavorite('measure_2'), isTrue);
    expect(service.profile.isFavorite('measure_1'), isTrue);
    expect(service.profile.hasFavorites, isTrue);

    expect(await service.toggleFavorite('measure_1'), isTrue);
    expect(service.profile.isFavorite('measure_1'), isFalse);
    expect(service.profile.favoriteMeasureCodes, ['measure_2']);

    final entry = SelectionHistoryEntry(
      id: 'sel_1',
      createdAt: clock.toUtc(),
      situationCode: 'situation_1',
      situationTitle: 'Семья с детьми',
      eligibleCodes: const ['measure_2'],
      needsCheckCodes: const ['measure_3'],
      childrenCount: 2,
      ageGroup: AgeGroup.age18to59,
      beneficiaryCategory: BeneficiaryCategory.pensioner,
    );
    expect(await service.recordSelection(entry), isTrue);
    expect(service.profile.selectionHistory, hasLength(1));
    expect(
      service.profile.selectionHistory.single.answersSummary,
      contains('Пенсионер'),
    );

    final reloaded = ProfileService(LocalJsonStore(directory: directory));
    await reloaded.load();
    expect(reloaded.profile.favoriteMeasureCodes, ['measure_2']);
    expect(reloaded.profile.selectionHistory, hasLength(1));
    expect(
      reloaded.profile.selectionHistory.single.situationTitle,
      'Семья с детьми',
    );
    expect(reloaded.profile.selectionHistory.single.eligibleCodes, [
      'measure_2',
    ]);
    expect(
      reloaded.profile.selectionHistory.single.beneficiaryCategory,
      BeneficiaryCategory.pensioner,
    );

    expect(await reloaded.clearHistory(), isTrue);
    expect(reloaded.profile.selectionHistory, isEmpty);
    expect(reloaded.profile.favoriteMeasureCodes, ['measure_2']);
  });

  test('трекер заявлений ведёт статусы и сроки', () async {
    final clock = DateTime(2026, 12, 7, 10, 30);
    final tracker = ApplicationTracker(store, clock: () => clock);
    await tracker.load();

    final record = await tracker.addForMeasure(
      _measure(),
      expectedAt: DateTime(2026, 12, 20),
    );
    expect(record, isNotNull);
    expect(record!.status, ApplicationStatus.planned);
    expect(tracker.activeCount, 1);
    expect(tracker.overdueCount(DateTime(2026, 12, 21)), 1);

    expect(
      await tracker.updateStatus(record.id, ApplicationStatus.needsDocuments),
      isTrue,
    );
    final documents = tracker.byId(record.id)!;
    expect(documents.status, ApplicationStatus.needsDocuments);
    expect(documents.isActive, isTrue);
    expect(documents.submittedAt, DateTime(2026, 12, 7));
    expect(documents.expectedAt, DateTime(2026, 12, 20));

    final submitted = await tracker.updateStatus(
      record.id,
      ApplicationStatus.submitted,
    );
    expect(submitted, isTrue);
    final updated = tracker.byId(record.id)!;
    expect(updated.status, ApplicationStatus.submitted);
    expect(updated.submittedAt, DateTime(2026, 12, 7));
    expect(updated.expectedAt, DateTime(2026, 12, 20));

    expect(
      await tracker.updateStatus(record.id, ApplicationStatus.approved),
      isTrue,
    );
    expect(tracker.byId(record.id)!.isFinished, isTrue);
    expect(tracker.overdueCount(DateTime(2026, 12, 21)), 0);

    final noteSaved = await tracker.updateNote(record.id, '  Готово  ');
    expect(noteSaved, isTrue);
    expect(tracker.byId(record.id)!.note, 'Готово');

    final reloaded = ApplicationTracker(
      LocalJsonStore(directory: directory),
      clock: () => clock,
    );
    await reloaded.load();
    expect(reloaded.applications, hasLength(1));
    expect(reloaded.finished.single.status, ApplicationStatus.approved);
    expect(reloaded.finished.single.note, 'Готово');
  });

  test('напоминания создаются, откладываются и закрываются', () async {
    final clock = DateTime(2026, 12, 7, 10, 30);
    final service = ReminderService(store, clock: () => clock);
    await service.load();

    final reminder = await service.create(
      title: 'Позвонить в КСЗН',
      dueDate: DateTime(2026, 12, 7),
      note: 'Уточнить документы',
    );
    expect(reminder, isNotNull);
    expect(service.pendingCount, 1);
    expect(service.todayCount(clock), 1);
    expect(service.overdueCount(DateTime(2026, 12, 8)), 1);

    expect(await service.snooze(reminder!.id, 3), isTrue);
    expect(service.byId(reminder.id)!.dueDate, DateTime(2026, 12, 10));
    expect(service.overdueCount(DateTime(2026, 12, 8)), 0);

    expect(await service.toggleDone(reminder.id), isTrue);
    expect(service.pendingCount, 0);
    expect(service.completed, hasLength(1));

    final reloaded = ReminderService(
      LocalJsonStore(directory: directory),
      clock: () => clock,
    );
    await reloaded.load();
    expect(reloaded.completed, hasLength(1));
    expect(reloaded.completed.single.title, 'Позвонить в КСЗН');

    expect(await reloaded.clearCompleted(), isTrue);
    expect(reloaded.completed, isEmpty);
  });

  test('пользовательский набор сохраняется и сбрасывается', () async {
    final override = SeedOverrideStore(store);
    expect(await override.load(), isNull);

    await override.save({
      '_meta': {'version': '2.5'},
      'measures': <Object>[],
    }, savedAt: DateTime.utc(2026, 12, 7, 10));
    final stored = await override.load();
    expect(stored, isNotNull);
    expect(stored!.json['_meta'], isA<Map<String, dynamic>>());
    expect(stored.savedAt, DateTime.utc(2026, 12, 7, 10));

    await override.clear();
    expect(await override.load(), isNull);
  });

  test('импорт seed проверяет JSON и сохраняет набор', () async {
    final service = SeedImportService(SeedOverrideStore(store));

    final broken = await service.importFromText('{"measures": [}');
    expect(broken.success, isFalse);
    expect(broken.message, contains('JSON'));

    final invalid = await service.importFromText('{"measures": []}');
    expect(invalid.success, isFalse);
    expect(invalid.report?.hasErrors, isTrue);

    final json = await loadSeedJson();
    final imported = await service.importFromText(jsonEncode(json));
    expect(imported.success, isTrue, reason: imported.message);
    expect(imported.seed?.authorities, hasLength(5));

    final stored = await service.loadStoredSeed();
    expect(stored, isNotNull);
    expect(stored!.authorities, hasLength(5));
    expect(stored.measures, hasLength(11));

    expect(await service.reset(), isTrue);
    expect(await service.loadStoredSeed(), isNull);
  });
}

Measure _measure() {
  return Measure(
    code: 'test_measure',
    title: 'Тестовая мера',
    categoryCode: 'cat',
    territoryCode: '42-topki',
    level: TerritoryLevel.municipal,
    situations: const [],
    shortDescription: 'Кратко',
    fullDescription: 'Полно',
    whoIsEligible: 'Кому положено',
    applicationChannel: 'КСЗН',
    authority: 'КСЗН Топкинского муниципального округа',
    deadlineText: 'Бессрочно',
    processingText: '10 дней',
    legalBasis: 'Основание',
    incomeDependent: false,
    documents: const [],
    sources: const [],
    ruleGroups: const [],
    status: MeasureStatus.published,
    verifiedAt: null,
    verifiedBy: null,
    verificationStatus: VerificationStatus.verified,
    validFrom: null,
    validTo: null,
    manualCheckRequired: false,
    manualCheckNote: null,
    validityConfirmed: true,
    validityConfirmedAt: null,
    createdAt: DateTime.utc(2026, 12, 1),
    updatedAt: DateTime.utc(2026, 12, 1),
  );
}
