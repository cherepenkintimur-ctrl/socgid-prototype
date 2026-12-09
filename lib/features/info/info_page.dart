import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/session_context.dart';
import '../../core/app_info.dart';
import '../../core/formatters.dart';
import '../../core/url_opener.dart';
import '../../data/models/measure.dart';
import '../../data/models/source.dart';
import '../../domain/checklist_service.dart';
import '../../widgets/contact_block.dart';
import '../../widgets/disclaimer_card.dart';
import '../../widgets/info_row.dart';
import '../../widgets/layout.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

/// Разделы справочной информации.
enum InfoSection {
  about('О проекте', Icons.info_outline),
  contacts('Контакты КСЗН', Icons.support_agent),
  sources('Источники', Icons.link),
  privacy('Конфиденциальность', Icons.lock_outline),
  install('Установка', Icons.android);

  const InfoSection(this.title, this.icon);

  final String title;
  final IconData icon;
}

class InfoPage extends StatelessWidget {
  const InfoPage({super.key, required this.section});

  final InfoSection section;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(section.title)),
      body: PageScrollView(
        children: [
          switch (section) {
            InfoSection.about => const _AboutContent(),
            InfoSection.contacts => const _ContactsContent(),
            InfoSection.sources => const _SourcesContent(),
            InfoSection.privacy => const _PrivacyContent(),
            InfoSection.install => const _InstallContent(),
          },
        ],
      ),
    );
  }
}

class _AboutContent extends StatelessWidget {
  const _AboutContent();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final meta = session.seed.meta;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.volunteer_activism_outlined,
                    size: 36,
                    color: scheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      appTitle,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                appTagline,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Учебный прототип для практики в КСЗН. '
                'Справочник мер поддержки и чек-лист документов для жителей '
                'Топкинского округа.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ],
          ),
        ),
        const Gap(16),
        const DisclaimerCard(),
        const Gap(16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('О приложении', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                InfoRow(
                  label: 'Версия',
                  value: '$appVersion ($appBuildNumber)',
                ),
                InfoRow(
                  label: 'Набор данных',
                  value:
                      'v${meta.version} · '
                      '${meta.isDraftSeed ? 'учебный набор' : 'проверенный набор'}',
                ),
                InfoRow(label: 'Регион', value: meta.region),
                InfoRow(label: 'Муниципалитет', value: meta.municipality),
                InfoRow(label: 'Авторы', value: meta.authors.join(', ')),
                InfoRow(label: 'Схема данных', value: meta.schema),
              ],
            ),
          ),
        ),
        const Gap(12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Статус сведений', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(meta.verificationNote, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 8),
                Text(
                  meta.publicationRule,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Gap(12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Важно', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  'Приложение не является официальной консультацией и не '
                  'представляет КСЗН в интернете. Решение о назначении меры '
                  'принимает уполномоченный орган после проверки документов. '
                  'Сведения о мерах могут меняться.',
                  style: theme.textTheme.bodyLarge,
                ),
                if (meta.demoNote.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    meta.demoNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ContactsContent extends StatelessWidget {
  const _ContactsContent();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final contacts = session.seed.meta.contacts;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
          title: 'Куда обратиться',
          subtitle: 'Контакты комплексного центра социального обслуживания населения.',
        ),
        ContactBlock(contacts: contacts),
        const Gap(12),
        if (contacts.hasUnconfirmedValues)
          Card(
            color: theme.colorScheme.errorContainer.withValues(alpha: 0.45),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_outlined,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Часть контактов в учебном наборе ещё уточняется. '
                      'Перед обращением проверьте телефон, адрес и режим работы '
                      'на официальном сайте или по номеру, указанному в '
                      'официальных источниках.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const Gap(12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Официальный источник',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (contacts.sourceUrl == null ||
                    contacts.sourceUrl!.trim().isEmpty)
                  Text(
                    'Ссылка на официальный источник контактов уточняется.',
                    style: theme.textTheme.bodyLarge,
                  )
                else ...[
                  SelectableText(
                    contacts.sourceUrl!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () =>
                        openExternalUrl(context, contacts.sourceUrl!),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Открыть официальный сайт'),
                  ),
                ],
                if (contacts.accessedAt != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Дата обращения к источнику: ${formatDate(contacts.accessedAt)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const Gap(12),
        const DisclaimerCard(compact: true),
      ],
    );
  }
}

class _SourcesContent extends StatelessWidget {
  const _SourcesContent();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final sources = session.seed.allSources;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
          title: 'Источники сведений',
          subtitle:
              'Ссылки, по которым проверялись меры. Доступны для копирования.',
        ),
        if (sources.isEmpty)
          const Text('Источники в наборе не указаны.')
        else
          for (final source in sources) ...[
            _SourceCard(source: source),
            const Gap(10),
          ],
        const Gap(8),
        const DisclaimerCard(compact: true),
      ],
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({required this.source});

  final Source source;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final theme = Theme.of(context);
    final measures = session.seed.measures
        .where(
          (measure) => measure.sources.any((item) => item.code == source.code),
        )
        .toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(source.title, style: theme.textTheme.titleMedium),
                ),
                if (source.isPrimary)
                  const StatusBadge(
                    label: 'Основной',
                    icon: Icons.star_outline,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            SelectableText(
              source.url,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Дата обращения: ${formatDate(source.accessedAt)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (source.note.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(source.note, style: theme.textTheme.bodyMedium),
            ],
            if (measures.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Используется в мерах: ${_measureTitles(measures)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => openExternalUrl(context, source.url),
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('Открыть источник'),
            ),
          ],
        ),
      ),
    );
  }

  String _measureTitles(List<Measure> measures) {
    final titles = measures.map((measure) => measure.title).toList();
    if (titles.length <= 3) {
      return titles.join('; ');
    }
    return '${titles.take(3).join('; ')} и ещё ${titles.length - 3}';
  }
}

class _PrivacyContent extends StatelessWidget {
  const _PrivacyContent();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
          title: 'Конфиденциальность',
          subtitle: 'Приложение работает без регистрации и не собирает персональные данные.',
        ),
        const _PrivacyBlock(
          icon: Icons.phone_android_outlined,
          title: 'Что хранится на устройстве',
          text:
              'Отметки чек-листа, необязательный локальный профиль '
              '(обращение и ответы для подбора), записи о заявлениях, '
              'напоминания и импортированный JSON-набор. Всё лежит в служебной '
              'папке приложения и не покидает устройство.',
        ),
        const Gap(10),
        const _PrivacyBlock(
          icon: Icons.block_outlined,
          title: 'Что не запрашивается',
          text:
              'ФИО, СНИЛС, адрес, телефон, сведения о доходах и документы. '
              'Не вводите их в заметки к заявлениям и напоминаниям. '
              'Поисковые запросы не сохраняются.',
        ),
        const Gap(10),
        const _PrivacyBlock(
          icon: Icons.cloud_off_outlined,
          title: 'Передача данных',
          text:
              'Приложение не отправляет данные в КСЗН и не использует '
              'аналитику, рекламу или внешние профили. Интернет нужен только '
              'для открытия официального источника или карты по кнопке.',
        ),
        const Gap(10),
        const _PrivacyBlock(
          icon: Icons.backup_outlined,
          title: 'Резервное копирование',
          text:
              'Android Auto Backup отключён в сборке. Локальные файлы '
              'не попадают в облачную резервную копию. При удалении приложения '
              'они удаляются.',
        ),
        const Gap(10),
        const _PrivacyBlock(
          icon: Icons.delete_outline,
          title: 'Как удалить данные',
          text:
              'Профиль, заявления и напоминания удаляются в своих разделах. '
              'Пользовательский набор данных сбрасывается в «Обновлении данных». '
              'Кнопка ниже удаляет все отметки чек-листа.',
        ),
        const Gap(16),
        const _ClearAllButton(),
        const Gap(16),
        const DisclaimerCard(compact: true),
        const Gap(8),
        Text(
          localDataWarning,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _PrivacyBlock extends StatelessWidget {
  const _PrivacyBlock({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(text, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClearAllButton extends StatelessWidget {
  const _ClearAllButton();

  @override
  Widget build(BuildContext context) {
    final checklist = context.watch<ChecklistService>();
    return OutlinedButton.icon(
      onPressed: checklist.loading
          ? null
          : () => _confirmClear(context, checklist),
      icon: const Icon(Icons.delete_sweep_outlined),
      label: const Text('Удалить все отметки'),
    );
  }

  Future<void> _confirmClear(
    BuildContext context,
    ChecklistService checklist,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Удалить все отметки?'),
          content: const Text(
            'Отметки чек-листа будут удалены с этого устройства. '
            'Действие нельзя отменить.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Удалить'),
            ),
          ],
        );
      },
    );
    if (confirmed != true) {
      return;
    }
    final success = await checklist.clearAll();
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Все отметки удалены с этого устройства.'
              : checklist.error ?? 'Не удалось удалить отметки.',
        ),
      ),
    );
  }
}

class _InstallContent extends StatelessWidget {
  const _InstallContent();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(
          title: 'Установка APK',
          subtitle: 'Android 7.0 и новее. Google Play не используется.',
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Как установить', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                const _NumberedStep(
                  number: 1,
                  text:
                      'Скачайте файл SocGid-$appVersion-android.apk '
                      'из GitHub Releases.',
                ),
                const _NumberedStep(
                  number: 2,
                  text:
                      'При необходимости разрешите установку из этого '
                      'источника в настройках Android.',
                ),
                const _NumberedStep(
                  number: 3,
                  text: 'Откройте APK и подтвердите установку.',
                ),
                const _NumberedStep(
                  number: 4,
                  text: 'Запустите «СоцГид». Интернет для работы не нужен.',
                ),
                const SizedBox(height: 8),
                Text(
                  'Проверить файл можно по SHA256SUMS.txt из того же релиза. '
                  'Приложение не обновляется автоматически: новую версию нужно '
                  'скачать и установить вручную.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Gap(12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Требования', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                const InfoRow(
                  label: 'Платформа',
                  value: 'Android 7.0+ (API 24+)',
                ),
                const InfoRow(
                  label: 'Экран',
                  value: 'Телефон, книжная ориентация',
                ),
                const InfoRow(
                  label: 'Интернет',
                  value: 'Не требуется для основных функций',
                ),
                InfoRow(
                  label: 'Версия приложения',
                  value: '$appVersion ($appBuildNumber)',
                ),
                InfoRow(
                  label: 'Размер данных',
                  value:
                      '${measuresCount(context.watch<SessionContext>().seed.measures.length)}, '
                      '${documentsCount(context.watch<SessionContext>().seed.documents.length)}',
                ),
              ],
            ),
          ),
        ),
        const Gap(12),
        const DisclaimerCard(compact: true),
        const Gap(8),
        Text(
          'Приложение не публикуется в Google Play и не содержит платной '
          'подписки или рекламы.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _NumberedStep extends StatelessWidget {
  const _NumberedStep({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                '$number',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
