import 'dart:convert';
import 'dart:io';

import 'package:socgid/data/models/category.dart';
import 'package:socgid/data/models/enums.dart';
import 'package:socgid/data/models/measure.dart';
import 'package:socgid/data/models/rule.dart';
import 'package:socgid/data/models/seed_data.dart';
import 'package:socgid/data/models/seed_meta.dart';
import 'package:socgid/data/models/source.dart';
import 'package:socgid/data/models/territory.dart';
import 'package:socgid/data/seed_mapper.dart';

Future<Map<String, dynamic>> loadSeedJson() async {
  final file = File('assets/seed/seed_socgid.json');
  final decoded = jsonDecode(await file.readAsString());
  return decoded as Map<String, dynamic>;
}

Future<SeedData> loadSeed() async {
  final json = await loadSeedJson();
  return SeedMapper.fromMap(json);
}

Future<Map<String, dynamic>> loadSeed100Json() async {
  final file = File('test/fixtures/seed_100.json');
  final decoded = jsonDecode(await file.readAsString());
  return decoded as Map<String, dynamic>;
}

Future<SeedData> loadSeed100() async {
  return SeedMapper.fromMap(await loadSeed100Json());
}

Measure buildMeasure({
  String code = 'test_measure',
  String title = 'Тестовая мера',
  String categoryCode = 'cat',
  String territoryCode = '42-topki',
  TerritoryLevel level = TerritoryLevel.municipal,
  List<SituationLink> situations = const [],
  List<MeasureDocument> documents = const [],
  List<Source> sources = const [],
  List<RuleGroup> ruleGroups = const [],
  MeasureStatus status = MeasureStatus.published,
  DateTime? verifiedAt,
  String? verifiedBy = 'Тестовый проверяющий',
  VerificationStatus verificationStatus = VerificationStatus.training,
  DateTime? validFrom,
  DateTime? validTo,
  bool manualCheckRequired = false,
  String? manualCheckNote,
  bool validityConfirmed = true,
  DateTime? validityConfirmedAt,
  bool incomeDependent = false,
}) {
  final verified = verifiedAt ?? DateTime(2026, 11, 1);
  final confirmed = validityConfirmed
      ? (validityConfirmedAt ?? DateTime(2026, 11, 1))
      : validityConfirmedAt;
  return Measure(
    code: code,
    title: title,
    categoryCode: categoryCode,
    territoryCode: territoryCode,
    level: level,
    situations: situations,
    shortDescription: 'Краткое описание тестовой меры.',
    fullDescription: 'Полное описание тестовой меры.',
    whoIsEligible: 'Кому положена тестовая мера.',
    applicationChannel: 'В КСЗН',
    authority: 'КСЗН',
    deadlineText: 'Не ограничен',
    processingText: '10 рабочих дней',
    legalBasis: 'Тестовое основание',
    incomeDependent: incomeDependent,
    documents: documents,
    sources: sources,
    ruleGroups: ruleGroups,
    status: status,
    verifiedAt: verifiedAt == null && verificationStatus == VerificationStatus.unverified
        ? null
        : verified,
    verifiedBy: verifiedBy,
    verificationStatus: verificationStatus,
    validFrom: validFrom,
    validTo: validTo,
    manualCheckRequired: manualCheckRequired,
    manualCheckNote: manualCheckNote,
    validityConfirmed: validityConfirmed,
    validityConfirmedAt: confirmed,
    createdAt: DateTime.utc(2026, 1, 1),
    updatedAt: DateTime.utc(2026, 1, 1),
  );
}

Rule buildRule({
  RuleField field = RuleField.childrenCount,
  RuleOp op = RuleOp.gte,
  Object value = 3,
  String description = 'Тестовое условие',
  String groupCode = 'rg_test',
  int sortOrder = 1,
}) {
  return Rule(
    field: field,
    op: op,
    value: value,
    description: description,
    sortOrder: sortOrder,
    groupCode: groupCode,
  );
}

RuleGroup buildGroup({
  String code = 'rg_test',
  RuleOperator operator = RuleOperator.and,
  List<Rule> rules = const [],
}) {
  return RuleGroup(
    code: code,
    operator: operator,
    sortOrder: 1,
    rules: rules,
  );
}

SeedMeta buildMeta({SeedStatus status = SeedStatus.draftSeed}) {
  return SeedMeta(
    version: '2.5',
    createdAt: DateTime(2026, 11, 1),
    status: status,
    warning: 'Учебный набор',
    region: 'Кемеровская область — Кузбасс',
    municipality: 'Топкинский округ',
    authors: const ['Тест'],
    schema: 'socgid.seed/2.5',
    verificationNote: 'Тестовая проверка',
    demoNote: '',
    publicationRule: 'Правило публикации',
    updatedAt: DateTime.utc(2026, 11, 1, 12),
    ruleCount: 0,
    groupCount: 0,
    measureCount: 0,
    sourceCount: 0,
    contacts: SeedContacts(
      name: 'КСЗН',
      phone: 'уточняется',
      address: 'уточняется',
      mode: 'уточняется',
      sourceUrl: null,
      accessedAt: null,
    ),
  );
}

SeedData buildTerritorySeed() {
  return SeedData(
    meta: buildMeta(),
    territories: const [
      Territory(
        code: 'RF',
        name: 'Российская Федерация',
        level: TerritoryLevel.federal,
      ),
      Territory(
        code: '42',
        name: 'Кемеровская область — Кузбасс',
        level: TerritoryLevel.regional,
        parentCode: 'RF',
      ),
      Territory(
        code: '42-topki',
        name: 'Топкинский округ',
        level: TerritoryLevel.municipal,
        parentCode: '42',
      ),
      Territory(
        code: '42-other',
        name: 'Другой округ',
        level: TerritoryLevel.municipal,
        parentCode: '42',
      ),
    ],
    categories: const [
      Category(
        code: 'cat',
        name: 'Категория',
        description: 'Описание',
        sortOrder: 1,
      ),
    ],
    situations: const [],
    documents: const [],
    measures: const [],
  );
}
