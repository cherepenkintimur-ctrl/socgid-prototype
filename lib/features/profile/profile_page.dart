import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../app/session_context.dart';
import '../../core/formatters.dart';
import '../../data/models/enums.dart';
import '../../data/models/selection_history.dart';
import '../../data/models/user_profile.dart';
import '../../domain/profile_service.dart';
import '../../domain/rules/selection_request.dart';
import '../../widgets/layout.dart';
import '../../widgets/section_header.dart';

/// Профиль для персонализации подбора. Данные хранятся только на устройстве.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final TextEditingController _nameController = TextEditingController();

  int? _childrenCount;
  AgeGroup? _ageGroup;
  BeneficiaryCategory? _beneficiaryCategory;
  String? _territoryCode;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<ProfileService>().profile;
    _nameController.text = profile.name;
    _childrenCount = profile.childrenCount;
    _ageGroup = profile.ageGroup;
    _beneficiaryCategory = profile.beneficiaryCategory;
    _territoryCode = profile.territoryCode;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final profileService = context.watch<ProfileService>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final municipal =
        session.seed.territories
            .where((item) => item.level == TerritoryLevel.municipal)
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));
    final selectedTerritory =
        _territoryCode ??
        (municipal.any((item) => item.code == session.territoryCode)
            ? session.territoryCode
            : (municipal.isEmpty ? null : municipal.first.code));

    return Scaffold(
      appBar: AppBar(title: const Text('Мой профиль')),
      body: PageScrollView(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.person_outline, color: scheme.onSecondaryContainer),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Профиль нужен только для подсказок в подборе мер. '
                    'Он хранится на устройстве, не отправляется и не синхронизируется. '
                    'Не указывайте ФИО, СНИЛС и номер документов.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (profileService.error != null) ...[
            const Gap(12),
            _ErrorBanner(
              message: profileService.error!,
              onClose: profileService.clearError,
            ),
          ],
          const Gap(20),
          const SectionHeader(
            title: 'Обращение',
            subtitle: 'Необязательное поле — как к вам обращаться на главной.',
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 40,
                decoration: const InputDecoration(
                  labelText: 'Имя или обращение',
                  hintText: 'Например, Анна',
                  helperText: 'Только имя. Не вводите фамилию и другие данные.',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ),
          const Gap(20),
          const SectionHeader(
            title: 'Ответы для подбора',
            subtitle: 'Эти ответы будут подставлены в вопросы подбора. Их можно изменить.',
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _QuestionHeader(
                    title: 'Сколько детей до 18 лет?',
                    onClear: _childrenCount == null
                        ? null
                        : () => setState(() => _childrenCount = null),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var value = 0; value <= 4; value++)
                        ChoiceChip(
                          label: Text(value == 4 ? '4 и более' : '$value'),
                          selected: _childrenCount == value,
                          onSelected: (_) =>
                              setState(() => _childrenCount = value),
                        ),
                    ],
                  ),
                  const Gap(18),
                  _QuestionHeader(
                    title: 'Возрастная группа',
                    onClear: _ageGroup == null
                        ? null
                        : () => setState(() => _ageGroup = null),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final group in AgeGroup.values)
                        ChoiceChip(
                          label: Text(group.label),
                          selected: _ageGroup == group,
                          onSelected: (_) => setState(() => _ageGroup = group),
                        ),
                    ],
                  ),
                  const Gap(18),
                  _QuestionHeader(
                    title: 'Льготная категория',
                    onClear: _beneficiaryCategory == null
                        ? null
                        : () => setState(() => _beneficiaryCategory = null),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final category in BeneficiaryCategory.values)
                        ChoiceChip(
                          label: Text(category.label),
                          selected: _beneficiaryCategory == category,
                          onSelected: (_) =>
                              setState(() => _beneficiaryCategory = category),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Gap(20),
          const SectionHeader(
            title: 'Территория',
            subtitle: 'Влияет на меры и организации в справочнике.',
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: selectedTerritory,
                  hint: const Text('Выберите территорию'),
                  items: [
                    for (final territory in municipal)
                      DropdownMenuItem(
                        value: territory.code,
                        child: Text(territory.name),
                      ),
                  ],
                  onChanged: (value) => setState(() => _territoryCode = value),
                ),
              ),
            ),
          ),
          const Gap(22),
          const SectionHeader(
            title: 'Избранные меры',
            subtitle: 'Меры, отмеченные звёздочкой. Доступны без поиска.',
          ),
          Card(
            child: profileService.profile.favoriteMeasureCodes.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Пока пусто. Откройте меру и нажмите «В избранное».',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (final code
                          in profileService.profile.favoriteMeasureCodes)
                        ListTile(
                          leading: const Icon(Icons.star_outline),
                          title: Text(
                            session.seed.measureByCode[code]?.title ??
                                'Мера $code',
                          ),
                          subtitle: session.seed.measureByCode[code] == null
                              ? const Text('Нет в текущем наборе данных')
                              : null,
                          trailing: IconButton(
                            tooltip: 'Убрать из избранного',
                            onPressed: () => _toggleFavorite(code),
                            icon: const Icon(Icons.close),
                          ),
                          onTap: session.seed.measureByCode[code] == null
                              ? null
                              : () => AppNavigator.openMeasure(
                                  context,
                                  measureCode: code,
                                ),
                        ),
                    ],
                  ),
          ),
          const Gap(20),
          const SectionHeader(
            title: 'История подборов',
            subtitle: 'Последние результаты. Хранятся только на устройстве.',
          ),
          Card(
            child: profileService.profile.selectionHistory.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'История пуста. Результат подбора сохраняется кнопкой '
                      '«Сохранить ответы в профиль» на экране результата.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (final entry
                          in profileService.profile.selectionHistory)
                        ListTile(
                          leading: const Icon(Icons.history),
                          title: Text(entry.situationTitle),
                          subtitle: Text(
                            [
                              formatDate(entry.createdAt.toLocal()),
                              'подходит: ${entry.eligibleCount}',
                              'уточнить: ${entry.needsCheckCount}',
                              if (entry.answersSummary.isNotEmpty)
                                entry.answersSummary,
                            ].join(' · '),
                          ),
                          trailing: IconButton(
                            tooltip: 'Повторить подбор',
                            onPressed:
                                session.seed.situationByCode[entry
                                        .situationCode] ==
                                    null
                                ? null
                                : () => _repeatSelection(entry, session),
                            icon: const Icon(Icons.refresh),
                          ),
                        ),
                      const Divider(height: 1),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: _confirmClearHistory,
                          icon: const Icon(
                            Icons.delete_sweep_outlined,
                            size: 18,
                          ),
                          label: const Text('Очистить историю'),
                        ),
                      ),
                    ],
                  ),
          ),
          const Gap(22),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Сохраняем…' : 'Сохранить профиль'),
          ),
          const Gap(8),
          OutlinedButton.icon(
            onPressed: _saving ? null : _confirmClear,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Удалить профиль'),
          ),
          const Gap(16),
          Text(
            'Профиль хранится в файле profile.json в защищённом каталоге '
            'приложения. Его можно удалить в любой момент. При удалении '
            'подбор продолжит работать без подсказок.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final service = context.read<ProfileService>();
    final session = context.read<SessionContext>();
    final current = service.profile;
    setState(() => _saving = true);
    final saved = await service.save(
      UserProfile(
        name: _nameController.text,
        childrenCount: _childrenCount,
        ageGroup: _ageGroup,
        beneficiaryCategory: _beneficiaryCategory,
        territoryCode: _territoryCode,
        favoriteMeasureCodes: current.favoriteMeasureCodes,
        selectionHistory: current.selectionHistory,
      ),
    );
    if (!mounted) {
      return;
    }
    setState(() => _saving = false);
    if (saved) {
      final territory = _territoryCode;
      if (territory != null) {
        session.setTerritory(territory);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Профиль сохранён на устройстве.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(service.error ?? 'Не удалось сохранить профиль.'),
        ),
      );
    }
  }

  Future<void> _toggleFavorite(String code) async {
    final service = context.read<ProfileService>();
    final removed = service.profile.isFavorite(code);
    final saved = await service.toggleFavorite(code);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? (removed
                    ? 'Мера убрана из избранного.'
                    : 'Мера добавлена в избранное.')
              : (service.error ?? 'Не удалось сохранить избранное.'),
        ),
      ),
    );
  }

  void _repeatSelection(SelectionHistoryEntry entry, SessionContext session) {
    AppNavigator.openSelection(
      context,
      SelectionRequest(
        situationCode: entry.situationCode,
        territoryCode: session.territoryCode,
      ),
    );
  }

  Future<void> _confirmClearHistory() async {
    final service = context.read<ProfileService>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Очистить историю подборов?'),
        content: const Text(
          'Снимки результатов будут удалены с устройства. '
          'Ответы профиля и избранные меры останутся.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Очистить'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    final cleared = await service.clearHistory();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          cleared
              ? 'История подборов очищена.'
              : (service.error ?? 'Не удалось очистить историю.'),
        ),
      ),
    );
  }

  Future<void> _confirmClear() async {
    final service = context.read<ProfileService>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить профиль?'),
        content: const Text(
          'Ответы и обращение будут удалены с устройства. '
          'Это не затронет заявления и напоминания.',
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
    if (confirmed != true || !mounted) {
      return;
    }
    final cleared = await service.clear();
    if (!mounted) {
      return;
    }
    setState(() {
      _nameController.clear();
      _childrenCount = null;
      _ageGroup = null;
      _beneficiaryCategory = null;
      _territoryCode = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          cleared
              ? 'Профиль удалён.'
              : (service.error ?? 'Не удалось удалить профиль.'),
        ),
      ),
    );
  }
}

class _QuestionHeader extends StatelessWidget {
  const _QuestionHeader({required this.title, this.onClear});

  final String title;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleSmall),
          ),
          if (onClear != null)
            TextButton(onPressed: onClear, child: const Text('Сбросить')),
        ],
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
