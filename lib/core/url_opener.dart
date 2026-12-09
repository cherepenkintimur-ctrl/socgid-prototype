import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Открывает внешнюю ссылку только с разрешённой схемой.
Future<void> openExternalUrl(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
    _showMessage(context, 'Ссылка имеет недопустимый формат.');
    return;
  }
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      _showMessage(
        context,
        'Не удалось открыть ссылку. Скопируйте адрес вручную.',
      );
    }
  } catch (_) {
    if (context.mounted) {
      _showMessage(
        context,
        'Не удалось открыть ссылку. Скопируйте адрес вручную.',
      );
    }
  }
}

/// Открывает номер телефона в системном приложении.
Future<void> openPhone(BuildContext context, String phone) async {
  final normalized = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (normalized.isEmpty) {
    _showMessage(context, 'Телефон не указан.');
    return;
  }
  try {
    final opened = await launchUrl(Uri(scheme: 'tel', path: normalized));
    if (!opened && context.mounted) {
      _showMessage(
        context,
        'Не удалось открыть телефон. Наберите номер вручную.',
      );
    }
  } catch (_) {
    if (context.mounted) {
      _showMessage(
        context,
        'Не удалось открыть телефон. Наберите номер вручную.',
      );
    }
  }
}

/// Открывает точку на карте во внешнем приложении или браузере.
Future<void> openMapPoint(
  BuildContext context, {
  required double latitude,
  required double longitude,
  required String label,
}) async {
  final uri = Uri.https('yandex.ru', '/maps/', {
    'pt': '$longitude,$latitude',
    'z': '17',
    'l': 'map',
    'text': label,
  });
  await openExternalUrl(context, uri.toString());
}

void _showMessage(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger?.showSnackBar(SnackBar(content: Text(message)));
}
