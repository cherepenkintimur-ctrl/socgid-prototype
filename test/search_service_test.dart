import 'package:flutter_test/flutter_test.dart';
import 'package:socgid/data/models/seed_data.dart';
import 'package:socgid/data/repositories/catalog_repository.dart';
import 'package:socgid/domain/search_service.dart';

import 'support/fixtures.dart';

void main() {
  late SeedData seed;
  late SearchService service;

  setUpAll(() async {
    seed = await loadSeed();
    final catalog = CatalogRepository(
      seed: seed,
      today: DateTime(2026, 12, 2),
    );
    service = SearchService(seed: seed, catalog: catalog);
  });

  test('пустой запрос не возвращает результатов', () {
    expect(service.search('', '42-topki'), isEmpty);
    expect(service.search('   ', '42-topki'), isEmpty);
  });

  test('находит меру по названию', () {
    final results = service.search('пособие', '42-topki');
    expect(results, isNotEmpty);
    expect(
      results.any((result) => result.measure.code == 'child_benefit'),
      isTrue,
    );
    expect(results.first.matchedIn, isNotEmpty);
  });

  test('понимает синоним «детские»', () {
    final results = service.search('детские', '42-topki');
    expect(
      results.any((result) => result.measure.code == 'child_benefit'),
      isTrue,
    );
  });

  test('понимает синоним «коммуналка»', () {
    final results = service.search('коммуналка', '42-topki');
    expect(
      results.any(
        (result) =>
            result.measure.code == 'housing_subsidy' ||
            result.measure.code == 'housing_compensation',
      ),
      isTrue,
    );
  });

  test('находит меру по документу', () {
    final results = service.search('паспорт', '42-topki');
    expect(results, isNotEmpty);
  });

  test('не находит архивные и просроченные меры', () {
    final results = service.search('демонстрационная', '42-topki');
    expect(
      results.any((result) => result.measure.code.startsWith('demo_')),
      isFalse,
    );
  });

  test('неизвестный запрос даёт пустой результат', () {
    expect(
      service.search('несуществующийзапрос', '42-topki'),
      isEmpty,
    );
  });

  test('поиск ограничен выбранной территорией', () {
    final title = seed.measureByCode['targeted_family_help']!.title;
    final municipal = service.search(title, '42-topki');
    final other = service.search(title, '42-other');
    expect(
      municipal.any((result) => result.measure.code == 'targeted_family_help'),
      isTrue,
    );
    expect(
      other.any((result) => result.measure.code == 'targeted_family_help'),
      isFalse,
    );
  });
}
