import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../app/session_context.dart';
import '../../core/app_info.dart';
import '../../core/formatters.dart';
import '../../domain/application_tracker.dart';
import '../../domain/profile_service.dart';
import '../../domain/reminder_service.dart';
import '../../widgets/disclaimer_card.dart';
import '../../widgets/layout.dart';
import '../../widgets/section_header.dart';
import '../../widgets/situation_card.dart';
import '../../widgets/status_badge.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.onOpenTab});

  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final profile = context.watch<ProfileService>();
    final tracker = context.watch<ApplicationTracker>();
    final reminders = context.watch<ReminderService>();
    final seed = session.seed;
    final theme = Theme.of(context);
    final situations = seed.sortedSituations;
    final now = DateTime.now();
    final dueToday = reminders.pending
        .where((item) => item.isToday(now))
        .length;
    final overdue = reminders.overdueCount(now);
    final upcoming = reminders.upcoming(now, days: 7);
    final nextReminder = upcoming.isEmpty ? null : upcoming.first;

    return PageScrollView(
      children: [
        _Hero(session: session),
        if (overdue > 0 || dueToday > 0) ...[
          const Gap(12),
          _ReminderAlert(
            overdue: overdue,
            dueToday: dueToday,
            onOpen: () => AppNavigator.openReminders(context),
          ),
        ],
        const Gap(12),
        _PersonalCard(
          profile: profile,
          tracker: tracker,
          reminders: reminders,
          nextReminderTitle: nextReminder?.title,
          nextReminderDate: nextReminder?.dueDate,
          onOpenProfile: () => AppNavigator.openProfile(context),
          onOpenApplications: () => AppNavigator.openApplications(context),
          onOpenReminders: () => AppNavigator.openReminders(context),
        ),
        const Gap(16),
        _SearchLauncher(onTap: () => AppNavigator.openSearch(context)),
        const Gap(24),
        SectionHeader(
          title: 'С чего начать',
          subtitle: 'Выберите ситуацию — покажем подходящие меры и документы.',
          action: TextButton(
            onPressed: () => onOpenTab(2),
            child: const Text('Каталог'),
          ),
        ),
        for (final situation in situations) ...[
          SituationCard(
            situation: situation,
            measuresCount: session.catalog.countForSituation(
              situation.code,
              session.territoryCode,
            ),
            onTap: () => AppNavigator.openSituation(context, situation),
          ),
          const Gap(10),
        ],
        const Gap(14),
        const SectionHeader(
          title: 'Как это работает',
          subtitle: 'Три шага без регистрации и интернета.',
        ),
        const _HowItWorks(),
        const Gap(24),
        const DisclaimerCard(),
        const Gap(20),
        const SectionHeader(title: 'Полезное'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.list_alt, size: 18),
              label: const Text('Все меры'),
              onPressed: () => onOpenTab(2),
            ),
            ActionChip(
              avatar: const Icon(Icons.assignment_outlined, size: 18),
              label: const Text('Мои заявления'),
              onPressed: () => AppNavigator.openApplications(context),
            ),
            ActionChip(
              avatar: const Icon(Icons.notifications_none, size: 18),
              label: const Text('Напоминания'),
              onPressed: () => AppNavigator.openReminders(context),
            ),
            ActionChip(
              avatar: const Icon(Icons.map_outlined, size: 18),
              label: const Text('Организации'),
              onPressed: () => AppNavigator.openAuthorities(context),
            ),
            ActionChip(
              avatar: const Icon(Icons.person_outline, size: 18),
              label: const Text('Мой профиль'),
              onPressed: () => AppNavigator.openProfile(context),
            ),
            ActionChip(
              avatar: const Icon(Icons.support_agent, size: 18),
              label: const Text('Контакты КСЗН'),
              onPressed: () =>
                  AppNavigator.openInfo(context, InfoSection.contacts),
            ),
            ActionChip(
              avatar: const Icon(Icons.info_outline, size: 18),
              label: const Text('О проекте'),
              onPressed: () =>
                  AppNavigator.openInfo(context, InfoSection.about),
            ),
            ActionChip(
              avatar: const Icon(Icons.link, size: 18),
              label: const Text('Источники'),
              onPressed: () =>
                  AppNavigator.openInfo(context, InfoSection.sources),
            ),
            ActionChip(
              avatar: const Icon(Icons.lock_outline, size: 18),
              label: const Text('Конфиденциальность'),
              onPressed: () =>
                  AppNavigator.openInfo(context, InfoSection.privacy),
            ),
            ActionChip(
              avatar: const Icon(Icons.android, size: 18),
              label: const Text('Установка'),
              onPressed: () =>
                  AppNavigator.openInfo(context, InfoSection.install),
            ),
          ],
        ),
        const Gap(28),
        Center(
          child: Column(
            children: [
              Text(
                session.versionLabel,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Данные: ${seed.meta.isDraftSeed ? 'учебный набор' : 'проверенный набор'} '
                'v${seed.meta.version}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReminderAlert extends StatelessWidget {
  const _ReminderAlert({
    required this.overdue,
    required this.dueToday,
    required this.onOpen,
  });

  final int overdue;
  final int dueToday;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = overdue > 0 ? scheme.error : scheme.tertiary;
    final parts = <String>[
      if (overdue > 0) 'просрочено: $overdue',
      if (dueToday > 0) 'сегодня: $dueToday',
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.notifications_active_outlined, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Напоминания: ${parts.join(' · ')}',
              style: theme.textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
          TextButton(onPressed: onOpen, child: const Text('Открыть')),
        ],
      ),
    );
  }
}

class _PersonalCard extends StatelessWidget {
  const _PersonalCard({
    required this.profile,
    required this.tracker,
    required this.reminders,
    required this.nextReminderTitle,
    required this.nextReminderDate,
    required this.onOpenProfile,
    required this.onOpenApplications,
    required this.onOpenReminders,
  });

  final ProfileService profile;
  final ApplicationTracker tracker;
  final ReminderService reminders;
  final String? nextReminderTitle;
  final DateTime? nextReminderDate;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenApplications;
  final VoidCallback onOpenReminders;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final data = profile.profile;
    final overdue = tracker.overdueCount(DateTime.now());

    return Card(
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: scheme.primaryContainer,
              foregroundColor: scheme.onPrimaryContainer,
              child: const Icon(Icons.person_outline),
            ),
            title: Text(
              data.hasName ? data.name : 'Мой профиль',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              data.hasAnswers
                  ? data.summary
                  : 'Заполните ответы — подбор станет точнее',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: onOpenProfile,
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(
              Icons.assignment_outlined,
              color: overdue > 0 ? scheme.error : null,
            ),
            title: Text(
              tracker.activeCount == 0
                  ? 'Мои заявления'
                  : 'Заявления: ${tracker.activeCount} в работе',
            ),
            subtitle: Text(
              overdue > 0
                  ? 'Просрочен срок ответа: $overdue'
                  : tracker.activeCount == 0
                  ? 'Статусы и сроки обращений'
                  : 'Статус и срок ответа под контролем',
              style: overdue > 0 ? TextStyle(color: scheme.error) : null,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: onOpenApplications,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.notifications_none),
            title: Text(
              reminders.pendingCount == 0
                  ? 'Напоминания'
                  : 'Напоминания: ${reminders.pendingCount}',
            ),
            subtitle: Text(
              nextReminderTitle == null
                  ? 'Сроки визитов и подачи документов'
                  : '$nextReminderTitle · ${formatDate(nextReminderDate)}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: onOpenReminders,
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.session});

  final SessionContext session;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final measures = session.catalog
        .allVisibleMeasures(session.territoryCode)
        .length;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primaryContainer,
            scheme.secondaryContainer.withValues(alpha: 0.85),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.volunteer_activism_outlined,
                  color: scheme.primary,
                ),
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
              const StatusBadge(label: 'Офлайн', icon: Icons.wifi_off),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            appTagline,
            style: theme.textTheme.titleMedium?.copyWith(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Понятный справочник мер поддержки и чек-лист документов '
            'для жителей Топкинского округа.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onPrimaryContainer.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusBadge(
                label: measuresCount(measures),
                icon: Icons.description_outlined,
                color: scheme.onPrimaryContainer,
              ),
              StatusBadge(
                label: 'Без регистрации',
                icon: Icons.person_outline,
                color: scheme.onPrimaryContainer,
              ),
              StatusBadge(
                label: 'Без рекламы',
                icon: Icons.block_outlined,
                color: scheme.onPrimaryContainer,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SearchLauncher extends StatelessWidget {
  const _SearchLauncher({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      label: 'Открыть поиск по мерам и документам',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            children: [
              Icon(Icons.search, color: scheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Найти меру или документ',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              Icon(Icons.arrow_forward, color: scheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    const steps = [
      (
        icon: Icons.touch_app_outlined,
        title: 'Выберите ситуацию',
        text: 'Например, рождение ребёнка или оплата ЖКУ.',
      ),
      (
        icon: Icons.rule_outlined,
        title: 'Ответьте на 3 вопроса',
        text: 'Возраст, число детей и льготная категория. Можно ответить «Не знаю».',
      ),
      (
        icon: Icons.fact_check_outlined,
        title: 'Получите список',
        text: 'Подходящие меры, объяснения и чек-лист документов.',
      ),
    ];
    return Column(
      children: [
        for (var index = 0; index < steps.length; index++) ...[
          _StepCard(
            number: index + 1,
            icon: steps[index].icon,
            title: steps[index].title,
            text: steps[index].text,
          ),
          if (index != steps.length - 1) const Gap(8),
        ],
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.number,
    required this.icon,
    required this.title,
    required this.text,
  });

  final int number;
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  '$number',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Icon(icon, color: scheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    text,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
