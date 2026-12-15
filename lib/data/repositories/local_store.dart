import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Отметка документа в чек-листе.
enum ChecklistMark {
  have('have', 'Есть'),
  none('none', 'Нет'),
  unsure('unsure', 'Не уверен');

  const ChecklistMark(this.code, this.label);

  final String code;
  final String label;

  static ChecklistMark? fromCode(String? code) {
    for (final value in values) {
      if (value.code == code) {
        return value;
      }
    }
    return null;
  }
}

/// Отметки по одной мере.
class ChecklistState {
  ChecklistState([Map<String, ChecklistMark>? marks])
    : marks = marks ?? <String, ChecklistMark>{},
      _documentCodes = marks == null ? <String>{} : marks.keys.toSet(),
      _total = marks?.length ?? 0;

  final Map<String, ChecklistMark> marks;
  final Set<String> _documentCodes;
  int _total;

  ChecklistMark? markFor(String documentCode) => marks[documentCode];

  int get haveCount => marks.entries
      .where(
        (entry) =>
            _documentCodes.contains(entry.key) &&
            entry.value == ChecklistMark.have,
      )
      .length;

  int get total => _total;

  double get progress {
    if (_total == 0) {
      return 0;
    }
    return (haveCount / _total).clamp(0.0, 1.0);
  }

  bool get isComplete => _total > 0 && haveCount == _total;

  void setTotal(int total) {
    if (total >= 0 && total != _total) {
      _total = total;
    }
  }

  /// Приводит отметки к актуальному перечню документов меры.
  ///
  /// Удаляет отметки по документам, которых больше нет в карточке.
  /// Возвращает `true`, если состояние изменилось и его нужно сохранить.
  bool setDocuments(Iterable<String> documentCodes) {
    final next = documentCodes.toSet();
    final codesChanged =
        next.length != _documentCodes.length ||
        !next.every(_documentCodes.contains);
    _documentCodes
      ..clear()
      ..addAll(next);
    final marksBefore = marks.length;
    marks.removeWhere((code, _) => !next.contains(code));
    final totalChanged = _total != next.length;
    _total = next.length;
    return codesChanged || totalChanged || marks.length != marksBefore;
  }

  Map<String, dynamic> toJson() {
    return {for (final entry in marks.entries) entry.key: entry.value.code};
  }

  static ChecklistState fromJson(Map<String, dynamic> json) {
    final marks = <String, ChecklistMark>{};
    for (final entry in json.entries) {
      final raw = entry.value;
      if (raw is! String) {
        continue;
      }
      final mark = ChecklistMark.fromCode(raw);
      if (mark != null) {
        marks[entry.key] = mark;
      }
    }
    return ChecklistState(marks);
  }
}

class LocalStoreException implements Exception {
  LocalStoreException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => 'LocalStoreException: $message';
}

/// Атомарное локальное хранилище отметок чек-листа.
///
/// Никакие идентифицирующие персональные данные не сохраняются: только
/// коды документов и отметки «есть / нет / не уверен».
class LocalStore {
  // ignore: prefer_initializing_formals
  LocalStore({Directory? directory}) : _directory = directory;

  static const String checklistFileName = 'checklist.json';
  static const int schemaVersion = 1;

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

  Future<File> _checklistFile() async {
    final directory = await _ensureDirectory();
    return File('${directory.path}/$checklistFileName');
  }

  Future<Map<String, ChecklistState>> loadChecklist() async {
    final file = await _checklistFile();
    if (!await file.exists()) {
      return {};
    }
    try {
      var decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
          'Корень файла отметок должен быть объектом.',
        );
      }
      final rawVersion = decoded['version'];
      if (rawVersion is! int) {
        throw LocalStoreException(
          'Файл отметок не содержит версию формата. '
          'Отметки можно очистить и начать заново.',
        );
      }
      if (rawVersion > schemaVersion) {
        throw LocalStoreException(
          'Файл отметок создан более новой версией приложения. '
          'Обновите приложение или очистите отметки.',
        );
      }
      if (rawVersion < schemaVersion) {
        final migrated = _migrateChecklist(decoded, rawVersion);
        if (migrated == null) {
          throw LocalStoreException(
            'Формат файла отметок не поддерживается. '
            'Отметки можно очистить и начать заново.',
          );
        }
        decoded = migrated;
      }
      final rawMeasures = decoded['measures'];
      if (rawMeasures is! Map<String, dynamic>) {
        return {};
      }
      final result = <String, ChecklistState>{};
      for (final entry in rawMeasures.entries) {
        final value = entry.value;
        if (value is Map<String, dynamic>) {
          result[entry.key] = ChecklistState.fromJson(value);
        }
      }
      return result;
    } on FormatException catch (error) {
      throw LocalStoreException(
        'Файл отметок повреждён. Отметки можно очистить.',
        error,
      );
    } on FileSystemException catch (error) {
      throw LocalStoreException(
        'Не удалось прочитать отметки. Попробуйте ещё раз.',
        error,
      );
    }
  }

  /// Миграция старых форматов. Пока актуален только формат 1.
  ///
  /// Если для [fromVersion] нет безопасного преобразования, возвращается
  /// `null`: вызывающий код покажет ошибку и предложит очистить отметки.
  Map<String, dynamic>? _migrateChecklist(
    Map<String, dynamic> payload,
    int fromVersion,
  ) {
    switch (fromVersion) {
      case 1:
        return payload;
      default:
        return null;
    }
  }

  Future<void> saveChecklist(Map<String, ChecklistState> measures) async {
    final file = await _checklistFile();
    final payload = <String, dynamic>{
      'version': schemaVersion,
      'measures': {
        for (final entry in measures.entries)
          if (entry.value.marks.isNotEmpty) entry.key: entry.value.toJson(),
      },
    };
    final content = const JsonEncoder.withIndent('  ').convert(payload);
    await _writeAtomic(file, content);
  }

  Future<void> clearMeasure(String measureCode) async {
    final states = await loadChecklist();
    states.remove(measureCode);
    await saveChecklist(states);
  }

  Future<void> clearAll() async {
    try {
      final file = await _checklistFile();
      if (await file.exists()) {
        await file.delete();
      }
      final temp = File('${file.path}.tmp');
      if (await temp.exists()) {
        await temp.delete();
      }
      final backup = File('${file.path}.bak');
      if (await backup.exists()) {
        await backup.delete();
      }
    } on FileSystemException catch (error) {
      throw LocalStoreException(
        'Не удалось очистить отметки. Попробуйте ещё раз.',
        error,
      );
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
        'Не удалось сохранить отметки. Изменение не применено.',
        error,
      );
    }
  }
}
