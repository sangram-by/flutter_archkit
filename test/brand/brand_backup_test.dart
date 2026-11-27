import 'dart:io';

import 'package:flutter_archkit/src/brand/brand_backup.dart';
import 'package:flutter_archkit/src/brand/brand_exceptions.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  late TestProject project;

  setUp(() => project = TestProject.create());
  tearDown(() => project.delete());

  test('restores modified, deleted, and newly created files', () async {
    project.write('android/app/build.gradle.kts', 'original-gradle');
    final backup = BrandBackup(projectRoot: project.path);
    await backup.create();

    project.write('android/app/build.gradle.kts', 'changed');
    project.write('android/app/extra.txt', 'new');
    project.write('web/index.html', 'new folder');
    File(project.file('ios/Runner/Info.plist')).deleteSync();

    await backup.restore();

    expect(project.read('android/app/build.gradle.kts'), 'original-gradle');
    expect(project.exists('android/app/extra.txt'), isFalse);
    expect(project.exists('web'), isFalse);
    expect(project.read('ios/Runner/Info.plist'), 'original-plist');
    expect(project.exists(BrandBackup.directoryName), isFalse);
  });

  test('restores pubspec.yaml', () async {
    final original = project.read('pubspec.yaml');
    final backup = BrandBackup(projectRoot: project.path);
    await backup.create();

    project.write('pubspec.yaml', 'broken');
    await backup.restore();

    expect(project.read('pubspec.yaml'), original);
  });

  test('skips build output and dependency folders in both directions',
      () async {
    project.write('ios/Pods/Pods.xcodeproj', 'pods');
    project.write('android/app/build/outputs/app.apk', 'apk');
    project.write('android/.gradle/cache', 'cache');
    final backup = BrandBackup(projectRoot: project.path);
    await backup.create();

    expect(
      project.exists('${BrandBackup.directoryName}/ios/Pods'),
      isFalse,
    );
    expect(
      project.exists('${BrandBackup.directoryName}/android/app/build'),
      isFalse,
    );

    project.write('android/app/src/main/AndroidManifest.xml', 'changed');
    await backup.restore();

    expect(project.read('ios/Pods/Pods.xcodeproj'), 'pods');
    expect(project.read('android/app/build/outputs/app.apk'), 'apk');
    expect(project.read('android/.gradle/cache'), 'cache');
    expect(
      project.read('android/app/src/main/AndroidManifest.xml'),
      'original-manifest',
    );
  });

  test('backs up and restores extra targets', () async {
    project.write('lib/main.dart', 'void main() {}');
    project.write('lib/core/config/server_config.dart', 'original-config');
    final backup = BrandBackup(
      projectRoot: project.path,
      extraTargets: ['lib/main.dart', 'lib/core/config', '.vscode'],
    );
    await backup.create();

    project.write('lib/main.dart', 'changed');
    project.write('lib/core/config/server_config.dart', 'changed');
    project.write('.vscode/launch.json', '{}');
    await backup.restore();

    expect(project.read('lib/main.dart'), 'void main() {}');
    expect(
      project.read('lib/core/config/server_config.dart'),
      'original-config',
    );
    expect(project.exists('.vscode'), isFalse);
  });

  test('discard removes the backup and keeps the changes', () async {
    final backup = BrandBackup(projectRoot: project.path);
    await backup.create();
    project.write('pubspec.yaml', 'new');

    await backup.discard();

    expect(project.read('pubspec.yaml'), 'new');
    expect(project.exists(BrandBackup.directoryName), isFalse);
  });

  test('create refuses to overwrite a backup from an interrupted run',
      () async {
    await BrandBackup(projectRoot: project.path).create();

    expect(
      BrandBackup(projectRoot: project.path).create(),
      throwsA(isA<BrandRunException>()),
    );
  });
}
