import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../app/session_context.dart';
import '../../domain/search_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/layout.dart';
import '../../widgets/measure_card.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onQueryChanged);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onQueryChanged)
      ..dispose();
    super.dispose();
  }

  void _onQueryChanged() {
    final next = _controller.text;
    if (next == _query) {
      return;
    }
    setState(() => _query = next);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final service = SearchService(seed: session.seed, catalog: session.catalog);
    final results = service.search(_query, session.territoryCode);

    return Scaffold(
      appBar: AppBar(title: const Text('Поиск')),
      body: PageScrollView(
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Название меры, документ или ситуация',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () => _controller.clear(),
                      icon: const Icon(Icons.clear),
                      tooltip: 'Очистить',
                    ),
            ),
          ),
          const Gap(8),
          Text(
            'Поиск выполняется на устройстве. Запрос не сохраняется и не '
            'логируется.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const Gap(16),
          if (_query.trim().isEmpty)
            _SearchHints(
              onSituationTap: (code) {
                final situation = session.seed.situationByCode[code];
                if (situation != null) {
                  AppNavigator.openSituation(context, situation);
                }
              },
            )
          else if (results.isEmpty)
            EmptyState(
              title: 'Ничего не найдено',
              message:
                  'Попробуйте другое слово или посмотрите каталог мер. '
                  'Например: «пособие», «ЖКУ», «пенсия», «документы».',
              icon: Icons.search_off_outlined,
              action: OutlinedButton.icon(
                onPressed: () => _controller.clear(),
                icon: const Icon(Icons.clear),
                label: const Text('Очистить запрос'),
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Найдено: ${results.length}',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Text(
                  session.catalog.territoryPolicy.labelFor(
                    session.territoryCode,
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const Gap(10),
            for (final result in results) ...[
              MeasureCard(
                measure: result.measure,
                publication: session.catalog.publicationFilter.check(
                  result.measure,
                ),
                categoryName: session.catalog.categoryName(
                  result.measure.categoryCode,
                ),
                levelLabel: session.catalog.levelLabel(result.measure.level),
                relevanceNote: 'Совпадение в ${result.matchedIn}',
                onTap: () => AppNavigator.openMeasure(
                  context,
                  measureCode: result.measure.code,
                ),
              ),
              const Gap(10),
            ],
          ],
          const Gap(16),
          Text(
            'Показаны только опубликованные и применимые к выбранной '
            'территории меры. Архивные и непроверенные сведения в поиск не '
            'попадают.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchHints extends StatelessWidget {
  const _SearchHints({required this.onSituationTap});

  final ValueChanged<String> onSituationTap;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Что можно найти', style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(
          'Меры, документы, органы и жизненные ситуации. Поиск понимает '
          'простые синонимы: «детские», «коммуналка», «похороны».',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        Text('Популярные ситуации', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final situation in session.seed.sortedSituations)
              ActionChip(
                label: Text(situation.title),
                onPressed: () => onSituationTap(situation.code),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Примеры запросов', style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final example in const [
              'пособие',
              'ЖКУ',
              'пенсия',
              'многодетная семья',
              'инвалидность',
              'документы',
            ])
              Chip(
                avatar: const Icon(Icons.search, size: 16),
                label: Text(example),
              ),
          ],
        ),
      ],
    );
  }
}
