import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../app/session_context.dart';
import '../../data/models/enums.dart';
import '../../data/models/selection_history.dart';
import '../../data/models/situation.dart';
import '../../data/models/user_profile.dart';
import '../../domain/evaluation.dart';
import '../../domain/profile_service.dart';
import '../../domain/rules/profile.dart';
import '../../domain/rules/rule_engine.dart';
import '../../domain/rules/selection_request.dart';
import '../../domain/rules/tri_state.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/layout.dart';
import '../../widgets/status_badge.dart';

/// Пошаговый подбор мер. Ответы живут только в состоянии этого экрана.
class SelectionPage extends StatefulWidget {
  const SelectionPage({super.key, required this.request});

  final SelectionRequest request;

  @override
  State<SelectionPage> createState() => _SelectionPageState();
}

class _SelectionPageState extends State<SelectionPage> {
  /// Вопросы строятся только по тем условиям, которые есть в правилах
  /// отобранных мер. Так пользователь не отвечает на лишние вопросы.
  late final List<RuleField> _questions;
  final Map<RuleField, Object?> _answers = {};
  int _step = 0;
  bool _prefilledFromProfile = false;

  int get _questionCount => _questions.length;

  @override
  void initState() {
    super.initState();
    final session = context.read<SessionContext>();
    final fields = <RuleField>{};
    for (final item in session.catalog.situationMeasures(
      widget.request.situationCode,
      session.territoryCode,
    )) {
      for (final group in item.measure.ruleGroups) {
        for (final rule in group.rules) {
          fields.add(rule.field);
        }
      }
    }
    _questions = fields.toList()
      ..sort((first, second) => first.index.compareTo(second.index));

    final profile = context.read<ProfileService>().profile;
    _answers[RuleField.childrenCount] = profile.childrenCount;
    _answers[RuleField.ageGroup] = profile.ageGroup;
    _answers[RuleField.beneficiaryCategory] = profile.beneficiaryCategory;
    _prefilledFromProfile = profile.hasAnswers;
  }

  SelectionProfile get _profile => SelectionProfile(
    childrenCount: _answers[RuleField.childrenCount] as int?,
    ageGroup: _answers[RuleField.ageGroup] as AgeGroup?,
    beneficiaryCategory:
        _answers[RuleField.beneficiaryCategory] as BeneficiaryCategory?,
    incomeBelowMinimum: _answers[RuleField.incomeBelowMinimum] as bool?,
    childHasDisabilityOrHiv:
        _answers[RuleField.childHasDisabilityOrHiv] as bool?,
    newbornUnder6Months: _answers[RuleField.newbornUnder6Months] as bool?,
    difficultLifeSituation: _answers[RuleField.difficultLifeSituation] as bool?,
    housingCostsExceedLimit:
        _answers[RuleField.housingCostsExceedLimit] as bool?,
    burialGroundExists: _answers[RuleField.burialGroundExists] as bool?,
    burialApplicant: _answers[RuleField.burialApplicant] as bool?,
    specialMerit: _answers[RuleField.specialMerit] as bool?,
  );

  void _setAnswer(RuleField field, Object? value) {
    setState(() => _answers[field] = value);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final situation =
        session.seed.situationByCode[widget.request.situationCode];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _step < _questionCount ? 'Подбор мер' : 'Результат подбора',
        ),
      ),
      body: situation == null
          ? PageScrollView(
              children: [
                EmptyState(
                  title: 'Ситуация не найдена',
                  message:
                      'Вернитесь на главную и выберите жизненную ситуацию.',
                  icon: Icons.explore_off_outlined,
                  action: FilledButton(
                    onPressed: () =>
                        Navigator.of(context)
                            .popUntil((route) => route.isFirst),
                    child: const Text('На главную'),
                  ),
                ),
              ],
            )
          : _step < _questionCount
          ? _buildQuestion(context, session, situation)
          : _buildResults(context, session, situation),
    );
  }

  Widget _buildQuestion(
    BuildContext context,
    SessionContext session,
    LifeSituation situation,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return PageScrollView(
      children: [
        _SituationBanner(situation: situation),
        const Gap(16),
        Row(
          children: [
            Expanded(
              child: Text(
                'Шаг ${_step + 1} из $_questionCount',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              _prefilledFromProfile ? 'Из профиля' : 'Без отправки',
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_questionCount > 0)
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (_step + 1) / _questionCount,
              minHeight: 8,
            ),
          ),
        if (_prefilledFromProfile) ...[
          const Gap(12),
          _NoticeBanner(
            icon: Icons.person_outline,
            color: scheme.primary,
            text:
                'Ответы подставлены из локального профиля. '
                'Проверьте их и измените, если нужно.',
          ),
        ],
        const Gap(16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: _buildQuestionBody(_questions[_step]),
          ),
        ),
        const Gap(12),
        Text(
          'Если не уверены в ответе, выберите «Не знаю». Тогда мера попадёт '
          'в раздел «Нужно уточнить», а не будет отброшена.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const Gap(20),
        Row(
          children: [
            if (_step > 0)
              OutlinedButton.icon(
                onPressed: () => setState(() => _step -= 1),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Назад'),
              )
            else
              const SizedBox.shrink(),
            const Spacer(),
            FilledButton.icon(
              onPressed: _nextStep,
              icon: const Icon(Icons.arrow_forward),
              label: Text(_step == _questionCount - 1 ? 'Показать' : 'Далее'),
            ),
          ],
        ),
        const Gap(8),
        Center(
          child: TextButton(
            onPressed: _skipQuestion,
            child: const Text('Не знаю'),
          ),
        ),
        const Gap(12),
        Text(
          'Ответы не отправляются и не передаются. Если сохранить их '
          'в профиль, они останутся только на этом устройстве.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        const Gap(8),
        Center(
          child: Text(
            'Территория: ${session.catalog.territoryPolicy.labelFor(session.territoryCode)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionBody(RuleField field) {
    switch (field) {
      case RuleField.childrenCount:
        return _ChildrenQuestion(
          selected: _answers[field] as int?,
          onSelected: (value) => _setAnswer(field, value),
        );
      case RuleField.ageGroup:
        return _AgeQuestion(
          selected: _answers[field] as AgeGroup?,
          onSelected: (value) => _setAnswer(field, value),
        );
      case RuleField.beneficiaryCategory:
        return _CategoryQuestion(
          selected: _answers[field] as BeneficiaryCategory?,
          onSelected: (value) => _setAnswer(field, value),
        );
      default:
        return _BooleanQuestion(
          field: field,
          selected: _answers[field] as bool?,
          onSelected: (value) => _setAnswer(field, value),
        );
    }
  }

  void _nextStep() {
    setState(() {
      if (_step < _questionCount) {
        _step += 1;
      }
    });
  }

  void _skipQuestion() {
    if (_questionCount == 0) {
      return;
    }
    setState(() {
      _answers[_questions[_step]] = null;
      if (_step < _questionCount) {
        _step += 1;
      }
    });
  }

  Future<void> _saveToProfile(
    SessionContext session,
    LifeSituation situation,
    List<MeasureEvaluation> eligible,
    List<MeasureEvaluation> needsCheck,
  ) async {
    final service = context.read<ProfileService>();
    final current = service.profile;
    final now = DateTime.now().toUtc();
    final childrenCount = _answers[RuleField.childrenCount] as int?;
    final ageGroup = _answers[RuleField.ageGroup] as AgeGroup?;
    final beneficiaryCategory =
        _answers[RuleField.beneficiaryCategory] as BeneficiaryCategory?;
    final entry = SelectionHistoryEntry(
      id: 'sel_${now.microsecondsSinceEpoch}',
      createdAt: now,
      situationCode: situation.code,
      situationTitle: situation.title,
      eligibleCodes: [for (final item in eligible) item.measure.code],
      needsCheckCodes: [for (final item in needsCheck) item.measure.code],
      childrenCount: childrenCount,
      ageGroup: ageGroup,
      beneficiaryCategory: beneficiaryCategory,
    );
    final history = [entry, ...current.selectionHistory];
    final saved = await service.save(
      UserProfile(
        name: current.name,
        childrenCount: childrenCount ?? current.childrenCount,
        ageGroup: ageGroup ?? current.ageGroup,
        beneficiaryCategory: beneficiaryCategory ?? current.beneficiaryCategory,
        territoryCode: session.territoryCode,
        favoriteMeasureCodes: current.favoriteMeasureCodes,
        selectionHistory: history.length > ProfileService.maxHistoryEntries
            ? history.sublist(0, ProfileService.maxHistoryEntries)
            : history,
      ),
    );
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? 'Ответы сохранены, результат добавлен в историю подборов.'
              : (service.error ?? 'Не удалось сохранить ответы.'),
        ),
      ),
    );
  }

  Widget _buildResults(
    BuildContext context,
    SessionContext session,
    LifeSituation situation,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = session.catalog.situationMeasures(
      situation.code,
      session.territoryCode,
    );
    final contextMeasureCode = widget.request.measureCode;
    final contextItem = contextMeasureCode == null
        ? null
        : items
              .where((item) => item.measure.code == contextMeasureCode)
              .firstOrNull;
    final contextMismatch = contextMeasureCode != null && contextItem == null;
    const engine = RuleEngine();

    final evaluations = <MeasureEvaluation>[
      for (final item in items)
        evaluateMeasure(
          measure: item.measure,
          profile: _profile,
          publication: item.publication,
          engine: engine,
        ),
    ];

    int statusOrder(EligibilityStatus status) => switch (status) {
      EligibilityStatus.eligible => 0,
      EligibilityStatus.needsCheck => 1,
      EligibilityStatus.notEligible => 2,
    };

    evaluations.sort((a, b) {
      final aContext = a.measure.code == contextMeasureCode;
      final bContext = b.measure.code == contextMeasureCode;
      if (aContext != bContext) {
        return aContext ? -1 : 1;
      }
      final byStatus = statusOrder(a.status).compareTo(statusOrder(b.status));
      return byStatus != 0
          ? byStatus
          : a.measure.title.compareTo(b.measure.title);
    });

    final eligible = evaluations.where((item) => item.isEligible).toList();
    final needsCheck = evaluations.where((item) => item.needsCheck).toList();
    final notEligible = evaluations
        .where((item) => item.isNotEligible)
        .toList();

    return PageScrollView(
      children: [
        _SituationBanner(situation: situation),
        const Gap(16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Ваши ответы',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() => _step = 0),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Изменить'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final field in _questions)
                      _AnswerChip(
                        icon: field.icon,
                        label: field.answerText(_answers[field]),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => _saveToProfile(
                      session,
                      situation,
                      eligible,
                      needsCheck,
                    ),
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: const Text('Сохранить ответы в профиль'),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (contextMismatch) ...[
          const Gap(12),
          _NoticeBanner(
            icon: Icons.info_outline,
            color: scheme.tertiary,
            text:
                'Мера, из которой вы перешли, не относится к выбранной '
                'ситуации. Подбор показан по ситуации «${situation.title}».',
          ),
        ],
        if (items.isEmpty) ...[
          const Gap(20),
          const EmptyState(
            title: 'Пока нет опубликованных мер',
            message:
                'Для этой ситуации и территории нет проверенных мер. '
                'Посмотрите каталог или выберите другую ситуацию.',
            icon: Icons.inbox_outlined,
          ),
        ] else ...[
          const Gap(20),
          _ResultGroup(
            title: 'Подходит',
            subtitle:
                'Условия выполняются. Перед обращением проверьте документы.',
            color: scheme.primary,
            icon: Icons.check_circle_outline,
            evaluations: eligible,
            contextMeasureCode: contextMeasureCode,
            situationCode: situation.code,
          ),
          const Gap(16),
          _ResultGroup(
            title: 'Нужно уточнить',
            subtitle: 'Не хватает данных или требуется проверка в КСЗН.',
            color: scheme.tertiary,
            icon: Icons.help_outline,
            evaluations: needsCheck,
            contextMeasureCode: contextMeasureCode,
            situationCode: situation.code,
          ),
          const Gap(16),
          _ResultGroup(
            title: 'Не подходит',
            subtitle: 'Хотя бы одно обязательное условие не выполняется.',
            color: scheme.error,
            icon: Icons.cancel_outlined,
            evaluations: notEligible,
            contextMeasureCode: contextMeasureCode,
            situationCode: situation.code,
          ),
        ],
        const Gap(20),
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
                  'Ответы не передаются. Если сохранить их в профиль, '
                  'они останутся только на этом устройстве. '
                  'Результат не является решением о назначении меры. '
                  'Итоговое решение принимает уполномоченный орган.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SituationBanner extends StatelessWidget {
  const _SituationBanner({required this.situation});

  final LifeSituation situation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.explore_outlined, color: scheme.onSecondaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ситуация',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSecondaryContainer,
                  ),
                ),
                Text(
                  situation.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: scheme.onSecondaryContainer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChildrenQuestion extends StatelessWidget {
  const _ChildrenQuestion({required this.selected, required this.onSelected});

  final int? selected;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const options = [
      (0, 'Нет детей'),
      (1, '1 ребёнок'),
      (2, '2 ребёнка'),
      (3, '3 ребёнка'),
      (4, '4 и более'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Сколько детей до 18 лет?', style: theme.textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          'Считайте детей до 18 лет, а также детей до 23 лет, если они '
          'учатся очно. Если не уверены, выберите «Не знаю».',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        for (final option in options)
          _OptionTile(
            label: option.$2,
            selected: selected == option.$1,
            onTap: () => onSelected(option.$1),
          ),
        _OptionTile(
          label: 'Не знаю',
          selected: selected == null,
          onTap: () => onSelected(null),
        ),
      ],
    );
  }
}

class _AgeQuestion extends StatelessWidget {
  const _AgeQuestion({required this.selected, required this.onSelected});

  final AgeGroup? selected;
  final ValueChanged<AgeGroup?> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Сколько вам лет?', style: theme.textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          'Возрастную группу выбирает пользователь. Приложение не вычисляет '
          'её по дате рождения.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        for (final group in AgeGroup.values)
          _OptionTile(
            label: group.label,
            selected: selected == group,
            onTap: () => onSelected(group),
          ),
        _OptionTile(
          label: 'Не знаю',
          selected: selected == null,
          onTap: () => onSelected(null),
        ),
      ],
    );
  }
}

class _CategoryQuestion extends StatelessWidget {
  const _CategoryQuestion({required this.selected, required this.onSelected});

  final BeneficiaryCategory? selected;
  final ValueChanged<BeneficiaryCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Есть льготная категория?', style: theme.textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          'Это категория заявителя, а не тема меры. Если подходящей категории '
          'нет, выберите «Нет льготной категории» или «Не знаю».',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        for (final category in BeneficiaryCategory.values)
          _OptionTile(
            label: category.label,
            selected: selected == category,
            onTap: () => onSelected(category),
          ),
        _OptionTile(
          label: 'Не знаю',
          selected: selected == null,
          onTap: () => onSelected(null),
        ),
      ],
    );
  }
}

class _BooleanQuestion extends StatelessWidget {
  const _BooleanQuestion({
    required this.field,
    required this.selected,
    required this.onSelected,
  });

  final RuleField field;
  final bool? selected;
  final ValueChanged<bool?> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(field.questionTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(
          field.questionHelp,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        _OptionTile(
          label: 'Да',
          selected: selected == true,
          onTap: () => onSelected(true),
        ),
        _OptionTile(
          label: 'Нет',
          selected: selected == false,
          onTap: () => onSelected(false),
        ),
        _OptionTile(
          label: 'Не знаю',
          selected: selected == null,
          onTap: () => onSelected(null),
        ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: selected ? scheme.primaryContainer : scheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? scheme.primary : scheme.outlineVariant,
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                Icon(
                  selected ? Icons.check_circle : Icons.circle_outlined,
                  color: selected ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnswerChip extends StatelessWidget {
  const _AnswerChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(label, style: theme.textTheme.labelMedium),
        ],
      ),
    );
  }
}

class _ResultGroup extends StatelessWidget {
  const _ResultGroup({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.icon,
    required this.evaluations,
    required this.contextMeasureCode,
    required this.situationCode,
  });

  final String title;
  final String subtitle;
  final Color color;
  final IconData icon;
  final List<MeasureEvaluation> evaluations;
  final String? contextMeasureCode;
  final String situationCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
            StatusBadge(label: '${evaluations.length}', color: color),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        if (evaluations.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'В этой группе пока нет мер.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          for (final evaluation in evaluations) ...[
            _EvaluationCard(
              evaluation: evaluation,
              color: color,
              highlighted: evaluation.measure.code == contextMeasureCode,
              situationCode: situationCode,
            ),
            const Gap(10),
          ],
      ],
    );
  }
}

class _EvaluationCard extends StatelessWidget {
  const _EvaluationCard({
    required this.evaluation,
    required this.color,
    required this.highlighted,
    required this.situationCode,
  });

  final MeasureEvaluation evaluation;
  final Color color;
  final bool highlighted;
  final String situationCode;

  @override
  Widget build(BuildContext context) {
    final session = context.read<SessionContext>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final measure = evaluation.measure;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: highlighted ? scheme.primary : scheme.outlineVariant,
          width: highlighted ? 2 : 1,
        ),
      ),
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
                  label: evaluation.status.label,
                  icon: switch (evaluation.status) {
                    EligibilityStatus.eligible => Icons.check_circle_outline,
                    EligibilityStatus.needsCheck => Icons.help_outline,
                    EligibilityStatus.notEligible => Icons.cancel_outlined,
                  },
                  color: color,
                ),
                if (highlighted)
                  StatusBadge(
                    label: 'Вы смотрели',
                    icon: Icons.visibility_outlined,
                    color: scheme.secondary,
                  ),
                if (measure.isTraining)
                  StatusBadge(
                    label: 'Учебный пример',
                    icon: Icons.school_outlined,
                    color: scheme.tertiary,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(measure.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              measure.shortDescription,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (evaluation.notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (final note in evaluation.notes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(note, style: theme.textTheme.bodySmall),
                      ),
                    ],
                  ),
                ),
            ],
            if (evaluation.rules.hasGroups) ...[
              const SizedBox(height: 4),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                leading: const Icon(Icons.rule_outlined, size: 20),
                title: Text(
                  'Почему такой результат',
                  style: theme.textTheme.labelLarge,
                ),
                children: [
                  for (final group in evaluation.rules.groups) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        group.group.operator == RuleOperator.and
                            ? 'Все условия группы:'
                            : 'Любое условие группы:',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final rule in group.rules)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              switch (rule.result) {
                                TriState.yes => Icons.check,
                                TriState.no => Icons.close,
                                TriState.unknown => Icons.question_mark,
                              },
                              size: 16,
                              color: switch (rule.result) {
                                TriState.yes => scheme.primary,
                                TriState.no => scheme.error,
                                TriState.unknown => scheme.tertiary,
                              },
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${rule.rule.description} — ${rule.resultLabel}.',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 4),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => AppNavigator.openMeasure(
                    context,
                    measureCode: measure.code,
                    fromSituationCode: situationCode,
                  ),
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text('Открыть меру'),
                ),
                OutlinedButton.icon(
                  onPressed: () => AppNavigator.openChecklist(context, measure),
                  icon: const Icon(Icons.checklist, size: 18),
                  label: const Text('Чек-лист'),
                ),
                if (evaluation.needsCheck)
                  TextButton.icon(
                    onPressed: () =>
                        AppNavigator.openInfo(context, InfoSection.contacts),
                    icon: const Icon(Icons.support_agent, size: 18),
                    label: const Text('Контакты КСЗН'),
                  ),
              ],
            ),
            if (measure.manualCheckRequired) ...[
              const SizedBox(height: 6),
              Text(
                'Проверка в КСЗН: ${measure.manualCheckNote ?? 'условия уточняются'}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            if (session.seed.meta.isDraftSeed)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Учебный набор: сведения не являются официальными.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.tertiary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

extension _RuleFieldPresentation on RuleField {
  IconData get icon => switch (this) {
    RuleField.childrenCount => Icons.child_care_outlined,
    RuleField.ageGroup => Icons.cake_outlined,
    RuleField.beneficiaryCategory => Icons.badge_outlined,
    RuleField.incomeBelowMinimum => Icons.payments_outlined,
    RuleField.childHasDisabilityOrHiv => Icons.medical_information_outlined,
    RuleField.newbornUnder6Months => Icons.child_friendly_outlined,
    RuleField.difficultLifeSituation => Icons.support_outlined,
    RuleField.housingCostsExceedLimit => Icons.home_outlined,
    RuleField.burialGroundExists => Icons.receipt_long_outlined,
    RuleField.burialApplicant => Icons.person_outline,
    RuleField.specialMerit => Icons.military_tech_outlined,
  };

  String get questionTitle => switch (this) {
    RuleField.childrenCount => 'Сколько детей воспитывается в семье?',
    RuleField.ageGroup => 'Сколько вам лет?',
    RuleField.beneficiaryCategory => 'Есть льготная категория?',
    RuleField.incomeBelowMinimum => 'Доход ниже прожиточного минимума?',
    RuleField.childHasDisabilityOrHiv =>
      'Есть ребёнок с инвалидностью или ВИЧ?',
    RuleField.newbornUnder6Months => 'Ребёнку ещё нет 6 месяцев?',
    RuleField.difficultLifeSituation =>
      'Семья оказалась в трудной жизненной ситуации?',
    RuleField.housingCostsExceedLimit =>
      'Расходы на ЖКУ превышают допустимую долю дохода?',
    RuleField.burialGroundExists => 'Есть основание для пособия на погребение?',
    RuleField.burialApplicant => 'Вы организуете погребение?',
    RuleField.specialMerit => 'Есть особая заслуга по Закону № 8-ОЗ?',
  };

  String get questionHelp => switch (this) {
    RuleField.childrenCount =>
      'Считайте детей до 18 лет, а также детей до 23 лет, если они '
          'учатся очно. Если не уверены, выберите «Не знаю».',
    RuleField.ageGroup =>
      'Возрастную группу выбирает пользователь. Приложение не вычисляет '
          'её по дате рождения.',
    RuleField.beneficiaryCategory =>
      'Это категория заявителя, а не тема меры. Если подходящей категории '
          'нет, выберите «Нет льготной категории» или «Не знаю».',
    RuleField.incomeBelowMinimum =>
      'Сравните среднедушевой доход семьи с прожиточным минимумом в '
          'Кузбассе. Точный расчёт делает КСЗН.',
    RuleField.childHasDisabilityOrHiv =>
      'Ребёнок должен проживать с вами и быть младше 18 лет. Нужны '
          'документы об инвалидности или ВИЧ-инфекции.',
    RuleField.newbornUnder6Months =>
      'Срок обращения за единовременным пособием при рождении — не позднее '
          '6 месяцев со дня рождения.',
    RuleField.difficultLifeSituation =>
      'Например, потеря дохода, жилья или тяжёлая болезнь. Решение принимает '
          'комиссия КСЗН.',
    RuleField.housingCostsExceedLimit =>
      'Учитываются расходы на жилое помещение и коммунальные услуги и '
          'максимально допустимая доля дохода семьи. Точный расчёт — в КСЗН.',
    RuleField.burialGroundExists =>
      'Умерший подлежал обязательному социальному страхованию или получал '
          'пенсию; также учитываются мертворождение и смерть ребёнка в первые '
          '28 дней жизни.',
    RuleField.burialApplicant =>
      'Пособие оформляет гражданин, взявший на себя обязанность осуществить '
          'погребение, или специализированная служба.',
    RuleField.specialMerit =>
      'Герои РФ, СССР и Социалистического Труда, полные кавалеры орденов '
          'Славы и Трудовой Славы, лица с почётными званиями и иные категории '
          'по Закону № 8-ОЗ.',
  };

  String get shortLabel => switch (this) {
    RuleField.childrenCount => 'Дети',
    RuleField.ageGroup => 'Возраст',
    RuleField.beneficiaryCategory => 'Категория',
    RuleField.incomeBelowMinimum => 'Доход',
    RuleField.childHasDisabilityOrHiv => 'Ребёнок с инвалидностью или ВИЧ',
    RuleField.newbornUnder6Months => 'Ребёнку нет 6 месяцев',
    RuleField.difficultLifeSituation => 'Трудная жизненная ситуация',
    RuleField.housingCostsExceedLimit => 'Расходы на ЖКУ',
    RuleField.burialGroundExists => 'Основание для пособия',
    RuleField.burialApplicant => 'Организация погребения',
    RuleField.specialMerit => 'Особые заслуги',
  };

  String answerText(Object? value) {
    if (value == null) {
      return '$shortLabel: не знаю';
    }
    return switch (this) {
      RuleField.childrenCount => 'Дети: ${value == 4 ? '4 и более' : value}',
      RuleField.ageGroup => 'Возраст: ${(value as AgeGroup).label}',
      RuleField.beneficiaryCategory =>
        'Категория: ${(value as BeneficiaryCategory).label}',
      _ => '$shortLabel: ${(value as bool) ? 'да' : 'нет'}',
    };
  }
}
