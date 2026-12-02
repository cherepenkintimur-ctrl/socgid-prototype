import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../app/session_context.dart';
import '../../data/models/category.dart';
import '../../data/models/enums.dart';
import '../../data/models/territory.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/layout.dart';
import '../../widgets/measure_card.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  String? _categoryCode;
  TerritoryLevel? _level;
  String _situationCode = 'all';

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final theme = Theme.of(context);
    final categories = session.catalog.visibleCategories(session.territoryCode);
    final measures = session.catalog.visibleMeasures(
      territoryCode: session.territoryCode,
      categoryCode: _categoryCode,
      level: _level,
      situationCode: _situationCode == 'all' ? null : _situationCode,
    );

    return PageScrollView(
      children: [
        _FilterPanel(
          categories: categories,
          selectedCategory: _categoryCode,
          selectedLevel: _level,
          selectedSituation: _situationCode,
          selectedTerritory: session.territoryCode,
          onCategoryChanged: (value) => setState(() => _categoryCode = value),
          onLevelChanged: (value) => setState(() => _level = value),
          onSituationChanged: (value) => setState(() => _situationCode = value),
          onTerritoryChanged: session.setTerritory,
          onReset: _reset,
        ),
        const Gap(16),
        Row(
          children: [
            Expanded(
              child: Text(
                measures.isEmpty
                    ? 'Ничего не найдено'
                    : 'Найдено: ${measures.length}',
                style: theme.textTheme.titleMedium,
              ),
            ),
            TextButton.icon(
              onPressed: () => AppNavigator.openSearch(context),
              icon: const Icon(Icons.search, size: 18),
              label: const Text('Поиск'),
            ),
          ],
        ),
        const Gap(8),
        if (measures.isEmpty)
          EmptyState(
            title: 'По выбранным фильтрам мер нет',
            message: 'Попробуйте сбросить фильтры или выбрать другую категорию.',
            icon: Icons.filter_alt_off_outlined,
            action: OutlinedButton(
              onPressed: _reset,
              child: const Text('Сбросить фильтры'),
            ),
          )
        else
          for (final measure in measures) ...[
            MeasureCard(
              measure: measure,
              publication: session.catalog.publicationFilter.check(measure),
              categoryName: session.catalog.categoryName(measure.categoryCode),
              levelLabel: session.catalog.levelLabel(measure.level),
              onTap: () => AppNavigator.openMeasure(
                context,
                measureCode: measure.code,
              ),
            ),
            const Gap(10),
          ],
        const Gap(8),
        Text(
          'Показаны меры, применимые к выбранной территории. '
          'Архивные, просроченные и непроверенные меры в каталог не попадают.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  void _reset() {
    final session = context.read<SessionContext>();
    setState(() {
      _categoryCode = null;
      _level = null;
      _situationCode = 'all';
    });
    session.setTerritory('42-topki');
  }
}

class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
    required this.categories,
    required this.selectedCategory,
    required this.selectedLevel,
    required this.selectedSituation,
    required this.selectedTerritory,
    required this.onCategoryChanged,
    required this.onLevelChanged,
    required this.onSituationChanged,
    required this.onTerritoryChanged,
    required this.onReset,
  });

  final List<Category> categories;
  final String? selectedCategory;
  final TerritoryLevel? selectedLevel;
  final String selectedSituation;
  final String selectedTerritory;
  final ValueChanged<String?> onCategoryChanged;
  final ValueChanged<TerritoryLevel?> onLevelChanged;
  final ValueChanged<String> onSituationChanged;
  final ValueChanged<String> onTerritoryChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = context.watch<SessionContext>();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Фильтры', style: theme.textTheme.titleMedium),
                ),
                TextButton.icon(
                  onPressed: onReset,
                  icon: const Icon(Icons.restart_alt, size: 18),
                  label: const Text('Сбросить'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Категория',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Все'),
                  selected: selectedCategory == null,
                  onSelected: (_) => onCategoryChanged(null),
                ),
                for (final category in categories)
                  ChoiceChip(
                    label: Text(category.name),
                    selected: selectedCategory == category.code,
                    onSelected: (_) => onCategoryChanged(category.code),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Уровень поддержки',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Все'),
                  selected: selectedLevel == null,
                  onSelected: (_) => onLevelChanged(null),
                ),
                for (final level in TerritoryLevel.values)
                  ChoiceChip(
                    label: Text(session.catalog.levelLabel(level)),
                    selected: selectedLevel == level,
                    onSelected: (_) => onLevelChanged(level),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 520;
                final situation = _SituationDropdown(
                  value: selectedSituation,
                  onChanged: onSituationChanged,
                );
                final territory = _TerritoryDropdown(
                  value: selectedTerritory,
                  territories: session.seed.territories,
                  onChanged: onTerritoryChanged,
                );
                if (narrow) {
                  return Column(
                    children: [
                      situation,
                      const SizedBox(height: 12),
                      territory,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: situation),
                    const SizedBox(width: 12),
                    Expanded(child: territory),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SituationDropdown extends StatelessWidget {
  const _SituationDropdown({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    return InputDecorator(
      decoration: const InputDecoration(labelText: 'Жизненная ситуация'),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          items: [
            const DropdownMenuItem(value: 'all', child: Text('Все ситуации')),
            for (final situation in session.seed.sortedSituations)
              DropdownMenuItem(
                value: situation.code,
                child: Text(situation.title),
              ),
          ],
          onChanged: (newValue) {
            if (newValue != null) {
              onChanged(newValue);
            }
          },
        ),
      ),
    );
  }
}

class _TerritoryDropdown extends StatelessWidget {
  const _TerritoryDropdown({
    required this.value,
    required this.territories,
    required this.onChanged,
  });

  final String value;
  final List<Territory> territories;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: const InputDecoration(labelText: 'Территория'),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          items: [
            for (final territory in territories)
              DropdownMenuItem(
                value: territory.code,
                child: Text(territory.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (newValue) {
            if (newValue != null) {
              onChanged(newValue);
            }
          },
        ),
      ),
    );
  }
}
