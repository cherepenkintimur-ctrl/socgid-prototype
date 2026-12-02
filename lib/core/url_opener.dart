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
      _showMessage(context, 'Не удалось открыть ссылку. Скопируйте адрес вручную.');
    }
  } catch (_) {
    if (context.mounted) {
      _showMessage(context, 'Не удалось открыть ссылку. Скопируйте адрес вручную.');
    }
  }
}

void _showMessage(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger?.showSnackBar(SnackBar(content: Text(message)));
}
