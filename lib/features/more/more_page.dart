import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../app/session_context.dart';
import '../../core/app_info.dart';
import '../../core/formatters.dart';
import '../../widgets/disclaimer_card.dart';
import '../../widgets/layout.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return PageScrollView(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.volunteer_activism_outlined,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(appTitle, style: theme.textTheme.titleLarge),
                      const SizedBox(height: 2),
                      Text(
                        appTagline,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const StatusBadge(label: 'Офлайн', icon: Icons.wifi_off),
              ],
            ),
          ),
        ),
        const Gap(16),
        const SectionHeader(title: 'Сервисы'),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.search),
                title: const Text('Поиск по мерам и документам'),
                subtitle: const Text('Локальный поиск, без сохранения запроса'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => AppNavigator.openSearch(context),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.support_agent),
                title: const Text('Контакты КСЗН'),
                subtitle: const Text('Телефон, адрес и режим работы'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => AppNavigator.openInfo(context, InfoSection.contacts),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.link),
                title: const Text('Источники сведений'),
                subtitle: const Text('Официальные ссылки и даты обращения'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => AppNavigator.openInfo(context, InfoSection.sources),
              ),
            ],
          ),
        ),
        const Gap(16),
        const SectionHeader(title: 'Приложение'),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('О проекте'),
                subtitle: const Text('Назначение, авторы и статус сведений'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => AppNavigator.openInfo(context, InfoSection.about),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: const Text('Конфиденциальность'),
                subtitle: const Text('Что хранится на устройстве'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => AppNavigator.openInfo(context, InfoSection.privacy),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.android),
                title: const Text('Установка APK'),
                subtitle: const Text('Android 7.0+, GitHub Releases'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => AppNavigator.openInfo(context, InfoSection.install),
              ),
            ],
          ),
        ),
        const Gap(16),
        const SectionHeader(title: 'Данные'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DataRow(
                  label: 'Версия приложения',
                  value: session.versionLabel,
                ),
                _DataRow(
                  label: 'Набор данных',
                  value: 'v${session.seed.meta.version} · '
                      '${session.seed.meta.isDraftSeed ? 'учебный' : 'проверенный'}',
                ),
                _DataRow(
                  label: 'Мер в наборе',
                  value: measuresCount(session.seed.measures.length),
                ),
                _DataRow(
                  label: 'Документов',
                  value: documentsCount(session.seed.documents.length),
                ),
                _DataRow(
                  label: 'Территория',
                  value: session.catalog.territoryPolicy.labelFor(
                    session.territoryCode,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  session.seed.meta.isDraftSeed
                      ? 'Учебный набор. Все меры помечены как учебный пример. '
                          'Не используйте как официальную консультацию.'
                      : 'Проверенный набор. Сведения прошли проверку.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: session.seed.meta.isDraftSeed
                        ? scheme.tertiary
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Gap(16),
        const DisclaimerCard(),
        const Gap(12),
        Center(
          child: Text(
            'СоцГид · учебный прототип · без регистрации и рекламы',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

class _DataRow extends StatelessWidget {
  const _DataRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
