import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../core/formatters.dart';
import '../../data/models/reminder.dart';
import '../../domain/reminder_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/layout.dart';
import '../../widgets/section_header.dart';

/// Локальные напоминания о сроках. Работают без интернета и push-уведомлений.
class RemindersPage extends StatelessWidget {
  const RemindersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final service = context.watch<ReminderService>();
    final today = DateTime.now();
    final pending = service.pending;
    final overdue = pending.where((item) => item.isOverdue(today)).toList();
    final todayItems = pending.where((item) => item.isToday(today)).toList();
    final week = pending.where((item) {
      final days = item.daysLeft(today);
      return days > 0 && days <= 7;
    }).toList();
    final later = pending.where((item) {
      final days = item.daysLeft(today);
      return days > 7;
    }).toList();
    final completed = service.completed;

    return Scaffold(
      appBar: AppBar(title: const Text('Напоминания')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, service),
        icon: const Icon(Icons.add_alert_outlined),
        label: const Text('Напомнить'),
      ),
      body: PageScrollView(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.notifications_none,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Напоминания показываются при открытии приложения. '
                    'Push-уведомлений нет: приложение работает офлайн '
                    'и не отправляет данные.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (service.error != null) ...[
            const Gap(12),
            _ErrorBanner(message: service.error!, onClose: service.clearError),
          ],
          const Gap(16),
          if (service.loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (pending.isEmpty && completed.isEmpty)
            EmptyState(
              title: 'Напоминаний пока нет',
              message:
                  'Добавьте напоминание о визите, сроке ответа или '
                  'подаче документов. Его можно создать и из карточки меры.',
              icon: Icons.notifications_none,
              action: FilledButton.icon(
                onPressed: () => _openEditor(context, service),
                icon: const Icon(Icons.add),
                label: const Text('Добавить напоминание'),
              ),
            )
          else ...[
            if (overdue.isNotEmpty) ...[
              const SectionHeader(
                title: 'Просрочено',
                subtitle: 'Срок уже прошёл — проверьте, всё ли сделано.',
              ),
              for (final reminder in overdue) ...[
                _ReminderCard(reminder: reminder, today: today),
                const Gap(10),
              ],
              const Gap(10),
            ],
            if (todayItems.isNotEmpty) ...[
              const SectionHeader(
                title: 'Сегодня',
                subtitle: 'Срок наступает сегодня.',
              ),
              for (final reminder in todayItems) ...[
                _ReminderCard(reminder: reminder, today: today),
                const Gap(10),
              ],
              const Gap(10),
            ],
            if (week.isNotEmpty) ...[
              const SectionHeader(
                title: 'Ближайшие 7 дней',
                subtitle: 'Можно подготовиться заранее.',
              ),
              for (final reminder in week) ...[
                _ReminderCard(reminder: reminder, today: today),
                const Gap(10),
              ],
              const Gap(10),
            ],
            if (later.isNotEmpty) ...[
              const SectionHeader(title: 'Позже'),
              for (final reminder in later) ...[
                _ReminderCard(reminder: reminder, today: today),
                const Gap(10),
              ],
              const Gap(10),
            ],
            if (pending.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Активных напоминаний нет. Все сроки отмечены выполненными.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ),
            if (completed.isNotEmpty) ...[
              const Gap(10),
              Card(
                child: ExpansionTile(
                  leading: const Icon(Icons.task_alt),
                  title: Text('Выполненные (${completed.length})'),
                  children: [
                    for (final reminder in completed)
                      ListTile(
                        leading: const Icon(Icons.check_circle_outline),
                        title: Text(
                          reminder.title,
                          style: const TextStyle(
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                        subtitle: Text(
                          reminder.doneAt == null
                              ? formatDate(reminder.dueDate)
                              : 'Выполнено ${formatDate(reminder.doneAt)}',
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.undo),
                          tooltip: 'Вернуть в работу',
                          onPressed: () => service.toggleDone(reminder.id),
                        ),
                      ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => service.clearCompleted(),
                      icon: const Icon(Icons.delete_sweep_outlined),
                      label: const Text('Очистить выполненные'),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ],
          ],
          const Gap(72),
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({required this.reminder, required this.today});

  final Reminder reminder;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final service = context.read<ReminderService>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final overdue = reminder.isOverdue(today);
    final accent = overdue
        ? scheme.error
        : reminder.isToday(today)
        ? scheme.tertiary
        : scheme.primary;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: overdue ? scheme.error : scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  onPressed: () => service.toggleDone(reminder.id),
                  icon: Icon(Icons.radio_button_unchecked, color: accent),
                  tooltip: 'Отметить выполненным',
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reminder.title,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _dueLabel(reminder, today),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Действия',
                  onSelected: (value) =>
                      _handleAction(context, service, reminder, value),
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('Изменить')),
                    PopupMenuItem(
                      value: 'snooze_1',
                      child: Text('Отложить на 1 день'),
                    ),
                    PopupMenuItem(
                      value: 'snooze_7',
                      child: Text('Отложить на 7 дней'),
                    ),
                    PopupMenuItem(value: 'delete', child: Text('Удалить')),
                  ],
                ),
              ],
            ),
            if (reminder.note.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  reminder.note,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _SmallChip(
                    icon: Icons.label_outline,
                    label: reminder.kindLabel,
                  ),
                  _SmallChip(
                    icon: Icons.event_outlined,
                    label: formatDate(reminder.dueDate),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _dueLabel(Reminder reminder, DateTime today) {
    final days = reminder.daysLeft(today);
    if (days < 0) {
      return 'Просрочено на ${pluralize(-days, 'день', 'дня', 'дней')}';
    }
    if (days == 0) {
      return 'Сегодня';
    }
    if (days == 1) {
      return 'Завтра';
    }
    return 'Через ${pluralize(days, 'день', 'дня', 'дней')}';
  }

  Future<void> _handleAction(
    BuildContext context,
    ReminderService service,
    Reminder reminder,
    String action,
  ) async {
    switch (action) {
      case 'edit':
        await _editReminder(context, service, reminder);
        return;
      case 'snooze_1':
        await service.snooze(reminder.id, 1);
        return;
      case 'snooze_7':
        await service.snooze(reminder.id, 7);
        return;
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Удалить напоминание?'),
            content: Text('«${reminder.title}» будет удалено с устройства.'),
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
          await service.remove(reminder.id);
        }
        return;
    }
  }
}

class _SmallChip extends StatelessWidget {
  const _SmallChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: scheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _ReminderDraft {
  const _ReminderDraft({
    required this.title,
    required this.note,
    required this.dueDate,
  });

  final String title;
  final String note;
  final DateTime dueDate;
}

Future<void> _openEditor(
  BuildContext context,
  ReminderService service, {
  Reminder? existing,
}) async {
  final draft = await showDialog<_ReminderDraft>(
    context: context,
    builder: (context) => _ReminderEditor(existing: existing),
  );
  if (draft == null) {
    return;
  }
  if (existing == null) {
    await service.create(
      title: draft.title,
      note: draft.note,
      dueDate: draft.dueDate,
    );
  } else {
    await service.update(
      existing.id,
      title: draft.title,
      note: draft.note,
      dueDate: draft.dueDate,
    );
  }
}

Future<void> _editReminder(
  BuildContext context,
  ReminderService service,
  Reminder reminder,
) {
  return _openEditor(context, service, existing: reminder);
}

class _ReminderEditor extends StatefulWidget {
  const _ReminderEditor({this.existing});

  final Reminder? existing;

  @override
  State<_ReminderEditor> createState() => _ReminderEditorState();
}

class _ReminderEditorState extends State<_ReminderEditor> {
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  late DateTime _dueDate;
  String? _error;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(
      text: widget.existing?.title ?? '',
    );
    _noteController = TextEditingController(text: widget.existing?.note ?? '');
    _dueDate = widget.existing?.dueDate ?? addDays(DateTime.now(), 3);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.existing == null ? 'Новое напоминание' : 'Изменить напоминание',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _titleController,
              autofocus: true,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'О чём напомнить',
                hintText: 'Например: позвонить в КСЗН',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              maxLines: 3,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Заметка (необязательно)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.event_outlined),
              label: Text('Дата: ${formatDate(_dueDate)}'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Сохранить')),
      ],
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      helpText: 'Дата напоминания',
    );
    if (picked != null) {
      setState(() => _dueDate = dateOnly(picked));
    }
  }

  void _submit() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Укажите, о чём напомнить.');
      return;
    }
    Navigator.of(context).pop(
      _ReminderDraft(
        title: title,
        note: _noteController.text.trim(),
        dueDate: _dueDate,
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
