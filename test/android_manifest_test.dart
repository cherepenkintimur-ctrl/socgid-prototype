import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('release-манифест не содержит INTERNET и запрещает backup', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();

    expect(manifest, isNot(contains('android.permission.INTERNET')));
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:fullBackupContent="false"'));
    expect(manifest, contains('android:scheme="socgid"'));
    expect(manifest, contains('android:host="measure"'));
    expect(manifest, contains('android:exported="true"'));
  });

  test('минимальная версия Android — API 24', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('minSdk = 24'));
    expect(gradle, contains('applicationId = "ru.kszn.socgid"'));
  });
}
