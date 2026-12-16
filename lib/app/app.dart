import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/app_info.dart';
import '../domain/application_tracker.dart';
import '../domain/checklist_service.dart';
import '../domain/profile_service.dart';
import '../domain/reminder_service.dart';
import '../domain/seed_import_service.dart';
import '../features/catalog/catalog_page.dart';
import '../features/home/home_page.dart';
import '../features/more/more_page.dart';
import '../features/situations/situations_page.dart';
import 'router.dart';
import 'session_context.dart';
import 'theme.dart';

class SocGidApp extends StatelessWidget {
  const SocGidApp({
    super.key,
    required this.session,
    required this.checklist,
    required this.profile,
    required this.tracker,
    required this.reminders,
    required this.seedImport,
    this.enableDeepLinks = true,
  });

  final SessionContext session;
  final ChecklistService checklist;
  final ProfileService profile;
  final ApplicationTracker tracker;
  final ReminderService reminders;
  final SeedImportService seedImport;
  final bool enableDeepLinks;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SessionContext>.value(value: session),
        ChangeNotifierProvider<ChecklistService>.value(value: checklist),
        ChangeNotifierProvider<ProfileService>.value(value: profile),
        ChangeNotifierProvider<ApplicationTracker>.value(value: tracker),
        ChangeNotifierProvider<ReminderService>.value(value: reminders),
        Provider<SeedImportService>.value(value: seedImport),
      ],
      child: MaterialApp(
        title: appTitle,
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        themeMode: ThemeMode.system,
        locale: const Locale('ru'),
        supportedLocales: const [Locale('ru')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: AppShell(enableDeepLinks: enableDeepLinks),
      ),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.enableDeepLinks = true});

  final bool enableDeepLinks;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const List<String> _titles = ['СоцГид', 'Ситуации', 'Каталог', 'Ещё'];

  int _tabIndex = 0;
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    if (widget.enableDeepLinks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _initDeepLinks());
    }
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initDeepLinks() async {
    if (!mounted) {
      return;
    }
    try {
      final appLinks = AppLinks();
      final initial = await appLinks.getInitialLink();
      if (initial != null && mounted) {
        _openDeepLink(initial);
      }
      _linkSubscription = appLinks.uriLinkStream.listen(
        (uri) {
          if (mounted) {
            _openDeepLink(uri);
          }
        },
        onError: (_) {
          // Некорректная ссылка не должна ломать приложение.
        },
      );
    } catch (_) {
      // На платформах без app_links приложение продолжает работать без ссылок.
    }
  }

  void _openDeepLink(Uri uri) {
    final measureCode = _measureCodeFrom(uri);
    if (measureCode == null) {
      return;
    }
    AppNavigator.openMeasure(context, measureCode: measureCode);
  }

  String? _measureCodeFrom(Uri uri) {
    if (uri.scheme != 'socgid' || uri.host != 'measure') {
      return null;
    }
    final segments = uri.pathSegments.where((segment) => segment.isNotEmpty);
    if (segments.length != 1) {
      return null;
    }
    final code = segments.first;
    if (code.length > 80 || !RegExp(r'^[a-z0-9_]+$').hasMatch(code)) {
      return null;
    }
    return code;
  }

  void _selectTab(int index) {
    if (index == _tabIndex) {
      return;
    }
    setState(() => _tabIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _tabIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _tabIndex != 0) {
          setState(() => _tabIndex = 0);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_titles[_tabIndex]),
          actions: [
            IconButton(
              onPressed: () => AppNavigator.openSearch(context),
              icon: const Icon(Icons.search),
              tooltip: 'Поиск',
            ),
            IconButton(
              onPressed: () =>
                  AppNavigator.openInfo(context, InfoSection.about),
              icon: const Icon(Icons.info_outline),
              tooltip: 'О проекте',
            ),
          ],
        ),
        body: IndexedStack(
          index: _tabIndex,
          children: [
            HomePage(onOpenTab: _selectTab),
            const SituationsPage(),
            const CatalogPage(),
            const MorePage(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: _selectTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Главная',
            ),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: 'Ситуации',
            ),
            NavigationDestination(
              icon: Icon(Icons.list_alt_outlined),
              selectedIcon: Icon(Icons.list_alt),
              label: 'Каталог',
            ),
            NavigationDestination(
              icon: Icon(Icons.more_horiz_outlined),
              selectedIcon: Icon(Icons.more_horiz),
              label: 'Ещё',
            ),
          ],
        ),
      ),
    );
  }
}

/// Экран аварийной остановки, если встроенный seed не прошёл проверку.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key, required this.error, this.stackTrace});

  final Object error;
  final StackTrace? stackTrace;

  @override
  Widget build(BuildContext context) {
    final details = error.toString();
    return MaterialApp(
      title: appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.error_outline, size: 56),
                    const SizedBox(height: 16),
                    Text(
                      'Не удалось запустить «$appTitle»',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Встроенный набор данных не прошёл проверку. '
                      'Переустановите APK из GitHub Releases. '
                      'Если ошибка повторяется, сообщите код ошибки разработчику.',
                      style: Theme.of(context).textTheme.bodyLarge,
                      textAlign: TextAlign.center,
                    ),
                    if (kDebugMode) ...[
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: SelectableText(
                          details,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
