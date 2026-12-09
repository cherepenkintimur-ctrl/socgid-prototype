import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/session_context.dart';
import 'data/repositories/catalog_repository.dart';
import 'data/repositories/local_json_store.dart';
import 'data/repositories/local_store.dart';
import 'data/repositories/seed_override_store.dart';
import 'data/seed_loader.dart';
import 'domain/application_tracker.dart';
import 'domain/checklist_service.dart';
import 'domain/profile_service.dart';
import 'domain/reminder_service.dart';
import 'domain/seed_import_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final jsonStore = LocalJsonStore();
    final profile = ProfileService(jsonStore);
    final tracker = ApplicationTracker(jsonStore);
    final reminders = ReminderService(jsonStore);
    final seedImport = SeedImportService(SeedOverrideStore(jsonStore));

    await Future.wait([profile.load(), tracker.load(), reminders.load()]);

    final importedSeed = await seedImport.loadStoredSeed();
    final seed = importedSeed ?? await const SeedLoader().loadValidated();
    final store = LocalStore();
    final checklist = ChecklistService(store);
    await checklist.load();
    final catalog = CatalogRepository(seed: seed, today: DateTime.now());
    final session = SessionContext(
      seed: seed,
      catalog: catalog,
      checklist: checklist,
      initialTerritoryCode:
          seed.territoryByCode.containsKey(profile.profile.territoryCode)
          ? profile.profile.territoryCode
          : null,
    );
    runApp(
      SocGidApp(
        session: session,
        checklist: checklist,
        profile: profile,
        tracker: tracker,
        reminders: reminders,
        seedImport: seedImport,
      ),
    );
  } catch (error, stackTrace) {
    runApp(StartupErrorApp(error: error, stackTrace: stackTrace));
  }
}
