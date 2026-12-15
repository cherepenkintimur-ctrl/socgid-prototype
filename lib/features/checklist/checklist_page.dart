import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/session_context.dart';
import '../../core/app_info.dart';
import '../../data/models/measure.dart';
import '../../data/repositories/local_store.dart';
import '../../domain/checklist_service.dart';
import '../../widgets/disclaimer_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/layout.dart';
import '../../widgets/section_header.dart';
import '../print/print_service.dart';

/// Локальный чек-лист документов по одной мере.
class ChecklistPage extends StatefulWidget {
  const ChecklistPage({super.key, required this.measure});

  final Measure measure;

  @override
  State<ChecklistPage> createState() => _ChecklistPageState();
}

class _ChecklistPageState extends State<ChecklistPage> {
  bool _reconciled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reconciled) {
      return;
    }
    _reconciled = true;
    final service = context.read<ChecklistService>();
    final codes = widget.measure.documents.map((link) => link.documentCode);
    unawaited(service.reconcileMeasure(widget.measure.code, codes));
  }

  @override
  Widget build(BuildContext context) {
    final measure = widget.measure;
    final session = context.watch<SessionContext>();
    final service = context.watch<ChecklistService>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final documentCodes = measure.documents.map((link) => link.documentCode);
    final state = service.stateFor(measure.code, documentCodes);

    return Scaffold(
      appBar: AppBar(title: const Text('Чек-лист документов')),
      body: PageScrollView(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(measure.title, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(
                    'Отметьте, какие документы уже есть. Отметки сохраняются '
                    'только на этом устройстве.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: state.progress,
                            minHeight: 10,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${state.haveCount} из ${state.total}',
                        style: theme.textTheme.labelLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    state.isComplete
                        ? 'Все документы отмечены. Проверьте сроки действия.'
                        : 'Отмечено «Есть»: ${state.haveCount}. '
                              'Осталось: ${state.total - state.haveCount}.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: state.isComplete
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (service.error != null) ...[
            const Gap(12),
            _ErrorBanner(
              message: service.error!,
              onDismiss: service.clearError,
            ),
          ],
          const Gap(16),
          if (measure.documents.isEmpty)
            const EmptyState(
              title: 'Документы не указаны',
              message: 'Перечень документов нужно уточнить в КСЗН.',
              icon: Icons.description_outlined,
            )
          else ...[
            const SectionHeader(
              title: 'Документы',
              subtitle: 'Для каждого документа выберите один вариант.',
            ),
            for (final link in measure.sortedDocuments) ...[
              _ChecklistDocumentCard(
                measureCode: measure.code,
                documentCode: link.documentCode,
                documentName:
                    session.seed.documentByCode[link.documentCode]?.name ??
                    link.documentCode,
                documentDescription:
                    session.seed.documentByCode[link.documentCode]?.description,
                required: link.required,
                copies: link.copies,
                validityText: link.validityText,
                note: link.note,
                selected: state.markFor(link.documentCode),
                documentCodes: documentCodes.toList(),
              ),
              const Gap(10),
            ],
          ],
          const Gap(16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: state.total == 0
                      ? null
                      : () => _reset(context, service),
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Сбросить'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: measure.documents.isEmpty
                      ? null
                      : () => PrintService.printChecklist(
                          context,
                          measure: measure,
                          seed: session.seed,
                          checklist: state,
                        ),
                  icon: const Icon(Icons.print_outlined),
                  label: const Text('Печать'),
                ),
              ),
            ],
          ),
          const Gap(16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline, color: scheme.onSurfaceVariant),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    localDataWarning,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Gap(12),
          const DisclaimerCard(compact: true),
        ],
      ),
    );
  }

  Future<void> _reset(BuildContext context, ChecklistService service) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Сбросить отметки?'),
          content: const Text(
            'Все отметки по этой мере будут удалены с устройства.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Сбросить'),
            ),
          ],
        );
      },
    );
    if (confirmed != true) {
      return;
    }
    final success = await service.resetMeasure(widget.measure.code);
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Отметки по мере удалены.'
              : service.error ?? 'Не удалось удалить отметки.',
        ),
      ),
    );
  }
}

class _ChecklistDocumentCard extends StatelessWidget {
  const _ChecklistDocumentCard({
    required this.measureCode,
    required this.documentCode,
    required this.documentName,
    required this.documentDescription,
    required this.required,
    required this.copies,
    required this.validityText,
    required this.note,
    required this.selected,
    required this.documentCodes,
  });

  final String measureCode;
  final String documentCode;
  final String documentName;
  final String? documentDescription;
  final bool required;
  final int copies;
  final String validityText;
  final String note;
  final ChecklistMark? selected;
  final List<String> documentCodes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  required ? Icons.check_circle_outline : Icons.circle_outlined,
                  size: 20,
                  color: required ? scheme.primary : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(documentName, style: theme.textTheme.titleSmall),
                      if (documentDescription != null)
                        Text(
                          documentDescription!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${required ? 'Обязательный' : 'По ситуации'} · '
              'копий: $copies · срок: $validityText',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (note.trim().isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(note, style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final mark in ChecklistMark.values)
                  ChoiceChip(
                    label: Text(mark.label),
                    selected: selected == mark,
                    onSelected: (_) => _setMark(context, mark),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setMark(BuildContext context, ChecklistMark mark) async {
    final service = context.read<ChecklistService>();
    final success = await service.setMark(
      measureCode,
      documentCodes,
      documentCode,
      mark,
    );
    if (!success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(service.error ?? 'Не удалось сохранить отметку.'),
        ),
      );
    }
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: scheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onErrorContainer),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close),
            tooltip: 'Закрыть',
          ),
        ],
      ),
    );
  }
}
