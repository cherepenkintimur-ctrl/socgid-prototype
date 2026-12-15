import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/router.dart';
import '../../app/session_context.dart';
import '../../core/dates.dart';
import '../../core/formatters.dart';
import '../../data/models/authority.dart';
import '../../data/models/enums.dart';
import '../../data/models/measure.dart';
import '../../data/models/reminder.dart';
import '../../data/models/rule.dart';
import '../../data/models/situation.dart';
import '../../data/models/source.dart';
import '../../domain/application_tracker.dart';
import '../../domain/profile_service.dart';
import '../../domain/reminder_service.dart';
import '../../domain/rules/selection_request.dart';
import '../../widgets/contact_block.dart';
import '../../widgets/disclaimer_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/info_row.dart';
import '../../widgets/layout.dart';
import '../../widgets/status_badge.dart';
import '../print/print_service.dart';

class MeasurePage extends StatelessWidget {
  const MeasurePage({
    super.key,
    required this.measureCode,
    this.fromSituationCode,
  });

  final String measureCode;
  final String? fromSituationCode;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final access = session.catalog.accessByCode(
      measureCode,
      session.territoryCode,
    );
    final measure = access.measure;
    if (measure == null || access.isNotFound) {
      return _BlockedMeasurePage(
        title: 'Мера не найдена',
        message: 'Проверьте код меры или вернитесь в каталог.',
      );
    }
    if (!access.canUseActions) {
      return _BlockedMeasurePage(
        title: access.message ?? 'Мера недоступна',
        message: _blockedDetails(access.state),
        measure: measure,
      );
    }
    return _MeasureContent(
      measure: measure,
      fromSituationCode: fromSituationCode,
    );
  }

  String _blockedDetails(MeasureAccessState state) {
    return switch (state) {
      MeasureAccessState.archived =>
        'Мера снята с публикации. Актуальные меры можно найти в каталоге.',
      MeasureAccessState.expired =>
        'Срок действия меры закончился. В каталоге есть действующие меры.',
      MeasureAccessState.future =>
        'Мера ещё не вступила в силу. Вернитесь позже или посмотрите каталог.',
      MeasureAccessState.unverified =>
        'Сведения о мере не проверены и не публикуются для гостя.',
      MeasureAccessState.validityUnknown =>
        'Не подтверждён срок действия. Уточните информацию в КСЗН.',
      MeasureAccessState.wrongTerritory =>
        'Мера относится к другой территории. Смените территорию в каталоге.',
      _ => 'Информация временно недоступна.',
    };
  }
}

class _BlockedMeasurePage extends StatelessWidget {
  const _BlockedMeasurePage({
    required this.title,
    required this.message,
    this.measure,
  });

  final String title;
  final String message;
  final Measure? measure;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Мера')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 56,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (measure != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    measure!.title,
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  icon: const Icon(Icons.list_alt),
                  label: const Text('В каталог'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MeasureContent extends StatelessWidget {
  const _MeasureContent({required this.measure, this.fromSituationCode});

  final Measure measure;
  final String? fromSituationCode;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final profileService = context.watch<ProfileService>();
    final isFavorite = profileService.profile.isFavorite(measure.code);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final publication = session.catalog.publicationFilter.check(measure);
    final category = session.seed.categoryByCode[measure.categoryCode];
    final territory = session.seed.territoryByCode[measure.territoryCode];
    final relatedSituations = measure.sortedSituationLinks
        .map((link) => session.seed.situationByCode[link.situationCode])
        .whereType<LifeSituation>()
        .toList();
    final contextSituation = fromSituationCode == null
        ? null
        : session.seed.situationByCode[fromSituationCode!];
    final contextMismatch =
        contextSituation != null &&
        !measure.situations.any(
          (link) => link.situationCode == contextSituation.code,
        );
    final authority = session.seed.authorityForMeasure(measure);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Мера'),
        actions: [
          IconButton(
            tooltip: isFavorite
                ? 'Убрать из избранного'
                : 'Добавить в избранное',
            onPressed: () => _toggleFavorite(context, isFavorite),
            icon: Icon(isFavorite ? Icons.star : Icons.star_border),
          ),
        ],
      ),
      body: PageScrollView(
        children: [
          if (publication.state == MeasureAccessState.training)
            _NoticeBanner(
              icon: Icons.school_outlined,
              color: scheme.tertiary,
              text:
                  'Учебный пример, не проверено. '
                  'Не является официальной консультацией.',
            ),
          if (publication.hasStaleWarning) ...[
            const Gap(8),
            _NoticeBanner(
              icon: Icons.schedule_outlined,
              color: scheme.error,
              text: publication.verificationStale
                  ? 'Сведения требуют повторной проверки: проверка старше 12 месяцев.'
                  : 'Требуется подтверждение срока действия: подтверждение старше 12 месяцев.',
            ),
          ],
          if (contextMismatch) ...[
            const Gap(8),
            _NoticeBanner(
              icon: Icons.warning_amber_outlined,
              color: scheme.error,
              text:
                  'Мера не относится к выбранной ситуации. '
                  'Подбор по ней не будет запущен из этого контекста.',
            ),
          ],
          const Gap(12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (category != null)
                        StatusBadge(
                          label: category.name,
                          icon: Icons.folder_outlined,
                        ),
                      StatusBadge(
                        label: session.catalog.levelLabel(measure.level),
                        icon: Icons.account_balance_outlined,
                        color: scheme.secondary,
                      ),
                      if (measure.isTraining)
                        StatusBadge(
                          label: 'Учебный пример',
                          icon: Icons.school_outlined,
                          color: scheme.tertiary,
                        ),
                      if (publication.badge != null && !measure.isTraining)
                        StatusBadge(
                          label: publication.badge!,
                          icon: Icons.verified_outlined,
                          color: scheme.primary,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(measure.title, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text(
                    measure.shortDescription,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Gap(16),
          _Section(
            title: 'Полное описание',
            child: Text(
              measure.fullDescription,
              style: theme.textTheme.bodyLarge,
            ),
          ),
          const Gap(12),
          _Section(
            title: 'Кому положено',
            child: Text(
              measure.whoIsEligible,
              style: theme.textTheme.bodyLarge,
            ),
          ),
          const Gap(12),
          _Section(
            title: 'Куда обращаться',
            child: Column(
              children: [
                InfoRow(
                  label: 'Орган',
                  value: measure.authority,
                  icon: Icons.account_balance_outlined,
                ),
                InfoRow(
                  label: 'Способ обращения',
                  value: measure.applicationChannel,
                  icon: Icons.send_outlined,
                ),
                InfoRow(
                  label: 'Срок обращения',
                  value: measure.deadlineText,
                  icon: Icons.event_outlined,
                ),
                InfoRow(
                  label: 'Срок рассмотрения',
                  value: measure.processingText,
                  icon: Icons.hourglass_empty,
                ),
                InfoRow(
                  label: 'Правовое основание',
                  value: measure.legalBasis,
                  icon: Icons.gavel_outlined,
                ),
                InfoRow(
                  label: 'Территория',
                  value: territory?.name ?? measure.territoryCode,
                  icon: Icons.map_outlined,
                ),
              ],
            ),
          ),
          const Gap(12),
          _Section(
            title: 'Документы',
            child: measure.documents.isEmpty
                ? const EmptyState(
                    title: 'Документы не указаны',
                    message: 'Уточните перечень документов в КСЗН.',
                    icon: Icons.description_outlined,
                  )
                : Column(
                    children: [
                      for (final link in measure.sortedDocuments)
                        _DocumentRow(
                          link: link,
                          documentName:
                              session
                                  .seed
                                  .documentByCode[link.documentCode]
                                  ?.name ??
                              link.documentCode,
                          documentDescription: session
                              .seed
                              .documentByCode[link.documentCode]
                              ?.description,
                        ),
                    ],
                  ),
          ),
          const Gap(12),
          _Section(
            title: 'Источники',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final source in measure.sortedSources)
                  _SourceRow(source: source),
                if (measure.sources.isEmpty)
                  Text(
                    'Источники не указаны.',
                    style: theme.textTheme.bodyMedium,
                  ),
              ],
            ),
          ),
          const Gap(12),
          _Section(
            title: 'Проверка сведений',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InfoRow(
                  label: 'Статус проверки',
                  value: _verificationLabel(measure.verificationStatus),
                  icon: Icons.verified_user_outlined,
                ),
                InfoRow(
                  label: 'Дата проверки',
                  value: formatDate(measure.verifiedAt),
                  icon: Icons.event_available_outlined,
                ),
                InfoRow(
                  label: 'Кто проверил',
                  value: measure.verifiedBy ?? 'не указан',
                  icon: Icons.person_outline,
                ),
                InfoRow(
                  label: 'Подтверждение срока',
                  value: measure.validityConfirmed
                      ? 'подтверждено ${formatDate(measure.validityConfirmedAt)}'
                      : 'не подтверждено',
                  icon: Icons.fact_check_outlined,
                ),
                if (measure.manualCheckRequired)
                  InfoRow(
                    label: 'Проверка в КСЗН',
                    value:
                        measure.manualCheckNote ?? 'требуется проверка условий',
                    icon: Icons.support_agent,
                  ),
                InfoRow(
                  label: 'Зависимость от дохода',
                  value: measure.incomeDependent
                      ? 'да, нужно уточнить в КСЗН'
                      : 'нет',
                  icon: Icons.payments_outlined,
                ),
              ],
            ),
          ),
          const Gap(20),
          _Actions(
            measure: measure,
            relatedSituations: relatedSituations,
            fromSituationCode: fromSituationCode,
            contextMismatch: contextMismatch,
          ),
          const Gap(16),
          const DisclaimerCard(),
          const Gap(12),
          ContactBlock(contacts: session.seed.meta.contacts),
          if (authority != null) ...[
            const Gap(16),
            _AuthorityShortcut(authority: authority),
          ],
        ],
      ),
    );
  }

  String _verificationLabel(VerificationStatus status) {
    return switch (status) {
      VerificationStatus.verified =>
        'Проверено командой проекта по официальным источникам',
      VerificationStatus.training => 'учебный пример',
      VerificationStatus.unverified => 'не проверено',
    };
  }

  Future<void> _toggleFavorite(BuildContext context, bool wasFavorite) async {
    final service = context.read<ProfileService>();
    final saved = await service.toggleFavorite(measure.code);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? (wasFavorite
                    ? 'Мера убрана из избранного.'
                    : 'Мера добавлена в избранное.')
              : (service.error ?? 'Не удалось сохранить избранное.'),
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.measure,
    required this.relatedSituations,
    required this.fromSituationCode,
    required this.contextMismatch,
  });

  final Measure measure;
  final List<LifeSituation> relatedSituations;
  final String? fromSituationCode;
  final bool contextMismatch;

  @override
  Widget build(BuildContext context) {
    final session = context.read<SessionContext>();
    final tracker = context.watch<ApplicationTracker>();
    final existing = tracker.activeForMeasure(measure.code);
    final authority = session.seed.authorityForMeasure(measure);
    final hasSelection = relatedSituations.isNotEmpty && !contextMismatch;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: hasSelection
              ? () => _startSelection(context, session)
              : null,
          icon: const Icon(Icons.rule),
          label: const Text('Подходит ли мне?'),
        ),
        if (!hasSelection) ...[
          const SizedBox(height: 6),
          Text(
            'Для этой меры подбор недоступен, смотрите карточку.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () {
            if (existing != null) {
              AppNavigator.openApplications(context);
            } else {
              _addApplication(context, tracker);
            }
          },
          icon: Icon(
            existing == null
                ? Icons.assignment_outlined
                : Icons.assignment_turned_in_outlined,
          ),
          label: Text(
            existing == null ? 'В мои заявления' : 'Заявление уже в работе',
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => AppNavigator.openChecklist(context, measure),
          icon: const Icon(Icons.checklist),
          label: const Text('Чек-лист документов'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => _addReminder(context),
          icon: const Icon(Icons.add_alert_outlined),
          label: const Text('Напомнить о сроке'),
        ),
        if (authority != null) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => AppNavigator.openAuthorities(
              context,
              initialCode: authority.code,
            ),
            icon: const Icon(Icons.map_outlined),
            label: const Text('Организация на карте'),
          ),
        ],
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => PrintService.printMeasure(
            context,
            measure: measure,
            seed: session.seed,
          ),
          icon: const Icon(Icons.print_outlined),
          label: const Text('Печать'),
        ),
      ],
    );
  }

  Future<void> _addApplication(
    BuildContext context,
    ApplicationTracker tracker,
  ) async {
    final record = await tracker.addForMeasure(measure);
    if (!context.mounted) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    if (record == null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(tracker.error ?? 'Не удалось добавить заявление.'),
        ),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Заявление добавлено в «Мои заявления».'),
        action: SnackBarAction(
          label: 'Открыть',
          onPressed: () => AppNavigator.openApplications(context),
        ),
      ),
    );
  }

  Future<void> _addReminder(BuildContext context) async {
    final reminders = context.read<ReminderService>();
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: addDays(today, 3),
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 3),
      helpText: 'Когда напомнить',
    );
    if (picked == null || !context.mounted) {
      return;
    }
    final reminder = await reminders.create(
      title: 'Проверить меру: ${measure.title}',
      note: measure.deadlineText,
      dueDate: picked,
      kind: ReminderKind.measure,
      measureCode: measure.code,
    );
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          reminder == null
              ? (reminders.error ?? 'Не удалось создать напоминание.')
              : 'Напоминание создано на ${formatDate(picked)}.',
        ),
      ),
    );
  }

  Future<void> _startSelection(
    BuildContext context,
    SessionContext session,
  ) async {
    if (fromSituationCode != null &&
        measure.situations.any(
          (link) => link.situationCode == fromSituationCode,
        )) {
      AppNavigator.openSelection(
        context,
        SelectionRequest(
          situationCode: fromSituationCode!,
          measureCode: measure.code,
          territoryCode: session.territoryCode,
        ),
      );
      return;
    }
    if (relatedSituations.length == 1) {
      AppNavigator.openSelection(
        context,
        SelectionRequest(
          situationCode: relatedSituations.first.code,
          measureCode: measure.code,
          territoryCode: session.territoryCode,
        ),
      );
      return;
    }
    final selected = await showModalBottomSheet<LifeSituation>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  'С какой ситуацией связана мера?',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final situation in relatedSituations)
                ListTile(
                  leading: const Icon(Icons.explore_outlined),
                  title: Text(situation.title),
                  onTap: () => Navigator.of(context).pop(situation),
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (selected != null && context.mounted) {
      AppNavigator.openSelection(
        context,
        SelectionRequest(
          situationCode: selected.code,
          measureCode: measure.code,
          territoryCode: session.territoryCode,
        ),
      );
    }
  }
}

class _AuthorityShortcut extends StatelessWidget {
  const _AuthorityShortcut({required this.authority});

  final Authority authority;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () =>
            AppNavigator.openAuthorities(context, initialCode: authority.code),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: scheme.secondaryContainer,
                foregroundColor: scheme.onSecondaryContainer,
                child: const Icon(Icons.account_balance_outlined),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Куда обращаться',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      authority.shortName,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      authority.address,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

class _DocumentRow extends StatelessWidget {
  const _DocumentRow({
    required this.link,
    required this.documentName,
    this.documentDescription,
  });

  final MeasureDocument link;
  final String documentName;
  final String? documentDescription;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            link.required ? Icons.check_circle_outline : Icons.circle_outlined,
            size: 20,
            color: link.required
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(documentName, style: theme.textTheme.bodyLarge),
                if (documentDescription != null)
                  Text(
                    documentDescription!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  '${link.required ? 'обязательный' : 'по ситуации'} · '
                  'копий: ${link.copies} · срок: ${link.validityText}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (link.note.trim().isNotEmpty)
                  Text(link.note, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.source});

  final Source source;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(source.title, style: theme.textTheme.bodyLarge),
              ),
              if (source.isPrimary)
                StatusBadge(
                  label: 'Основной',
                  icon: Icons.star_outline,
                  color: scheme.primary,
                ),
            ],
          ),
          const SizedBox(height: 4),
          SelectableText(
            source.url,
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.primary),
          ),
          const SizedBox(height: 2),
          Text(
            'Дата обращения: ${formatDate(source.accessedAt)}'
            '${source.note.trim().isEmpty ? '' : ' · ${source.note}'}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: () => _openUrl(context, source.url),
            icon: const Icon(Icons.open_in_new, size: 18),
            label: const Text('Открыть источник'),
          ),
        ],
      ),
    );
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      _showMessage(context, 'Ссылка имеет недопустимый формат.');
      return;
    }
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        _showMessage(
          context,
          'Не удалось открыть ссылку. Скопируйте адрес вручную.',
        );
      }
    } catch (_) {
      if (context.mounted) {
        _showMessage(
          context,
          'Не удалось открыть ссылку. Скопируйте адрес вручную.',
        );
      }
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
