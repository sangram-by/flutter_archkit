import 'package:flutter_archkit/src/brand/brand_config.dart';
import 'package:flutter_archkit/src/flavor/parser/flavor_exceptions.dart';
import 'package:flutter_archkit/src/flavor/parser/flavor_yaml_loader.dart';
import 'package:flutter_archkit/src/rename/parser/rename_config.dart';
import 'package:flutter_archkit/src/rename/parser/rename_exceptions.dart';
import 'package:flutter_archkit/src/rename/parser/rename_yaml_loader.dart';
import 'package:flutter_archkit/src/rename/rename_to_flavor_converter.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

const _flavorBase = '''
flavors:
  dev:
    app:
      name: "App Dev"
      baseUrl: "https://dev.example.com"
    android:
      applicationId: "com.example.app.dev"
    ios:
      bundleId: "com.example.app.dev"
  prod:
    app:
      name: "App"
      baseUrl: "https://example.com"
    android:
      applicationId: "com.example.app"
    ios:
      bundleId: "com.example.app"
''';

void main() {
  late TestProject project;

  setUp(() => project = TestProject.create());
  tearDown(() => project.delete());

  group('RenameYamlLoader', () {
    test('accepts a file that only has an icon and splash', () async {
      project.write('rename.yaml', '''
icon:
  image: assets/logo.png
splash:
  color: "#FFFFFF"
''');

      final config =
          await RenameYamlLoader(projectRoot: project.path).load();

      expect(config.hasRenameChange, isFalse);
      expect(config.hasAnyChange, isTrue);
      expect(config.icon!.image, 'assets/logo.png');
      expect(config.splash!.color, '#FFFFFF');
      expect(config.brand.hasIcon && config.brand.hasSplash, isTrue);
    });

    test('keeps reading name and package alongside the brand', () async {
      project.write('rename.yaml', '''
app_name: "My App"
package_name: "com.example.my_app"
icon:
  image: assets/logo.png
''');

      final config =
          await RenameYamlLoader(projectRoot: project.path).load();

      expect(config.appName, 'My App');
      expect(config.packageName, 'com.example.my_app');
      expect(config.hasRenameChange, isTrue);
      expect(config.icon, isNotNull);
      expect(config.splash, isNull);
    });

    test('reports a typo inside icon as a parse error', () async {
      project.write('rename.yaml', 'icon:\n  imge: assets/logo.png\n');

      expect(
        RenameYamlLoader(projectRoot: project.path).load(),
        throwsA(
          isA<RenameYamlParseException>()
              .having((e) => e.message, 'message', contains('icon.imge')),
        ),
      );
    });

    test('still rejects a file with nothing to apply', () async {
      project.write('rename.yaml', 'unrelated: true\n');

      expect(
        RenameYamlLoader(projectRoot: project.path).load(),
        throwsA(isA<RenameYamlParseException>()),
      );
    });
  });

  group('FlavorYamlLoader.loadBrand', () {
    test('is empty when the file has no brand content', () async {
      project.write('flavor.yaml', _flavorBase);

      final loader = FlavorYamlLoader(projectRoot: project.path);
      final brand = await loader.loadBrand();

      expect(brand.isEmpty, isTrue);
      expect((await loader.load()).map((f) => f.name), ['dev', 'prod']);
    });

    test('merges per-flavor overrides over the shared brand', () async {
      project.write('flavor.yaml', '''
brand:
  icon:
    image: assets/logo.png
    remove_alpha_ios: true
  splash:
    color: "#FFFFFF"
    image: assets/logo.png
${_flavorBase.replaceFirst('''
    ios:
      bundleId: "com.example.app.dev"
''', '''
    ios:
      bundleId: "com.example.app.dev"
    icon:
      image: assets/logo_dev.png
    splash:
      color: "#FFE0B2"
''')}''');

      final brand =
          await FlavorYamlLoader(projectRoot: project.path).loadBrand();

      final dev = brand.resolve('dev');
      expect(dev.icon!.image, 'assets/logo_dev.png');
      expect(dev.icon!.removeAlphaIos, isTrue);
      expect(dev.splash!.color, '#FFE0B2');
      expect(dev.splash!.image, 'assets/logo.png');

      final prod = brand.resolve('prod');
      expect(prod.icon!.image, 'assets/logo.png');
      expect(prod.splash!.color, '#FFFFFF');
      expect(brand.overrides.keys, ['dev']);
    });

    test('a flavor can add icon/splash without a shared brand', () async {
      project.write(
        'flavor.yaml',
        _flavorBase.replaceFirst('''
    ios:
      bundleId: "com.example.app.dev"
''', '''
    ios:
      bundleId: "com.example.app.dev"
    icon:
      image: assets/logo_dev.png
'''),
      );

      final brand =
          await FlavorYamlLoader(projectRoot: project.path).loadBrand();

      expect(brand.resolve('dev').hasIcon, isTrue);
      expect(brand.resolve('prod').isEmpty, isTrue);
    });

    test('rejects unknown keys under brand', () async {
      project.write('flavor.yaml', 'brand:\n  logo: a.png\n$_flavorBase');

      expect(
        FlavorYamlLoader(projectRoot: project.path).loadBrand(),
        throwsA(
          isA<FlavorYamlParseException>()
              .having((e) => e.message, 'message', contains('brand.logo')),
        ),
      );
    });

    test('rejects a typo in a flavor override with the flavor path', () async {
      project.write(
        'flavor.yaml',
        _flavorBase.replaceFirst('''
    ios:
      bundleId: "com.example.app.dev"
''', '''
    ios:
      bundleId: "com.example.app.dev"
    splash:
      colour: "#FFFFFF"
'''),
      );

      expect(
        FlavorYamlLoader(projectRoot: project.path).load(),
        throwsA(
          isA<FlavorYamlParseException>().having(
            (e) => e.message,
            'message',
            contains('flavors.dev.splash.colour'),
          ),
        ),
      );
    });
  });

  group('RenameToFlavorConverter', () {
    test('output is unchanged when there is no icon or splash', () {
      final yaml = RenameToFlavorConverter.convertToYamlString(
        const RenameConfig(appName: 'My App', packageName: 'com.example.app'),
      );

      expect(yaml, isNot(contains('brand:')));
      expect(yaml, startsWith('# Converted from rename configuration'));
      expect(yaml, contains('flavors:\n  dev:'));
    });

    test('carries the icon and splash into the brand section', () async {
      final yaml = RenameToFlavorConverter.convertToYamlString(
        const RenameConfig(
          appName: 'My App',
          packageName: 'com.example.app',
          icon: IconConfig(image: 'assets/logo.png', removeAlphaIos: true),
          splash: SplashConfig(
            color: '#FFFFFF',
            android12: Android12SplashConfig(color: '#000000'),
          ),
        ),
      );
      expect(yaml, contains('brand:\n  icon:\n    image: "assets/logo.png"'));

      project.write('flavor.yaml', yaml);
      final loader = FlavorYamlLoader(projectRoot: project.path);
      final brand = await loader.loadBrand();

      expect(brand.shared.icon!.image, 'assets/logo.png');
      expect(brand.shared.icon!.removeAlphaIos, isTrue);
      expect(brand.shared.splash!.color, '#FFFFFF');
      expect(brand.shared.splash!.android12!.color, '#000000');
      expect((await loader.load()).map((f) => f.name), ['dev', 'prod']);
    });

    test('convertAndSave keeps the brand when rename.yaml is removed',
        () async {
      project.write('rename.yaml', '''
app_name: "My App"
package_name: "com.example.app"
icon:
  image: assets/logo.png
''');

      await RenameToFlavorConverter(projectRoot: project.path).convertAndSave();

      expect(project.exists('rename.yaml'), isFalse);
      final brand =
          await FlavorYamlLoader(projectRoot: project.path).loadBrand();
      expect(brand.shared.icon!.image, 'assets/logo.png');
    });
  });

  test('an empty RenameConfig has nothing to apply', () {
    expect(const RenameConfig().hasAnyChange, isFalse);
    expect(const RenameConfig().hasRenameChange, isFalse);
  });
}
