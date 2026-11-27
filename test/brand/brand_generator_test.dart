import 'dart:io';

import 'package:flutter_archkit/src/brand/brand_config.dart';
import 'package:flutter_archkit/src/brand/brand_exceptions.dart';
import 'package:flutter_archkit/src/brand/brand_generator.dart';
import 'package:flutter_archkit/src/brand/brand_target.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:yaml/yaml.dart';

import 'test_helpers.dart';

const _icon = IconConfig(image: 'assets/logo.png');
const _splash = SplashConfig(color: '#FFFFFF', image: 'assets/logo.png');
const _fullBrand = BrandConfig(icon: _icon, splash: _splash);

void main() {
  late TestProject project;
  late FakeProcessService process;
  late List<String> logs;

  setUp(() {
    project = TestProject.create();
    process = FakeProcessService();
    logs = [];
  });
  tearDown(() => project.delete());

  BrandGenerator generator(
    List<BrandTarget> targets, {
    Set<BrandStep>? steps,
    bool backup = true,
    bool keepConfigs = false,
  }) =>
      BrandGenerator(
        projectRoot: project.path,
        targets: targets,
        steps: steps,
        backup: backup,
        keepConfigs: keepConfigs,
        processService: process,
        log: logs.add,
        warn: logs.add,
      );

  group('single app', () {
    test('adds worker packages, writes configs, runs both workers, cleans up',
        () async {
      final seen = <String, String>{};
      process.onDart = (args) {
        for (final name in [
          'flutter_launcher_icons.yaml',
          'flutter_native_splash.yaml',
        ]) {
          if (project.exists(name)) seen[name] = project.read(name);
        }
      };

      final summary = await generator(
        [const BrandTarget(brand: _fullBrand)],
      ).run();

      expect(process.pubAddCalls, [
        ['--dev', 'flutter_launcher_icons', 'flutter_native_splash'],
      ]);
      expect(process.dartCalls, [
        ['run', 'flutter_launcher_icons'],
        ['run', 'flutter_native_splash:create'],
        ['pub', 'get'],
      ]);

      final icons = loadYaml(seen['flutter_launcher_icons.yaml']!) as YamlMap;
      expect(icons['flutter_launcher_icons']['image_path'], 'assets/logo.png');
      final splash = loadYaml(seen['flutter_native_splash.yaml']!) as YamlMap;
      expect(splash['flutter_native_splash']['color'], '#FFFFFF');

      expect(summary.iconTargets, ['app']);
      expect(summary.splashTargets, ['app']);
      expect(project.exists('flutter_launcher_icons.yaml'), isFalse);
      expect(project.exists('flutter_native_splash.yaml'), isFalse);
      expect(project.exists('.archkit_backup'), isFalse);
    });

    test('does not re-add packages that are already declared', () async {
      project.write('pubspec.yaml', '''
name: demo
dependencies:
  flutter:
    sdk: flutter
dev_dependencies:
  flutter_launcher_icons: ^0.14.4
''');

      await generator([const BrandTarget(brand: _fullBrand)]).run();

      expect(process.pubAddCalls, [
        ['--dev', 'flutter_native_splash'],
      ]);
    });

    test('keeps the generated configs with keepConfigs', () async {
      await generator(
        [const BrandTarget(brand: _fullBrand)],
        keepConfigs: true,
      ).run();

      expect(project.exists('flutter_launcher_icons.yaml'), isTrue);
      expect(project.exists('flutter_native_splash.yaml'), isTrue);
    });

    test('only runs the selected steps', () async {
      final summary = await generator(
        [const BrandTarget(brand: _fullBrand)],
        steps: {BrandStep.splash},
      ).run();

      expect(process.pubAddCalls, [
        ['--dev', 'flutter_native_splash'],
      ]);
      expect(process.dartCalls, [
        ['run', 'flutter_native_splash:create'],
        ['pub', 'get'],
      ]);
      expect(summary.iconTargets, isEmpty);
      expect(summary.splashTargets, ['app']);
    });

    test('turns off platforms whose folder is missing', () async {
      project.delete();
      project = TestProject.create(ios: false);
      String? iconYaml;
      process.onDart = (args) {
        if (project.exists('flutter_launcher_icons.yaml')) {
          iconYaml = project.read('flutter_launcher_icons.yaml');
        }
      };

      await generator([const BrandTarget(brand: BrandConfig(icon: _icon))])
          .run();

      final config = (loadYaml(iconYaml!) as YamlMap)['flutter_launcher_icons'];
      expect(config['android'], isTrue);
      expect(config['ios'], isFalse);
    });

    test('pads the Android 12 image with auto_pad and removes it afterwards',
        () async {
      String? a12Image;
      img.Image? padded;
      process.onDart = (args) {
        if (!args.contains('flutter_native_splash:create')) return;
        final yaml =
            loadYaml(project.read('flutter_native_splash.yaml')) as YamlMap;
        a12Image = yaml['flutter_native_splash']['android_12']['image'];
        padded = img.decodePng(File(project.file(a12Image!)).readAsBytesSync());
      };

      await generator([
        const BrandTarget(
          brand: BrandConfig(
            splash: SplashConfig(
              color: '#FFFFFF',
              image: 'assets/logo.png',
              autoPad: true,
              scaling: 0.5,
            ),
          ),
        ),
      ]).run();

      expect(a12Image, '.dart_tool/archkit/default/android12.png');
      expect(padded!.width, 1152);
      expect(padded!.height, 1152);
      // 200x100 logo scaled to fit 50% of the canvas, centered:
      // the corners stay transparent, the center is the logo.
      expect(padded!.getPixel(2, 2).a, 0);
      expect(padded!.getPixel(576, 576).a, greaterThan(0));
      expect(project.exists('.dart_tool/archkit'), isFalse);
    });
  });

  group('flavors', () {
    final flavorTargets = [
      const BrandTarget(
        flavor: 'dev',
        brand: BrandConfig(
          icon: IconConfig(image: 'assets/logo_dev.png'),
          splash: SplashConfig(color: '#FFE0B2'),
        ),
      ),
      const BrandTarget(flavor: 'prod', brand: _fullBrand),
    ];

    test('writes one config per flavor and runs the workers once', () async {
      final icons = <String, String>{};
      process.onDart = (args) {
        for (final flavor in ['dev', 'prod']) {
          final name = 'flutter_launcher_icons-$flavor.yaml';
          if (project.exists(name)) icons[flavor] = project.read(name);
        }
      };

      final summary = await generator(flavorTargets).run();

      expect(process.dartCalls, [
        ['run', 'flutter_launcher_icons'],
        ['run', 'flutter_native_splash:create', '--flavors', 'dev,prod'],
        ['pub', 'get'],
      ]);
      expect(
        (loadYaml(icons['dev']!) as YamlMap)['flutter_launcher_icons']
            ['image_path'],
        'assets/logo_dev.png',
      );
      expect(
        (loadYaml(icons['prod']!) as YamlMap)['flutter_launcher_icons']
            ['image_path'],
        'assets/logo.png',
      );
      expect(summary.iconTargets, ['flavor "dev"', 'flavor "prod"']);
      expect(project.exists('flutter_launcher_icons-dev.yaml'), isFalse);
      expect(project.exists('flutter_native_splash-prod.yaml'), isFalse);
    });

    test('uses --flavor when only one flavor has a splash', () async {
      await generator([
        const BrandTarget(flavor: 'dev', brand: BrandConfig(splash: _splash)),
        const BrandTarget(flavor: 'prod', brand: BrandConfig(icon: _icon)),
      ]).run();

      expect(process.dartCalls, [
        ['run', 'flutter_launcher_icons'],
        ['run', 'flutter_native_splash:create', '--flavor', 'dev'],
        ['pub', 'get'],
      ]);
    });
  });

  group('safety', () {
    test('does nothing but run beforeBrand when there is no icon or splash',
        () async {
      var ran = false;

      final summary = await generator(
        [const BrandTarget(brand: BrandConfig.empty)],
      ).run(beforeBrand: () async => ran = true);

      expect(ran, isTrue);
      expect(summary.isEmpty, isTrue);
      expect(process.dartCalls, isEmpty);
      expect(process.pubAddCalls, isEmpty);
      expect(project.exists('.archkit_backup'), isFalse);
    });

    test('invalid configuration fails before touching anything', () async {
      await expectLater(
        generator([
          const BrandTarget(
            brand: BrandConfig(icon: IconConfig(image: 'assets/missing.png')),
          ),
        ]).run(),
        throwsA(isA<BrandConfigException>()),
      );

      expect(process.pubAddCalls, isEmpty);
      expect(process.dartCalls, isEmpty);
      expect(project.exists('.archkit_backup'), isFalse);
    });

    test('rolls back every change when a worker fails', () async {
      process.dartExitCode =
          (args) => args.contains('flutter_native_splash:create') ? 2 : 0;
      process.onDart = (args) {
        // Simulate what the workers and the rename step leave behind.
        project.write('android/app/src/main/res/mipmap/ic_launcher.png', 'x');
        project.write('ios/Runner/Info.plist', 'modified-plist');
        project.write('pubspec.yaml', 'modified-pubspec');
      };

      await expectLater(
        generator([const BrandTarget(brand: _fullBrand)]).run(
          beforeBrand: () async {
            project.write(
              'android/app/src/main/AndroidManifest.xml',
              'renamed-manifest',
            );
            project.write('web/index.html', 'new web folder');
          },
        ),
        throwsA(
          isA<BrandRunException>()
              .having((e) => e.rolledBack, 'rolledBack', isTrue)
              .having((e) => e.message, 'message',
                  contains('flutter_native_splash failed (exit 2)'))
              .having((e) => e.message, 'message',
                  contains('worker exploded')),
        ),
      );

      expect(
        project.read('android/app/src/main/AndroidManifest.xml'),
        'original-manifest',
      );
      expect(project.exists('android/app/src/main/res'), isFalse);
      expect(project.read('ios/Runner/Info.plist'), 'original-plist');
      expect(project.read('pubspec.yaml'), contains('name: demo'));
      expect(project.exists('web'), isFalse);
      expect(project.exists('.archkit_backup'), isFalse);
      expect(project.exists('flutter_launcher_icons.yaml'), isFalse);
      expect(project.exists('flutter_native_splash.yaml'), isFalse);
    });

    test('rolls back when adding the worker packages fails', () async {
      process.pubAddExitCode = 1;

      await expectLater(
        generator([const BrandTarget(brand: _fullBrand)]).run(),
        throwsA(
          isA<BrandRunException>()
              .having((e) => e.rolledBack, 'rolledBack', isTrue)
              .having((e) => e.message, 'message',
                  contains('version solving failed')),
        ),
      );
      expect(process.dartCalls, isEmpty);
    });

    test('a failing beforeBrand step is rolled back too', () async {
      await expectLater(
        generator([const BrandTarget(brand: _fullBrand)]).run(
          beforeBrand: () async {
            project.write('android/app/new_file.txt', 'x');
            throw StateError('rename failed');
          },
        ),
        throwsA(
          isA<BrandRunException>()
              .having((e) => e.message, 'message', contains('rename failed')),
        ),
      );

      expect(project.exists('android/app/new_file.txt'), isFalse);
    });

    test('without a backup the failure is reported but not rolled back',
        () async {
      process.dartExitCode = (args) => 2;
      process.onDart = (args) => project.write('ios/Runner/Info.plist', 'changed');

      await expectLater(
        generator(
          [const BrandTarget(brand: _fullBrand)],
          backup: false,
        ).run(),
        throwsA(
          isA<BrandRunException>()
              .having((e) => e.rolledBack, 'rolledBack', isFalse),
        ),
      );

      expect(project.read('ios/Runner/Info.plist'), 'changed');
      expect(project.exists('.archkit_backup'), isFalse);
    });

    test('refuses to run over a leftover backup', () async {
      Directory(project.file('.archkit_backup')).createSync();

      await expectLater(
        generator([const BrandTarget(brand: _fullBrand)]).run(),
        throwsA(isA<BrandRunException>()),
      );

      expect(process.dartCalls, isEmpty);
      expect(project.exists('.archkit_backup'), isTrue);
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
