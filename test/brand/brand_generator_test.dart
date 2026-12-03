import 'dart:io';

import 'package:flutter_archkit/src/brand/brand_config.dart';
import 'package:flutter_archkit/src/brand/brand_exceptions.dart';
import 'package:flutter_archkit/src/brand/brand_generator.dart';
import 'package:flutter_archkit/src/brand/brand_target.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

const _icon = IconConfig(
  image: 'assets/logo.png',
  adaptiveBackground: '#1E78DC',
  adaptiveForeground: 'assets/logo.png',
);

const _splash = SplashConfig(
  color: '#1E78DC',
  image: 'assets/logo.png',
  darkColor: '#0B2A4F',
  autoPad: true,
);

const _fullBrand = BrandConfig(icon: _icon, splash: _splash);

void main() {
  late TestProject project;
  late List<String> logs;

  setUp(() {
    project = TestProject.create();
    logs = [];
  });

  tearDown(() => project.delete());

  BrandGenerator generator(
    List<BrandTarget> targets, {
    Set<BrandStep>? steps,
    bool backup = true,
  }) =>
      BrandGenerator(
        projectRoot: project.path,
        targets: targets,
        steps: steps,
        backup: backup,
        log: logs.add,
        warn: logs.add,
      );

  group('single app', () {
    test('writes Android and iOS icons and splash files', () async {
      final summary =
          await generator([const BrandTarget(brand: _fullBrand)]).run();

      expect(summary.iconTargets, ['app']);
      expect(summary.splashTargets, ['app']);

      expect(
        project
            .exists('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png'),
        isTrue,
      );
      expect(
        project.exists(
          'android/app/src/main/res/drawable-xxxhdpi/ic_launcher_foreground.png',
        ),
        isTrue,
      );
      expect(
        project.exists(
            'ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json'),
        isTrue,
      );
      expect(
        project
            .exists('android/app/src/main/res/drawable/launch_background.xml'),
        isTrue,
      );
      expect(
        project.exists('ios/Runner/Base.lproj/LaunchScreen.storyboard'),
        isTrue,
      );
      expect(project.exists('.archkit_backup'), isFalse);
    });

    test('never edits pubspec.yaml or adds packages', () async {
      final before = project.read('pubspec.yaml');

      await generator([const BrandTarget(brand: _fullBrand)]).run();

      expect(project.read('pubspec.yaml'), before);
      expect(project.exists('flutter_launcher_icons.yaml'), isFalse);
      expect(project.exists('flutter_native_splash.yaml'), isFalse);
    });

    test('only runs the selected steps', () async {
      final summary = await generator(
        [const BrandTarget(brand: _fullBrand)],
        steps: {BrandStep.splash},
      ).run();

      expect(summary.iconTargets, isEmpty);
      expect(summary.splashTargets, ['app']);
      expect(
        project.exists('ios/Runner/Assets.xcassets/AppIcon.appiconset'),
        isFalse,
      );
      expect(
        project
            .exists('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png'),
        isFalse,
      );
      expect(
        project
            .exists('android/app/src/main/res/drawable/launch_background.xml'),
        isTrue,
      );
    });

    test('warns and skips web, windows and macos', () async {
      await generator([
        const BrandTarget(
          brand: BrandConfig(
            icon: IconConfig(image: 'assets/logo.png', web: true, macos: true),
          ),
        ),
      ]).run();

      expect(
        logs.join('\n'),
        contains('web, macos icons and splash are not generated yet'),
      );
      expect(project.exists('web/icons'), isFalse);
    });

    test('skips a platform whose folder is missing', () async {
      project.delete();
      project = TestProject.create(ios: false);

      await generator([const BrandTarget(brand: _fullBrand)]).run();

      expect(
        project
            .exists('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png'),
        isTrue,
      );
      expect(project.exists('ios/Runner/Assets.xcassets'), isFalse);
    });

    test('does nothing but run beforeBrand when there is no icon or splash',
        () async {
      var ran = false;

      final summary = await generator(
        [const BrandTarget(brand: BrandConfig.empty)],
      ).run(beforeBrand: () async => ran = true);

      expect(ran, isTrue);
      expect(summary.isEmpty, isTrue);
      expect(project.exists('.archkit_backup'), isFalse);
    });
  });

  group('flavors', () {
    const flavorTargets = [
      BrandTarget(
        flavor: 'dev',
        brand: BrandConfig(
          icon: IconConfig(image: 'assets/logo_dev.png'),
          splash: SplashConfig(color: '#E67814', image: 'assets/logo.png'),
        ),
      ),
      BrandTarget(flavor: 'prod', brand: _fullBrand),
    ];

    test('writes per-flavor res folders, icon sets and launch screens',
        () async {
      final summary = await generator(flavorTargets).run();

      expect(summary.iconTargets, ['flavor "dev"', 'flavor "prod"']);
      expect(summary.splashTargets, ['flavor "dev"', 'flavor "prod"']);

      expect(
        project
            .exists('android/app/src/dev/res/mipmap-xxxhdpi/ic_launcher.png'),
        isTrue,
      );
      expect(
        project
            .exists('android/app/src/prod/res/mipmap-xxxhdpi/ic_launcher.png'),
        isTrue,
      );
      expect(
        project.read('android/app/src/dev/res/values-v31/styles.xml'),
        contains('#FFE67814'),
      );

      expect(
        project.exists(
            'ios/Runner/Assets.xcassets/AppIcon-dev.appiconset/Contents.json'),
        isTrue,
      );
      expect(
        project.exists(
            'ios/Runner/Assets.xcassets/AppIcon-prod.appiconset/Contents.json'),
        isTrue,
      );
      expect(
        project.exists('ios/Runner/Assets.xcassets/AppIcon.appiconset'),
        isFalse,
      );
      expect(project.exists('ios/Runner/Base.lproj/LaunchScreenDev.storyboard'),
          isTrue);
      expect(
          project.exists('ios/Runner/Base.lproj/LaunchScreenProd.storyboard'),
          isTrue);
      expect(project.exists('.archkit_backup'), isFalse);
    });
  });

  group('safety', () {
    test('invalid configuration fails before touching anything', () async {
      await expectLater(
        generator([
          const BrandTarget(
            brand: BrandConfig(
              icon: IconConfig(image: 'assets/missing.png'),
            ),
          ),
        ]).run(),
        throwsA(isA<BrandConfigException>()),
      );

      expect(project.exists('android/app/src/main/res'), isFalse);
      expect(project.exists('.archkit_backup'), isFalse);
    });

    test('rolls back every change when a file cannot be decoded', () async {
      // The Android icon is written first. The broken iOS image then fails,
      // so the Android files must be removed again.
      project.write('assets/broken.txt', 'this is not an image');
      final before = project.read('ios/Runner/Info.plist');

      await expectLater(
        generator([
          const BrandTarget(
            brand: BrandConfig(
              icon: IconConfig(
                image: 'assets/logo.png',
                iosImage: 'assets/broken.txt',
              ),
            ),
          ),
        ]).run(),
        throwsA(
          isA<BrandRunException>()
              .having((e) => e.rolledBack, 'rolledBack', isTrue),
        ),
      );

      expect(
        project
            .exists('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png'),
        isFalse,
      );
      expect(project.exists('ios/Runner/Assets.xcassets/AppIcon.appiconset'),
          isFalse);
      expect(project.read('ios/Runner/Info.plist'), before);
      expect(project.exists('.archkit_backup'), isFalse);
    });

    test('rolls back when beforeBrand fails', () async {
      await expectLater(
        generator([const BrandTarget(brand: _fullBrand)]).run(
          beforeBrand: () async =>
              throw const BrandRunException('rename failed'),
        ),
        throwsA(
          isA<BrandRunException>()
              .having((e) => e.rolledBack, 'rolledBack', isTrue),
        ),
      );
      expect(project.exists('.archkit_backup'), isFalse);
    });

    test('without a backup the failure is reported but not rolled back',
        () async {
      project.write('assets/broken.txt', 'not an image');

      await expectLater(
        generator(
          [
            const BrandTarget(
              brand: BrandConfig(icon: IconConfig(image: 'assets/broken.txt')),
            ),
          ],
          backup: false,
        ).run(),
        throwsA(
          isA<BrandRunException>()
              .having((e) => e.rolledBack, 'rolledBack', isFalse),
        ),
      );
    });

    test('refuses to run over a leftover backup', () async {
      Directory(project.file('.archkit_backup')).createSync();

      await expectLater(
        generator([const BrandTarget(brand: _fullBrand)]).run(),
        throwsA(isA<BrandRunException>()),
      );
    });

    test('requires a pubspec.yaml', () async {
      File(project.file('pubspec.yaml')).deleteSync();

      await expectLater(
        generator([const BrandTarget(brand: _fullBrand)]).run(),
        throwsA(isA<BrandConfigException>()),
      );
    });
  });
}
