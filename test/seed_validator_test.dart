import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:socgid/data/seed_mapper.dart';
import 'package:socgid/data/seed_validator.dart';

import 'support/fixtures.dart';

void main() {
  group('SeedValidator', () {
    late Map<String, dynamic> seedJson;

    setUpAll(() async {
      seedJson = await loadSeedJson();
    });

    test('релизный seed не содержит ошибок', () {
      final report = SeedValidator.validate(
        seedJson,
        today: DateTime(2026, 12, 3),
      );

      expect(report.errors, isEmpty, reason: report.toText());
      expect(report.metaStatus, 'verified');
      expect(report.metaVersion, '2.5');
      expect(report.stats['territories'], 3);
      expect(report.stats['categories'], 7);
      expect(report.stats['situations'], 6);
      expect(report.stats['documents'], 30);
      expect(report.stats['measures'], 11);
      expect(report.stats['ruleGroups'], 11);
      expect(report.stats['rules'], 18);
      expect(report.stats['sources'], 11);
      expect(report.stats['training'] ?? 0, 0);
      expect(report.warnings, hasLength(1), reason: report.toText());
    });

    test('синтетический набор из 100 мер валиден', () async {
      final json = await loadSeed100Json();
      final report = SeedValidator.validate(json, today: DateTime(2026, 12, 2));

      expect(report.errors, isEmpty, reason: report.toText());
      expect(report.stats['measures'], 100);
      expect(report.stats['sources'], 100);
      expect(report.stats['training'], 100);

      final seed = SeedMapper.fromMap(json);
      expect(seed.measures, hasLength(100));
    });

    test('release-гейт блокирует draft_seed и training', () {
      final draft = jsonDecode(jsonEncode(seedJson)) as Map<String, dynamic>;
      draft['_meta']['status'] = 'draft_seed';
      for (final raw in draft['measures'] as List<dynamic>) {
        final measure = raw as Map<String, dynamic>;
        measure['verification_status'] = 'training';
        measure['verified_by'] = 'Учебный пример (не проверено)';
      }

      final report = SeedValidator.validate(
        draft,
        today: DateTime(2026, 12, 3),
        release: true,
      );

      expect(report.hasErrors, isTrue);
      expect(
        report.errors.any((error) => error.contains('release: _meta.status')),
        isTrue,
      );
      expect(
        report.errors.any((error) => error.contains('release: training')),
        isTrue,
      );
      expect(report.toText(), contains('RELEASE BLOCKED'));
    });

    test('release-гейт пропускает синтетический verified seed', () {
      final verified = jsonDecode(jsonEncode(seedJson)) as Map<String, dynamic>;
      verified['_meta']['status'] = 'verified';
      for (final raw in verified['measures'] as List<dynamic>) {
        final measure = raw as Map<String, dynamic>;
        measure['verification_status'] = 'verified';
        measure['verified_by'] = 'Тестовый проверяющий';
      }

      final report = SeedValidator.validate(
        verified,
        today: DateTime(2026, 12, 3),
        release: true,
      );

      expect(report.errors, isEmpty, reason: report.toText());
      expect(report.releaseMode, isTrue);
      expect(report.toText(), isNot(contains('RELEASE BLOCKED')));
    });

    test('опубликованная мера без правил и ручной проверки отклоняется', () {
      final broken = jsonDecode(jsonEncode(seedJson)) as Map<String, dynamic>;
      final first =
          (broken['measures'] as List<dynamic>).first as Map<String, dynamic>;
      first['rule_groups'] = <Object>[];
      first['manual_check_required'] = false;
      first['manual_check_note'] = null;

      final report = SeedValidator.validate(
        broken,
        today: DateTime(2026, 12, 3),
      );

      expect(report.hasErrors, isTrue);
      expect(
        report.errors.any((error) => error.contains('no rules')),
        isTrue,
        reason: report.toText(),
      );
    });

    test('seed проверяется без привязки к текущей дате запуска', () {
      final report = SeedValidator.validate(
        seedJson,
        today: DateTime(2027, 12, 2),
      );
      expect(report.errors, isEmpty, reason: report.toText());
    });
  });

  group('SeedMapper', () {
    test('материализует все сущности и связи seed', () async {
      final seed = await loadSeed();

      expect(seed.meta.version, '2.5');
      expect(seed.meta.isDraftSeed, isFalse);
      expect(seed.territories, hasLength(3));
      expect(seed.categories, hasLength(7));
      expect(seed.situations, hasLength(6));
      expect(seed.documents, hasLength(30));
      expect(seed.measures, hasLength(11));
      expect(seed.allSources, hasLength(11));

      final childBenefit = seed.measureByCode['child_benefit'];
      expect(childBenefit, isNotNull);
      expect(childBenefit!.situations, isNotEmpty);
      expect(childBenefit.documents, isNotEmpty);
      expect(childBenefit.sources, hasLength(1));
      expect(childBenefit.sources.single.isPrimary, isTrue);
      expect(childBenefit.ruleGroups, isNotEmpty);
      expect(childBenefit.isTraining, isFalse);
      expect(childBenefit.verificationStatus.code, 'verified');

      expect(seed.measureByCode['demo_expired'], isNull);
    });

    test('snake_case seed преобразуется в camelCase моделей', () {
      final seed = SeedMapper.fromMap({..._minimalSeed()});
      expect(seed.measures.single.categoryCode, 'cat');
      expect(seed.measures.single.territoryCode, '42-topki');
      expect(seed.measures.single.verificationStatus.code, 'training');
      expect(seed.measures.single.ruleGroups.single.operator.code, 'AND');
      expect(seed.measures.single.ruleGroups.single.rules.single.op.code, '>=');
    });

    test('некорректный корень отклоняется', () {
      expect(
        () => SeedMapper.fromJsonString(jsonEncode([])),
        throwsFormatException,
      );
    });
  });
}

Map<String, dynamic> _minimalSeed() {
  return {
    '_meta': {
      'version': '2.5',
      'created_at': '2026-11-01',
      'status': 'draft_seed',
      'warning': 'Учебный набор',
      'region': 'Кемеровская область — Кузбасс',
      'municipality': 'Топкинский округ',
      'authors': ['Тест'],
      'schema': 'socgid.seed/2.5',
      'verification_note': 'Проверка',
      'demo_note': '',
      'publication_rule': 'Правило',
      'updated_at': '2026-11-01T12:00:00Z',
      'rule_count': 1,
      'group_count': 1,
      'measure_count': 1,
      'source_count': 1,
      'contacts': {
        'name': 'КСЗН',
        'phone': 'уточняется',
        'address': 'уточняется',
        'mode': 'уточняется',
        'source_url': null,
        'accessed_at': null,
      },
    },
    'territories': [
      {'code': '42-topki', 'name': 'Топкинский округ', 'level': 'municipal'},
    ],
    'categories': [
      {
        'code': 'cat',
        'name': 'Категория',
        'description': 'Описание',
        'sort_order': 1,
      },
    ],
    'situations': [
      {
        'code': 'sit',
        'title': 'Ситуация',
        'description': 'Описание',
        'icon': 'family',
        'sort_order': 1,
      },
    ],
    'documents': [
      {'code': 'doc', 'name': 'Документ', 'description': 'Описание'},
    ],
    'measures': [
      {
        'code': 'measure',
        'title': 'Мера',
        'category': 'cat',
        'territory': '42-topki',
        'level': 'municipal',
        'situations': [
          {'code': 'sit', 'relevance_note': 'Подходит', 'sort_order': 1},
        ],
        'short_description': 'Кратко',
        'full_description': 'Полно',
        'who_is_eligible': 'Кому',
        'application_channel': 'КСЗН',
        'authority': 'КСЗН',
        'deadline_text': 'Не ограничен',
        'processing_text': '10 дней',
        'legal_basis': 'Основание',
        'income_dependent': false,
        'documents': [
          {
            'code': 'doc',
            'required': true,
            'copies': 1,
            'validity_text': 'действителен',
            'note': '',
            'sort_order': 1,
          },
        ],
        'sources': [
          {
            'code': 'source',
            'title': 'Источник',
            'url': 'https://example.org',
            'accessed_at': '2026-11-01',
            'is_primary': true,
            'note': '',
            'sort_order': 1,
          },
        ],
        'rule_groups': [
          {
            'code': 'rg',
            'operator': 'AND',
            'sort_order': 1,
            'rules': [
              {
                'field': 'children_count',
                'op': '>=',
                'value': 1,
                'description': 'Есть дети',
                'sort_order': 1,
                'group_code': 'rg',
              },
            ],
          },
        ],
        'status': 'published',
        'verified_at': '2026-11-01',
        'verified_by': 'Тест',
        'verification_status': 'training',
        'valid_from': null,
        'valid_to': null,
        'manual_check_required': false,
        'manual_check_note': null,
        'validity_confirmed': true,
        'validity_confirmed_at': '2026-11-01',
        'created_at': '2026-11-01T10:00:00Z',
        'updated_at': '2026-11-01T12:00:00Z',
      },
    ],
  };
}
