import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/session_context.dart';
import '../../core/formatters.dart';
import '../../data/repositories/seed_override_store.dart';
import '../../data/seed_loader.dart';
import '../../data/seed_validator.dart';
import '../../domain/seed_import_service.dart';
import '../../widgets/layout.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

/// Импорт обновлённого JSON-набора данных с локальной проверкой.
class SeedImportPage extends StatefulWidget {
  const SeedImportPage({super.key});

  @override
  State<SeedImportPage> createState() => _SeedImportPageState();
}

class _SeedImportPageState extends State<SeedImportPage> {
  final TextEditingController _controller = TextEditingController();

  late final SeedImportService _service;
  SeedImportResult? _result;
  StoredSeedOverride? _stored;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _service = context.read<SeedImportService>();
    _loadStored();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadStored() async {
    final stored = await _service.loadStoredInfo();
    if (!mounted) {
      return;
    }
    setState(() => _stored = stored);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final report = _result?.report;

    return Scaffold(
      appBar: AppBar(title: const Text('Обновление данных')),
      body: PageScrollView(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.system_update_alt,
                  color: scheme.onTertiaryContainer,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Обновление справочника без переустановки. Вставьте JSON '
                    'в формате seed СоцГида. Набор проверяется теми же правилами, '
                    'что и встроенный, и сохраняется только на устройстве. '
                    'Проверка структуры не подтверждает достоверность сведений: '
                    'используйте только проверенные файлы.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onTertiaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Gap(16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.dataset_outlined),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Текущий набор',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      StatusBadge(
                        label: session.seed.meta.isDraftSeed
                            ? 'Учебный'
                            : 'Проверенный',
                        icon: Icons.verified_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Мер: ${session.seed.measures.length} · '
                    'документов: ${session.seed.documents.length} · '
                    'организаций: ${session.seed.authorities.length}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (_stored != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.save_outlined,
                            size: 18,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _stored!.savedAt == null
                                  ? 'Сохранён пользовательский набор.'
                                  : 'Сохранён пользовательский набор '
                                        '${formatDate(_stored!.savedAt)}.',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const Gap(20),
          const SectionHeader(
            title: 'JSON набора',
            subtitle: 'Вставьте содержимое файла целиком.',
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _controller,
                    minLines: 8,
                    maxLines: 14,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                    decoration: const InputDecoration(
                      hintText: '{ "_meta": { ... }, "measures": [ ... ] }',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _paste,
                        icon: const Icon(Icons.content_paste),
                        label: const Text('Вставить из буфера'),
                      ),
                      FilledButton.icon(
                        onPressed: _busy ? null : _import,
                        icon: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.fact_check_outlined),
                        label: Text(
                          _busy ? 'Проверяем…' : 'Проверить и применить',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_result != null) ...[
            const Gap(16),
            _ResultCard(result: _result!),
          ],
          if (report != null) ...[const Gap(16), _ReportCard(report: report)],
          const Gap(20),
          const SectionHeader(title: 'Вернуться к встроенному набору'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Сброс удалит пользовательский JSON и заново загрузит '
                    'проверенный набор из APK. Заявления, напоминания и профиль '
                    'не затрагиваются.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _reset,
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Сбросить к встроенному'),
                  ),
                ],
              ),
            ),
          ),
          const Gap(16),
          Text(
            'Формат: `_meta.version`, `territories`, `categories`, `situations`, '
            '`documents`, при необходимости `authorities`, `measures`. '
            'Максимальный размер файла ограничен только памятью устройства.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (!mounted || text == null || text.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('В буфере нет текста для импорта.')),
        );
      }
      return;
    }
    _controller.text = text;
    setState(() => _result = null);
  }

  Future<void> _import() async {
    setState(() {
      _busy = true;
      _result = null;
    });
    final result = await _service.importFromText(_controller.text);
    if (!mounted) {
      return;
    }
    if (result.success && result.seed != null) {
      context.read<SessionContext>().replaceSeed(result.seed!);
    }
    setState(() {
      _busy = false;
      _result = result;
    });
    await _loadStored();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(result.message)));
  }

  Future<void> _reset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Сбросить набор данных?'),
        content: const Text(
          'Пользовательский набор будет удалён. Приложение вернётся '
          'к встроенному проверенному набору.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Сбросить'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _busy = true);
    final cleared = await _service.reset();
    if (!cleared) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Не удалось удалить пользовательский набор.'),
          ),
        );
      }
      return;
    }
    try {
      final seed = await const SeedLoader().loadValidated();
      if (!mounted) {
        return;
      }
      context.read<SessionContext>().replaceSeed(seed);
      _controller.clear();
      setState(() {
        _busy = false;
        _result = null;
        _stored = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Загружен встроенный набор данных.')),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось загрузить встроенный набор: $error'),
        ),
      );
    }
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});

  final SeedImportResult result;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = result.success ? scheme.primary : scheme.error;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            result.success ? Icons.check_circle_outline : Icons.error_outline,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              result.message,
              style: theme.textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report});

  final SeedValidationReport report;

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
              children: [
                const Icon(Icons.fact_check_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Отчёт проверки',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                StatusBadge(
                  label: report.hasErrors ? 'Ошибки' : 'OK',
                  color: report.hasErrors ? scheme.error : scheme.primary,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Мер: ${report.stats['measures'] ?? 0} · '
              'документов: ${report.stats['documents'] ?? 0} · '
              'ситуаций: ${report.stats['situations'] ?? 0} · '
              'организаций: ${report.stats['authorities'] ?? 0}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (report.errors.isNotEmpty) ...[
              const SizedBox(height: 10),
              _IssueList(
                title: 'Ошибки (${report.errors.length})',
                items: report.errors,
                color: scheme.error,
              ),
            ],
            if (report.warnings.isNotEmpty) ...[
              const SizedBox(height: 10),
              _IssueList(
                title: 'Предупреждения (${report.warnings.length})',
                items: report.warnings,
                color: scheme.tertiary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _IssueList extends StatelessWidget {
  const _IssueList({
    required this.title,
    required this.items,
    required this.color,
  });

  final String title;
  final List<String> items;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.labelLarge?.copyWith(color: color)),
        const SizedBox(height: 4),
        for (final item in items.take(30))
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text(
              '• $item',
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        if (items.length > 30)
          Text(
            '…и ещё ${items.length - 30}',
            style: theme.textTheme.bodySmall?.copyWith(color: color),
          ),
      ],
    );
  }
}
