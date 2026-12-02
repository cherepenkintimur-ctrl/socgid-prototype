import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/session_context.dart';
import 'data/repositories/catalog_repository.dart';
import 'data/repositories/local_store.dart';
import 'data/seed_loader.dart';
import 'domain/checklist_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final seed = await const SeedLoader().loadValidated();
    final store = LocalStore();
    final checklist = ChecklistService(store);
    await checklist.load();
    final catalog = CatalogRepository(seed: seed, today: DateTime.now());
    final session = SessionContext(
      seed: seed,
      catalog: catalog,
      checklist: checklist,
    );
    runApp(SocGidApp(session: session, checklist: checklist));
  } catch (error, stackTrace) {
    runApp(StartupErrorApp(error: error, stackTrace: stackTrace));
  }
}
