import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/session_context.dart';
import '../../core/formatters.dart';
import '../../core/url_opener.dart';
import '../../data/models/authority.dart';
import '../../widgets/layout.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

/// Справочник организаций с координатами и офлайн-схемой расположения.
class AuthoritiesPage extends StatefulWidget {
  const AuthoritiesPage({super.key, this.initialCode});

  final String? initialCode;

  @override
  State<AuthoritiesPage> createState() => _AuthoritiesPageState();
}

class _AuthoritiesPageState extends State<AuthoritiesPage> {
  AuthorityKind? _filter;
  String? _selectedCode;

  @override
  void initState() {
    super.initState();
    _selectedCode = widget.initialCode;
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionContext>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final all = session.seed.sortedAuthorities;
    final kinds = <AuthorityKind>{for (final item in all) item.kind}.toList()
      ..sort((a, b) => a.code.compareTo(b.code));
    final filtered = _filter == null
        ? all
        : all.where((item) => item.kind == _filter).toList();
    Authority? selected;
    for (final item in filtered) {
      if (item.code == _selectedCode) {
        selected = item;
        break;
      }
    }
    selected ??= filtered.isEmpty ? null : filtered.first;
    final selectedAuthority = selected;
    final municipal =
        session.seed.territoryByCode[session.seed.meta.municipality]?.name ??
        session.territory?.name ??
        'Топкинский округ';

    return Scaffold(
      appBar: AppBar(title: const Text('Организации')),
      body: PageScrollView(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.map_outlined, color: scheme.onPrimaryContainer),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Куда обратиться',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$municipal · ${pluralize(all.length, 'организация', 'организации', 'организаций')}. '
                        'Телефоны, адреса и схема расположения доступны офлайн.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (all.isEmpty) ...[
            const Gap(20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'В текущем наборе данных нет справочника организаций. '
                  'Импортируйте обновлённый seed или обратитесь в КСЗН.',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),
          ] else ...[
            const Gap(16),
            _AuthorityMap(
              authorities: filtered,
              selectedCode: selectedAuthority?.code,
              onSelected: (code) => setState(() => _selectedCode = code),
            ),
            if (selectedAuthority != null) ...[
              const Gap(8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedAuthority.shortName,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        selectedAuthority.address,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () => openMapPoint(
                              context,
                              latitude: selectedAuthority.latitude,
                              longitude: selectedAuthority.longitude,
                              label: selectedAuthority.name,
                            ),
                            icon: const Icon(Icons.map_outlined, size: 18),
                            label: const Text('Открыть в картах'),
                          ),
                          if (selectedAuthority.hasPhone)
                            OutlinedButton.icon(
                              onPressed: () =>
                                  openPhone(context, selectedAuthority.phone),
                              icon: const Icon(Icons.call_outlined, size: 18),
                              label: Text(selectedAuthority.phone),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const Gap(16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Все'),
                  selected: _filter == null,
                  onSelected: (_) => setState(() => _filter = null),
                ),
                for (final kind in kinds)
                  ChoiceChip(
                    label: Text(kind.label),
                    selected: _filter == kind,
                    onSelected: (_) => setState(() => _filter = kind),
                  ),
              ],
            ),
            const Gap(16),
            const SectionHeader(
              title: 'Список организаций',
              subtitle: 'Нажмите на карточку, чтобы открыть точку на схеме.',
            ),
            if (filtered.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'В этой категории пока нет организаций.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              )
            else
              for (var index = 0; index < filtered.length; index++) ...[
                _AuthorityCard(
                  authority: filtered[index],
                  number: index + 1,
                  selected: filtered[index].code == selected?.code,
                  onSelect: () =>
                      setState(() => _selectedCode = filtered[index].code),
                ),
                const Gap(10),
              ],
            const Gap(6),
            Text(
              'Схема построена по координатам и показывает взаимное '
              'расположение организаций, а не улицы. Маршрут и вход '
              'уточняйте в картах или по телефону. Сведения об организациях '
              'проверены по официальным сайтам; дата проверки указана в карточке.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AuthorityMap extends StatelessWidget {
  const _AuthorityMap({
    required this.authorities,
    required this.selectedCode,
    required this.onSelected,
  });

  final List<Authority> authorities;
  final String? selectedCode;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.pin_drop_outlined, size: 18, color: scheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Схема расположения',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                Text(
                  'не карта улиц',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 220,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  );
                  final projection = _MapProjection(authorities, size);
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (details) {
                      final code = projection.nearest(
                        details.localPosition,
                        maxDistance: 30,
                      );
                      if (code != null) {
                        onSelected(code);
                      }
                    },
                    child: CustomPaint(
                      size: size,
                      painter: _AuthorityMapPainter(
                        authorities: authorities,
                        projection: projection,
                        selectedCode: selectedCode,
                        background: scheme.surfaceContainerHighest,
                        grid: scheme.outlineVariant,
                        marker: scheme.primary,
                        markerSelected: scheme.tertiary,
                        onMarker: scheme.onPrimary,
                        label: scheme.onSurface,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  Icons.touch_app_outlined,
                  size: 14,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Нажмите на точку, чтобы выбрать организацию',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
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
}

class _AuthorityCard extends StatelessWidget {
  const _AuthorityCard({
    required this.authority,
    required this.number,
    required this.selected,
    required this.onSelect,
  });

  final Authority authority;
  final int number;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onSelect,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? scheme.primary
                          : scheme.surfaceContainerHighest,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$number',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: selected
                            ? scheme.onPrimary
                            : scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          authority.name,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          authority.shortName,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(
                    label: authority.kindLabel,
                    color: scheme.secondary,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _IconLine(icon: Icons.place_outlined, text: authority.address),
              _IconLine(icon: Icons.schedule_outlined, text: authority.hours),
              if (authority.hasPhone)
                _IconLine(icon: Icons.call_outlined, text: authority.phone),
              if (authority.hasEmail)
                _IconLine(icon: Icons.mail_outline, text: authority.email),
              if (authority.hasWebsite)
                _IconLine(icon: Icons.public, text: authority.website),
              const SizedBox(height: 4),
              Text(
                authority.coordinatesNote,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (authority.accessedAt != null)
                Text(
                  'Проверено ${formatDate(authority.accessedAt)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (authority.hasPhone)
                    FilledButton.tonalIcon(
                      onPressed: () => openPhone(context, authority.phone),
                      icon: const Icon(Icons.call_outlined, size: 18),
                      label: const Text('Позвонить'),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => openMapPoint(
                      context,
                      latitude: authority.latitude,
                      longitude: authority.longitude,
                      label: authority.name,
                    ),
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text('В картах'),
                  ),
                  if (authority.hasWebsite)
                    TextButton.icon(
                      onPressed: () =>
                          openExternalUrl(context, authority.website),
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: const Text('Сайт'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  const _IconLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: scheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}

/// Ортографическая проекция координат в прямоугольник схемы.
class _MapProjection {
  _MapProjection(this.authorities, this.size) {
    if (authorities.isEmpty) {
      minLat = 0;
      maxLat = 1;
      minLon = 0;
      maxLon = 1;
      scale = 0;
      offsetX = 0;
      offsetY = 0;
      return;
    }
    var lowLat = authorities.first.latitude;
    var highLat = authorities.first.latitude;
    var lowLon = authorities.first.longitude;
    var highLon = authorities.first.longitude;
    for (final item in authorities) {
      lowLat = math.min(lowLat, item.latitude);
      highLat = math.max(highLat, item.latitude);
      lowLon = math.min(lowLon, item.longitude);
      highLon = math.max(highLon, item.longitude);
    }
    final latSpan = math.max(highLat - lowLat, 0.002);
    final lonSpan = math.max(highLon - lowLon, 0.002);
    final padding = 30.0;
    final scaleX = (size.width - padding * 2) / lonSpan;
    final scaleY = (size.height - padding * 2) / latSpan;
    scale = math.min(scaleX, scaleY);
    offsetX = (size.width - lonSpan * scale) / 2;
    offsetY = (size.height - latSpan * scale) / 2;
    minLat = lowLat - (latSpan - (highLat - lowLat)) / 2;
    maxLat = minLat + latSpan;
    minLon = lowLon - (lonSpan - (highLon - lowLon)) / 2;
    maxLon = minLon + lonSpan;
  }

  final List<Authority> authorities;
  final Size size;

  late double minLat;
  late double maxLat;
  late double minLon;
  late double maxLon;
  late double scale;
  late double offsetX;
  late double offsetY;

  Offset project(Authority authority) {
    final x = offsetX + (authority.longitude - minLon) * scale;
    final y = size.height - offsetY - (authority.latitude - minLat) * scale;
    return Offset(x, y);
  }

  String? nearest(Offset point, {double maxDistance = 28}) {
    String? bestCode;
    var bestDistance = maxDistance;
    for (final item in authorities) {
      final distance = (project(item) - point).distance;
      if (distance <= bestDistance) {
        bestDistance = distance;
        bestCode = item.code;
      }
    }
    return bestCode;
  }
}

class _AuthorityMapPainter extends CustomPainter {
  _AuthorityMapPainter({
    required this.authorities,
    required this.projection,
    required this.selectedCode,
    required this.background,
    required this.grid,
    required this.marker,
    required this.markerSelected,
    required this.onMarker,
    required this.label,
  });

  final List<Authority> authorities;
  final _MapProjection projection;
  final String? selectedCode;
  final Color background;
  final Color grid;
  final Color marker;
  final Color markerSelected;
  final Color onMarker;
  final Color label;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final backgroundPaint = Paint()..color = background;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(14)),
      backgroundPaint,
    );

    final gridPaint = Paint()
      ..color = grid.withValues(alpha: 0.65)
      ..strokeWidth = 1;
    for (var index = 1; index < 4; index++) {
      final x = size.width * index / 4;
      final y = size.height * index / 4;
      canvas.drawLine(Offset(x, 6), Offset(x, size.height - 6), gridPaint);
      canvas.drawLine(Offset(6, y), Offset(size.width - 6, y), gridPaint);
    }

    // Ориентир «север» — только направление, без масштаба улиц.
    final north = TextPainter(
      text: TextSpan(
        text: 'С',
        style: TextStyle(color: label.withValues(alpha: 0.6), fontSize: 11),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    north.paint(canvas, Offset(size.width - 18, 8));

    for (var index = 0; index < authorities.length; index++) {
      final authority = authorities[index];
      final center = projection.project(authority);
      final selected = authority.code == selectedCode;
      final radius = selected ? 13.0 : 9.0;
      if (selected) {
        canvas.drawCircle(
          center,
          radius + 7,
          Paint()..color = markerSelected.withValues(alpha: 0.20),
        );
      }
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = selected ? markerSelected : marker,
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = background
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      final number = TextPainter(
        text: TextSpan(
          text: '${index + 1}',
          style: TextStyle(
            color: onMarker,
            fontSize: selected ? 11 : 9,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      number.paint(
        canvas,
        center - Offset(number.width / 2, number.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AuthorityMapPainter oldDelegate) {
    return oldDelegate.selectedCode != selectedCode ||
        oldDelegate.authorities != authorities ||
        oldDelegate.background != background;
  }
}
