import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:socgid/app/app.dart';
import 'package:socgid/app/session_context.dart';
import 'package:socgid/data/models/seed_data.dart';
import 'package:socgid/data/repositories/catalog_repository.dart';
import 'package:socgid/data/repositories/local_store.dart';
import 'package:socgid/domain/checklist_service.dart';
import 'package:socgid/widgets/situation_card.dart';

import 'support/fixtures.dart';

void main() {
  late SeedData seed;

  setUpAll(() async {
    seed = await loadSeed();
  });

  testWidgets('главная, ситуации и переход в ситуацию работают', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final directory = Directory.systemTemp.createTempSync('socgid_widget_');
    addTearDown(() {
      if (directory.existsSync()) {
        directory.deleteSync(recursive: true);
      }
    });

    final checklist = ChecklistService(LocalStore(directory: directory));
    // Файловые операции выполняются в реальном событийном цикле, иначе
    // FakeAsync внутри testWidgets не завершит Future.
    await tester.runAsync(checklist.load);
    final session = SessionContext(
      seed: seed,
      catalog: CatalogRepository(seed: seed, today: DateTime(2026, 12, 2)),
      checklist: checklist,
    );

    await tester.pumpWidget(
      SocGidApp(
        session: session,
        checklist: checklist,
        enableDeepLinks: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('С чего начать'), findsOneWidget);
    expect(find.text('Жизненные ситуации'), findsNothing);

    await tester.tap(find.text('Ситуации').last);
    await tester.pumpAndSettle();

    expect(find.text('Жизненные ситуации'), findsOneWidget);
    expect(find.byType(SituationCard), findsWidgets);

    await tester.tap(find.byType(SituationCard).first);
    await tester.pumpAndSettle();

    expect(find.text('Подобрать меры по этой ситуации'), findsOneWidget);
    expect(find.textContaining('связанн'), findsWidgets);
  });

  testWidgets('экран ошибки запуска показывает сообщение', (tester) async {
    await tester.pumpWidget(
      StartupErrorApp(error: StateError('seed broken')),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Не удалось запустить'), findsOneWidget);
    expect(find.textContaining('Переустановите APK'), findsOneWidget);
  });
}
