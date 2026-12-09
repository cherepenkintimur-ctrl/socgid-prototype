import 'package:material_ui/material_ui.dart';

import '../data/models/measure.dart';
import '../data/models/situation.dart';
import '../domain/rules/selection_request.dart';
import '../features/applications/applications_page.dart';
import '../features/authorities/authorities_page.dart';
import '../features/checklist/checklist_page.dart';
import '../features/info/info_page.dart';
import '../features/measure/measure_page.dart';
import '../features/profile/profile_page.dart';
import '../features/reminders/reminders_page.dart';
import '../features/search/search_page.dart';
import '../features/seed_import/seed_import_page.dart';
import '../features/selection/selection_page.dart';
import '../features/situations/situation_page.dart';

export '../features/info/info_page.dart' show InfoSection;

/// Единая точка навигации по приложению.
class AppNavigator {
  const AppNavigator._();

  static Future<void> openSituation(
    BuildContext context,
    LifeSituation situation,
  ) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SituationPage(situation: situation),
      ),
    );
  }

  static Future<void> openMeasure(
    BuildContext context, {
    required String measureCode,
    String? fromSituationCode,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MeasurePage(
          measureCode: measureCode,
          fromSituationCode: fromSituationCode,
        ),
      ),
    );
  }

  static Future<void> openSelection(
    BuildContext context,
    SelectionRequest request,
  ) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SelectionPage(request: request)),
    );
  }

  static Future<void> openChecklist(BuildContext context, Measure measure) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ChecklistPage(measure: measure)),
    );
  }

  static Future<void> openSearch(BuildContext context) {
    return Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SearchPage()));
  }

  static Future<void> openInfo(BuildContext context, InfoSection section) {
    return Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => InfoPage(section: section)));
  }

  static Future<void> openProfile(BuildContext context) {
    return Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ProfilePage()));
  }

  static Future<void> openApplications(BuildContext context) {
    return Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ApplicationsPage()));
  }

  static Future<void> openReminders(BuildContext context) {
    return Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const RemindersPage()));
  }

  static Future<void> openAuthorities(
    BuildContext context, {
    String? initialCode,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AuthoritiesPage(initialCode: initialCode),
      ),
    );
  }

  static Future<void> openSeedImport(BuildContext context) {
    return Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SeedImportPage()));
  }
}
