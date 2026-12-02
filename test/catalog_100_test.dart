import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:socgid/app/session_context.dart';
import 'package:socgid/app/theme.dart';
import 'package:socgid/data/models/seed_data.dart';
import 'package:socgid/data/repositories/catalog_repository.dart';
import 'package:socgid/data/repositories/local_store.dart';
import 'package:socgid/domain/checklist_service.dart';
import 'package:socgid/features/catalog/catalog_page.dart';

import 'support/fixtures.dart';

void main() {
  late SeedData seed;

  setUpAll(() async {
    seed = await loadSeed100();
  });

  testWidgets('каталог из 100 мер прокручивается без ошибок', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final directory = Directory.systemTemp.createTempSync('socgid_seed100_');
    addTearDown(() {
      if (directory.existsSync()) {
        directory.deleteSync(recursive: true);
      }
    });

    final checklist = ChecklistService(LocalStore(directory: directory));
    final session = SessionContext(
      seed: seed,
      catalog: CatalogRepository(seed: seed, today: DateTime(2026, 12, 2)),
      checklist: checklist,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<SessionContext>.value(
        value: session,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: const Scaffold(
            body: SafeArea(child: CatalogPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Найдено: 100'), findsOneWidget);

    final scrollable = find.byType(Scrollable).first;
    final position = tester.state<ScrollableState>(scrollable).position;
    expect(position.pixels, 0);

    await tester.scrollUntilVisible(
      find.textContaining('Учебная мера 100'),
      600,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();

    expect(position.pixels, greaterThan(0));
    expect(find.textContaining('Учебная мера 100'), findsOneWidget);
  });
}
