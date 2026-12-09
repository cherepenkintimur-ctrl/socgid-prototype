import 'package:material_ui/material_ui.dart';

import '../core/formatters.dart';
import '../data/models/situation.dart';

IconData iconForSituation(String icon) {
  return switch (icon) {
    'baby' => Icons.child_care_outlined,
    'family' => Icons.family_restroom_outlined,
    'accessibility' => Icons.accessible_outlined,
    'home' => Icons.home_work_outlined,
    'lifebuoy' => Icons.support_outlined,
    'elderly' => Icons.elderly_outlined,
    _ => Icons.category_outlined,
  };
}

class SituationCard extends StatelessWidget {
  const SituationCard({
    super.key,
    required this.situation,
    required this.measuresCount,
    required this.onTap,
  });

  final LifeSituation situation;
  final int measuresCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  iconForSituation(situation.icon),
                  color: scheme.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(situation.title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      situation.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      measuresCount == 0
                          ? 'Пока нет опубликованных мер'
                          : measuresCountText(measuresCount),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  String measuresCountText(int count) {
    return pluralize(
      count,
      'доступная мера',
      'доступные меры',
      'доступных мер',
    );
  }
}
