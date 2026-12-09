import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'local_store.dart' show LocalStoreException;

/// Атомарное JSON-хранилище для локальных файлов приложения.
///
/// Каждый сервис использует свой файл в каталоге `socgid`, поэтому
/// повреждение одного файла не затрагивает остальные.
class LocalJsonStore {
  // ignore: prefer_initializing_formals
  LocalJsonStore({Directory? directory}) : _directory = directory;

  final Directory? _directory;
  Directory? _resolvedDirectory;

  Future<Directory> _ensureDirectory() async {
    final existing = _resolvedDirectory ?? _directory;
    if (existing != null) {
      if (!await existing.exists()) {
        await existing.create(recursive: true);
      }
      _resolvedDirectory = existing;
      return existing;
    }
    final support = await getApplicationSupportDirectory();
    final directory = Directory('${support.path}/socgid');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    _resolvedDirectory = directory;
    return directory;
  }

  Future<File> _file(String fileName) async {
    final directory = await _ensureDirectory();
    return File('${directory.path}/$fileName');
  }

  Future<Map<String, dynamic>?> read(String fileName) async {
    final file = await _file(fileName);
    if (!await file.exists()) {
      return null;
    }
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Корень файла должен быть объектом JSON.');
      }
      return decoded;
    } on FormatException catch (error) {
      final backup = File('${file.path}.bak');
      if (await backup.exists()) {
        try {
          final decoded = jsonDecode(await backup.readAsString());
          if (decoded is Map<String, dynamic>) {
            await backup.copy(file.path);
            return decoded;
          }
        } on FormatException {
          // Резервная копия тоже повреждена — сообщаем об ошибке ниже.
        }
      }
      throw LocalStoreException(
        'Локальный файл повреждён. Данные можно очистить.',
        error,
      );
    } on FileSystemException catch (error) {
      throw LocalStoreException(
        'Не удалось прочитать локальные данные.',
        error,
      );
    }
  }

  Future<void> write(String fileName, Map<String, dynamic> payload) async {
    final file = await _file(fileName);
    final content = const JsonEncoder.withIndent('  ').convert(payload);
    await _writeAtomic(file, content);
  }

  Future<void> delete(String fileName) async {
    try {
      final file = await _file(fileName);
      for (final path in [file.path, '${file.path}.tmp', '${file.path}.bak']) {
        final target = File(path);
        if (await target.exists()) {
          await target.delete();
        }
      }
    } on FileSystemException catch (error) {
      throw LocalStoreException('Не удалось удалить локальные данные.', error);
    }
  }

  Future<void> _writeAtomic(File file, String content) async {
    final temp = File('${file.path}.tmp');
    final backup = File('${file.path}.bak');
    try {
      await temp.writeAsString(content, flush: true);
      if (await backup.exists()) {
        await backup.delete();
      }
      final hadOriginal = await file.exists();
      if (hadOriginal) {
        await file.rename(backup.path);
      }
      try {
        await temp.rename(file.path);
        if (await backup.exists()) {
          await backup.delete();
        }
      } catch (error) {
        if (await backup.exists() && !await file.exists()) {
          await backup.rename(file.path);
        }
        rethrow;
      }
    } on FileSystemException catch (error) {
      throw LocalStoreException(
        'Не удалось сохранить локальные данные. Изменение не применено.',
        error,
      );
    }
  }
}
