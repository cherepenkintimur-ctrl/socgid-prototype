import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../app/session_context.dart';
import '../../core/formatters.dart';
import '../../data/models/situation.dart';
import '../../domain/rules/selection_request.dart';
import '../../widgets/disclaimer_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/layout.dart';
import '../../widgets/measure_card.dart';
import '../../widgets/situation_card.dart';

class SituationPage extends StatelessWidget {
  const SituationPage({super.key, required this.situation});

  final LifeSituation situation;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = session.catalog.situationMeasures(
      situation.code,
      session.territoryCode,
    );

    return Scaffold(
      appBar: AppBar(title: Text(situation.title)),
      body: PageScrollView(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  iconForSituation(situation.icon),
                  size: 36,
                  color: scheme.onSecondaryContainer,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        situation.title,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        situation.description,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Gap(16),
          FilledButton.icon(
            onPressed: () => AppNavigator.openSelection(
              context,
              SelectionRequest(
                situationCode: situation.code,
                territoryCode: session.territoryCode,
              ),
            ),
            icon: const Icon(Icons.rule),
            label: const Text('Подобрать меры по этой ситуации'),
          ),
          const Gap(20),
          Text(
            items.isEmpty
                ? 'Связанные меры'
                : pluralize(
                    items.length,
                    'связанная мера',
                    'связанные меры',
                    'связанных мер',
                  ),
            style: theme.textTheme.titleLarge,
          ),
          const Gap(10),
          if (items.isEmpty)
            const EmptyState(
              title: 'Пока нет опубликованных мер',
              message:
                  'Для этой ситуации в учебном наборе нет проверенных мер. '
                  'Посмотрите каталог или выберите другую ситуацию.',
              icon: Icons.inbox_outlined,
            )
          else
            for (final item in items) ...[
              MeasureCard(
                measure: item.measure,
                publication: item.publication,
                categoryName: session.catalog.categoryName(
                  item.measure.categoryCode,
                ),
                levelLabel: session.catalog.levelLabel(item.measure.level),
                relevanceNote: item.relevanceNote,
                onTap: () => AppNavigator.openMeasure(
                  context,
                  measureCode: item.measure.code,
                  fromSituationCode: situation.code,
                ),
              ),
              const Gap(10),
            ],
          const Gap(12),
          const DisclaimerCard(compact: true),
        ],
      ),
    );
  }
}
