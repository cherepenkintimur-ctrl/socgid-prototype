import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:socgid/data/repositories/local_store.dart';
import 'package:socgid/domain/checklist_service.dart';

void main() {
  late Directory directory;
  late LocalStore store;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('socgid_checklist_');
    store = LocalStore(directory: directory);
  });

  tearDown(() async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });

  test('сохраняет и читает отметки в атомарном JSON', () async {
    final state = ChecklistState({
      'passport': ChecklistMark.have,
      'income': ChecklistMark.unsure,
    })..setTotal(2);
    await store.saveChecklist({'measure': state});

    final loaded = await store.loadChecklist();
    expect(loaded.keys, ['measure']);
    expect(loaded['measure']!.markFor('passport'), ChecklistMark.have);
    expect(loaded['measure']!.markFor('income'), ChecklistMark.unsure);
    expect(loaded['measure']!.total, 2);
    expect(loaded['measure']!.haveCount, 1);
    expect(loaded['measure']!.progress, 0.5);

    final files = directory.listSync().map((entity) => entity.path).toList();
    expect(files.any((path) => path.endsWith('.tmp')), isFalse);
    expect(files.any((path) => path.endsWith('.bak')), isFalse);
  });

  test('пустой файл отсутствует до первой записи', () async {
    expect(await store.loadChecklist(), isEmpty);
  });

  test('повреждённый JSON даёт понятную ошибку', () async {
    final file = File('${directory.path}/${LocalStore.checklistFileName}');
    await file.writeAsString('{broken');

    expect(() => store.loadChecklist(), throwsA(isA<LocalStoreException>()));
  });

  test('неизвестные значения отметок пропускаются без падения', () async {
    final file = File('${directory.path}/${LocalStore.checklistFileName}');
    await file.writeAsString(
      '{"version":1,"measures":{"measure":{"passport":42,"income":"unsure"}}}',
    );

    final loaded = await store.loadChecklist();
    expect(loaded['measure']!.markFor('passport'), isNull);
    expect(loaded['measure']!.markFor('income'), ChecklistMark.unsure);
  });

  test('clearAll удаляет файл и служебные копии', () async {
    final state = ChecklistState({'passport': ChecklistMark.have})..setTotal(1);
    await store.saveChecklist({'measure': state});
    await store.clearAll();

    expect(await store.loadChecklist(), isEmpty);
    final files = directory.listSync().map((entity) => entity.path).toList();
    expect(files, isEmpty);
  });

  test('ChecklistService сохраняет, сбрасывает и очищает отметки', () async {
    final service = ChecklistService(store);
    await service.load();
    expect(service.loaded, isTrue);
    expect(service.error, isNull);

    final state = service.stateFor('measure', const ['passport', 'income']);
    expect(state.total, 2);

    final saved = await service.setMark(
      'measure',
      const ['passport', 'income'],
      'passport',
      ChecklistMark.have,
    );
    expect(saved, isTrue);
    expect(
      service.stateFor('measure', const ['passport', 'income']).haveCount,
      1,
    );

    final reloaded = ChecklistService(store);
    await reloaded.load();
    expect(
      reloaded
          .stateFor('measure', const ['passport', 'income'])
          .markFor('passport'),
      ChecklistMark.have,
    );

    final reset = await service.resetMeasure('measure');
    expect(reset, isTrue);
    expect(await store.loadChecklist(), isEmpty);

    await service.setMark(
      'measure',
      const ['passport'],
      'passport',
      ChecklistMark.have,
    );
    final cleared = await service.clearAll();
    expect(cleared, isTrue);
    expect(await store.loadChecklist(), isEmpty);
  });
}
