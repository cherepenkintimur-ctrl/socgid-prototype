import 'package:material_ui/material_ui.dart';

import '../data/models/seed_meta.dart';

class ContactBlock extends StatelessWidget {
  const ContactBlock({super.key, required this.contacts});

  final SeedContacts contacts;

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
                Icon(Icons.support_agent, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    contacts.name,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _ContactRow(
              icon: Icons.phone_outlined,
              label: 'Телефон',
              value: contacts.phone,
            ),
            _ContactRow(
              icon: Icons.location_on_outlined,
              label: 'Адрес',
              value: contacts.address,
            ),
            _ContactRow(
              icon: Icons.schedule_outlined,
              label: 'Режим работы',
              value: contacts.mode,
            ),
            if (contacts.hasUnconfirmedValues) ...[
              const SizedBox(height: 8),
              Text(
                'Контакты уточняются. Перед обращением проверьте данные на официальном сайте.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
