import 'dart:convert';
import 'dart:io';

import 'package:socgid/data/seed_validator.dart';

Future<void> main(List<String> args) async {
  stdout.encoding = utf8;
  stderr.encoding = utf8;

  var release = false;
  var debug = false;
  var filePath = 'assets/seed/seed_socgid.json';

  for (var index = 0; index < args.length; index++) {
    final arg = args[index];
    switch (arg) {
      case '--release':
        release = true;
        break;
      case '--debug':
        debug = true;
        break;
      case '--file':
        if (index + 1 >= args.length) {
          stderr.writeln('Ошибка: после --file нужен путь к JSON.');
          exitCode = 2;
          return;
        }
        filePath = args[++index];
        break;
      case '--help' || '-h':
        _printUsage();
        return;
      default:
        stderr.writeln('Неизвестный аргумент: $arg');
        _printUsage();
        exitCode = 2;
        return;
    }
  }

  if (release && debug) {
    stderr.writeln('Ошибка: --release и --debug взаимоисключающие.');
    exitCode = 2;
    return;
  }

  final file = File(filePath);
  if (!await file.exists()) {
    stderr.writeln('Файл не найден: $filePath');
    exitCode = 2;
    return;
  }

  Object? decoded;
  try {
    decoded = jsonDecode(await file.readAsString());
  } on FormatException catch (error) {
    stderr.writeln('Некорректный JSON в $filePath: ${error.message}');
    exitCode = 2;
    return;
  } on FileSystemException catch (error) {
    stderr.writeln('Не удалось прочитать $filePath: ${error.message}');
    exitCode = 2;
    return;
  }

  final report = SeedValidator.validate(decoded, release: release);
  stdout.write(report.toText());
  if (report.hasErrors) {
    exitCode = 1;
  }
}

void _printUsage() {
  stdout.writeln(
    'Проверка seed «СоцГид».\n'
    '\n'
    'Использование:\n'
    '  dart run tool/validate_seed.dart [--debug|--release] [--file <path>]\n'
    '\n'
    '  --debug    разрешает draft_seed и training (по умолчанию)\n'
    '  --release  требует _meta.status = verified, 0 ошибок и отсутствие\n'
    '             training/unverified среди опубликованных мер\n'
    '  --file     путь к JSON (по умолчанию assets/seed/seed_socgid.json)\n'
    '\n'
    'Код возврата: 0 — ошибок нет, 1 — есть ошибки, 2 — ошибка запуска.',
  );
}
