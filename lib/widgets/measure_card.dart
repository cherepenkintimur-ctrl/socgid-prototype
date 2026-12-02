import 'package:material_ui/material_ui.dart';

import '../core/formatters.dart';
import '../data/models/measure.dart';
import '../domain/publication_filter.dart';
import 'status_badge.dart';

class MeasureCard extends StatelessWidget {
  const MeasureCard({
    super.key,
    required this.measure,
    required this.publication,
    required this.categoryName,
    required this.levelLabel,
    required this.onTap,
    this.relevanceNote,
    this.highlighted = false,
  });

  final Measure measure;
  final PublicationCheck publication;
  final String categoryName;
  final String levelLabel;
  final VoidCallback onTap;
  final String? relevanceNote;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final needsCheck = measure.manualCheckRequired || measure.incomeDependent;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: highlighted ? scheme.primary : scheme.outlineVariant,
          width: highlighted ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusBadge(
                    label: categoryName,
                    icon: Icons.folder_outlined,
                    color: scheme.primary,
                  ),
                  StatusBadge(
                    label: levelLabel,
                    icon: Icons.account_balance_outlined,
                    color: scheme.secondary,
                  ),
                  if (measure.isTraining)
                    StatusBadge(
                      label: 'Учебный пример',
                      icon: Icons.school_outlined,
                      color: scheme.tertiary,
                    ),
                  if (publication.hasStaleWarning)
                    StatusBadge(
                      label: 'Требует проверки',
                      icon: Icons.schedule_outlined,
                      color: scheme.error,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(measure.title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                measure.shortDescription,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              if (relevanceNote != null && relevanceNote!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    relevanceNote!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: needsCheck
                          ? StatusBadge(
                              label: 'Нужно уточнить',
                              icon: Icons.help_outline,
                              color: scheme.tertiary,
                            )
                          : publication.badge != null
                              ? StatusBadge(
                                  label: publication.badge!,
                                  icon: Icons.verified_outlined,
                                  color: scheme.primary,
                                )
                              : const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Подробнее',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right, color: scheme.primary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Компактная строка меры для результатов подбора.
class MeasureResultHeader extends StatelessWidget {
  const MeasureResultHeader({
    super.key,
    required this.measure,
    required this.trailing,
  });

  final Measure measure;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(measure.title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(
                '${documentsCount(measure.documents.length)} · ${measure.authority}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        trailing,
      ],
    );
  }
}
