import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../app/session_context.dart';
import '../../core/app_info.dart';
import '../../core/formatters.dart';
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
    final seed = session.seed;
    final theme = Theme.of(context);
    final situations = seed.sortedSituations;

    return PageScrollView(
      children: [
        _Hero(session: session),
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
              avatar: const Icon(Icons.support_agent, size: 18),
              label: const Text('Контакты КСЗН'),
              onPressed: () => AppNavigator.openInfo(context, InfoSection.contacts),
            ),
            ActionChip(
              avatar: const Icon(Icons.info_outline, size: 18),
              label: const Text('О проекте'),
              onPressed: () => AppNavigator.openInfo(context, InfoSection.about),
            ),
            ActionChip(
              avatar: const Icon(Icons.link, size: 18),
              label: const Text('Источники'),
              onPressed: () => AppNavigator.openInfo(context, InfoSection.sources),
            ),
            ActionChip(
              avatar: const Icon(Icons.lock_outline, size: 18),
              label: const Text('Конфиденциальность'),
              onPressed: () => AppNavigator.openInfo(context, InfoSection.privacy),
            ),
            ActionChip(
              avatar: const Icon(Icons.android, size: 18),
              label: const Text('Установка'),
              onPressed: () => AppNavigator.openInfo(context, InfoSection.install),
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

class _Hero extends StatelessWidget {
  const _Hero({required this.session});

  final SessionContext session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final measures = session.catalog.allVisibleMeasures(session.territoryCode).length;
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
              const StatusBadge(
                label: 'Офлайн',
                icon: Icons.wifi_off,
              ),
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
