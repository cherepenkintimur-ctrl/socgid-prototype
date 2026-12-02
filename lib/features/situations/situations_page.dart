import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/router.dart';
import '../../app/session_context.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/layout.dart';
import '../../widgets/section_header.dart';
import '../../widgets/situation_card.dart';

class SituationsPage extends StatelessWidget {
  const SituationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final situations = session.seed.sortedSituations;
    return PageScrollView(
      children: [
        const SectionHeader(
          title: 'Жизненные ситуации',
          subtitle: 'Выберите то, что ближе всего к вашей ситуации.',
        ),
        for (final situation in situations) ...[
          SituationCard(
            situation: situation,
            measuresCount: session.catalog.countForSituation(
              situation.code,
              session.territoryCode,
            ),
            onTap: () => AppNavigator.openSituation(context, situation),
          ),
          const Gap(10),
        ],
        if (situations.isEmpty)
          const EmptyState(
            title: 'Ситуации не найдены',
            message: 'В учебном наборе нет ни одной жизненной ситуации.',
            icon: Icons.explore_off_outlined,
          ),
      ],
    );
  }
}
