import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../core/dates.dart';
import '../../core/formatters.dart';
import '../../data/models/application_record.dart';
import '../../domain/application_tracker.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/layout.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

/// Локальный трекер заявлений: статусы, сроки и заметки.
class ApplicationsPage extends StatelessWidget {
  const ApplicationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tracker = context.watch<ApplicationTracker>();
    final today = DateTime.now();
    final active = tracker.active;
    final finished = tracker.finished;

    return Scaffold(
      appBar: AppBar(title: const Text('Мои заявления')),
      body: PageScrollView(
        children: [
          if (tracker.error != null) ...[
            _ErrorBanner(message: tracker.error!, onClose: tracker.clearError),
            const Gap(12),
          ],
          if (tracker.loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (tracker.applications.isEmpty)
            EmptyState(
              title: 'Заявлений пока нет',
              message:
                  'Откройте меру в каталоге и нажмите «В мои заявления». '
                  'Здесь появятся статус, срок ответа и заметки. '
                  'Данные хранятся только на устройстве.',
              icon: Icons.assignment_outlined,
              action: FilledButton.icon(
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                icon: const Icon(Icons.list_alt),
                label: const Text('Перейти в каталог'),
              ),
            )
          else ...[
            _SummaryCard(
              activeCount: active.length,
              overdueCount: tracker.overdueCount(today),
              finishedCount: finished.length,
            ),
            const Gap(20),
            const SectionHeader(
              title: 'В работе',
              subtitle: 'Планируемые, поданные и рассматриваемые заявления.',
            ),
            if (active.isEmpty)
              const _MutedMessage('Активных заявлений нет.')
            else
              for (final record in active) ...[
                _ApplicationCard(record: record, today: today),
                const Gap(10),
              ],
            if (finished.isNotEmpty) ...[
              const Gap(12),
              const SectionHeader(
                title: 'Завершённые',
                subtitle: 'Одобренные, отклонённые и закрытые заявления.',
              ),
              for (final record in finished) ...[
                _ApplicationCard(record: record, today: today),
                const Gap(10),
              ],
            ],
            const Gap(8),
            Text(
              'Статус заявления вы отмечаете сами. Приложение не получает '
              'сведения о решении органа и не заменяет официальное уведомление.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.activeCount,
    required this.overdueCount,
    required this.finishedCount,
  });

  final int activeCount;
  final int overdueCount;
  final int finishedCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _SummaryItem(
              value: '$activeCount',
              label: 'в работе',
              icon: Icons.hourglass_empty,
              color: scheme.primary,
            ),
            _SummaryItem(
              value: '$overdueCount',
              label: 'просрочено',
              icon: Icons.warning_amber_outlined,
              color: overdueCount > 0 ? scheme.error : scheme.onSurfaceVariant,
            ),
            _SummaryItem(
              value: '$finishedCount',
              label: 'завершено',
              icon: Icons.task_alt,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({required this.record, required this.today});

  final ApplicationRecord record;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final tracker = context.read<ApplicationTracker>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final overdue = record.isOverdue(today);
    final daysLeft = record.daysUntilExpected(today);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(
                  label: record.status.label,
                  color: _statusColor(scheme, record.status),
                ),
                const Spacer(),
                PopupMenuButton<String>(
                  tooltip: 'Действия',
                  onSelected: (value) =>
                      _handleAction(context, tracker, record, value),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'expected',
                      child: Text('Изменить срок ответа'),
                    ),
                    if (record.expectedAt != null)
                      const PopupMenuItem(
                        value: 'clear_expected',
                        child: Text('Убрать срок ответа'),
                      ),
                    const PopupMenuItem(
                      value: 'note',
                      child: Text('Изменить заметку'),
                    ),
                    const PopupMenuItem(
                      value: 'measure',
                      child: Text('Открыть меру'),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Удалить заявление'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(record.measureTitle, style: theme.textTheme.titleMedium),
            if (record.authority.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                record.authority,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (record.submittedAt != null)
                  _DateChip(
                    icon: Icons.send_outlined,
                    label: 'Подано ${formatDate(record.submittedAt)}',
                  ),
                if (record.expectedAt != null)
                  _DateChip(
                    icon: overdue
                        ? Icons.warning_amber_outlined
                        : Icons.event_outlined,
                    label: overdue
                        ? 'Срок прошёл ${formatDate(record.expectedAt)}'
                        : 'Ответ до ${formatDate(record.expectedAt)}',
                    color: overdue ? scheme.error : null,
                  ),
                if (record.decisionAt != null)
                  _DateChip(
                    icon: Icons.gavel_outlined,
                    label: 'Решение ${formatDate(record.decisionAt)}',
                  ),
                if (record.expectedAt != null && !record.isFinished && !overdue)
                  _DateChip(
                    icon: Icons.timelapse,
                    label: daysLeft == 0
                        ? 'срок сегодня'
                        : 'осталось ${pluralize(daysLeft ?? 0, 'день', 'дня', 'дней')}',
                  ),
              ],
            ),
            if (record.note.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(record.note, style: theme.textTheme.bodySmall),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Text('Статус:', style: theme.textTheme.labelMedium),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<ApplicationStatus>(
                      isExpanded: true,
                      value: record.status,
                      items: [
                        for (final status in ApplicationStatus.values)
                          DropdownMenuItem(
                            value: status,
                            child: Text(status.label),
                          ),
                      ],
                      onChanged: (value) async {
                        if (value == null || value == record.status) {
                          return;
                        }
                        final saved = await tracker.updateStatus(
                          record.id,
                          value,
                        );
                        if (!context.mounted) {
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              saved
                                  ? 'Статус обновлён: ${value.label}.'
                                  : (tracker.error ??
                                        'Не удалось сохранить статус.'),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(ColorScheme scheme, ApplicationStatus status) {
    return switch (status) {
      ApplicationStatus.planned => scheme.secondary,
      ApplicationStatus.submitted => scheme.primary,
      ApplicationStatus.inReview => scheme.tertiary,
      ApplicationStatus.needsDocuments => scheme.error,
      ApplicationStatus.approved => scheme.primary,
      ApplicationStatus.rejected => scheme.error,
      ApplicationStatus.closed => scheme.onSurfaceVariant,
    };
  }

  Future<void> _handleAction(
    BuildContext context,
    ApplicationTracker tracker,
    ApplicationRecord record,
    String action,
  ) async {
    switch (action) {
      case 'expected':
        await _pickExpectedDate(context, tracker, record);
        return;
      case 'clear_expected':
        await tracker.updateExpectedAt(record.id, null);
        return;
      case 'note':
        await _editNote(context, tracker, record);
        return;
      case 'measure':
        await AppNavigator.openMeasure(
          context,
          measureCode: record.measureCode,
        );
        return;
      case 'delete':
        await _confirmDelete(context, tracker, record);
        return;
    }
  }

  Future<void> _pickExpectedDate(
    BuildContext context,
    ApplicationTracker tracker,
    ApplicationRecord record,
  ) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: record.expectedAt ?? addDays(now, 30),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      helpText: 'Ожидаемый ответ',
    );
    if (picked != null) {
      final saved = await tracker.updateExpectedAt(record.id, picked);
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved
                ? 'Срок ответа сохранён.'
                : (tracker.error ?? 'Не удалось сохранить срок.'),
          ),
        ),
      );
    }
  }

  Future<void> _editNote(
    BuildContext context,
    ApplicationTracker tracker,
    ApplicationRecord record,
  ) async {
    final controller = TextEditingController(text: record.note);
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Заметка к заявлению'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          maxLength: 500,
          decoration: const InputDecoration(
            hintText: 'Например: записался на приём, нужна копия паспорта.',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    if (note != null) {
      await tracker.updateNote(record.id, note);
    }
    controller.dispose();
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ApplicationTracker tracker,
    ApplicationRecord record,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить заявление?'),
        content: Text(
          'Запись «${record.measureTitle}» и её заметки будут удалены с устройства.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await tracker.remove(record.id);
    }
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.icon, required this.label, this.color});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: (color ?? scheme.onSurfaceVariant).withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color ?? scheme.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color ?? scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _MutedMessage extends StatelessWidget {
  const _MutedMessage(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onClose});

  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: scheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close),
            tooltip: 'Скрыть',
          ),
        ],
      ),
    );
  }
}
