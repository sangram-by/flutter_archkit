import 'package:flutter_archkit/src/brand/brand_config.dart';
import 'package:flutter_archkit/src/brand/brand_exceptions.dart';
import 'package:flutter_archkit/src/brand/brand_yaml_parser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

Matcher _configError(String text) => throwsA(
      isA<BrandConfigException>()
          .having((e) => e.message, 'message', contains(text)),
    );

void main() {
  group('BrandYamlParser', () {
    test('parses an icon section', () {
      final icon = BrandYamlParser.parseIcon(loadYaml('''
image: assets/logo.png
adaptive_background: "#FFFFFF"
adaptive_foreground: assets/fg.png
min_sdk_android: 23
remove_alpha_ios: true
web: true
'''))!;

      expect(icon.image, 'assets/logo.png');
      expect(icon.adaptiveBackground, '#FFFFFF');
      expect(icon.adaptiveForeground, 'assets/fg.png');
      expect(icon.minSdkAndroid, 23);
      expect(icon.removeAlphaIos, isTrue);
      expect(icon.web, isTrue);
      expect(icon.hasAdaptive, isTrue);
      expect(icon.androidEnabled, isTrue);
    });

    test('parses a splash section including android_12', () {
      final splash = BrandYamlParser.parseSplash(loadYaml('''
color: "#FFFFFF"
image: assets/logo.png
dark_color: "#111111"
gravity: center
fullscreen: true
scaling: 0.5
auto_pad: true
android_12:
  color: "#EEEEEE"
  icon_background_color: "#000000"
'''))!;

      expect(splash.color, '#FFFFFF');
      expect(splash.darkColor, '#111111');
      expect(splash.fullscreen, isTrue);
      expect(splash.scaling, 0.5);
      expect(splash.autoPadEnabled, isTrue);
      expect(splash.android12!.color, '#EEEEEE');
      expect(splash.android12!.iconBackgroundColor, '#000000');
    });

    test('returns null for a missing section', () {
      expect(BrandYamlParser.parseIcon(null), isNull);
      expect(BrandYamlParser.parseSplash(null), isNull);
    });

    test('reports unknown keys with their full path', () {
      expect(
        () => BrandYamlParser.parseIcon(loadYaml('imge: a.png')),
        _configError('icon.imge'),
      );
      expect(
        () => BrandYamlParser.parseSplash(
          loadYaml('android_12:\n  colour: "#FFF"'),
          path: 'brand.splash',
        ),
        _configError('brand.splash.android_12.colour'),
      );
    });

    test('reports wrongly typed values', () {
      expect(
        () => BrandYamlParser.parseSplash(loadYaml('color: 123')),
        _configError('splash.color'),
      );
      expect(
        () => BrandYamlParser.parseSplash(loadYaml('fullscreen: "yes"')),
        _configError('splash.fullscreen'),
      );
      expect(
        () => BrandYamlParser.parseIcon(loadYaml('min_sdk_android: high')),
        _configError('icon.min_sdk_android'),
      );
      expect(
        () => BrandYamlParser.parseIcon('just a string'),
        _configError('must be a map'),
      );
    });

    test('parseFrom reads icon and splash under a prefix', () {
      final brand = BrandYamlParser.parseFrom(
        loadYaml('icon:\n  image: a.png\nsplash:\n  color: "#FFFFFF"')
            as YamlMap,
        path: 'flavors.dev',
      );
      expect(brand.hasIcon, isTrue);
      expect(brand.hasSplash, isTrue);

      expect(
        () => BrandYamlParser.parseFrom(
          loadYaml('icon:\n  bad: 1') as YamlMap,
          path: 'flavors.dev',
        ),
        _configError('flavors.dev.icon.bad'),
      );
    });
  });

  group('merge', () {
    test('override keys win and absent keys keep the base value', () {
      const base = SplashConfig(
        color: '#FFFFFF',
        image: 'assets/logo.png',
        android12: Android12SplashConfig(color: '#111111', image: 'a12.png'),
      );
      const override = SplashConfig(
        color: '#FFE0B2',
        android12: Android12SplashConfig(iconBackgroundColor: '#000000'),
      );

      final merged = base.merge(override);

      expect(merged.color, '#FFE0B2');
      expect(merged.image, 'assets/logo.png');
      expect(merged.android12!.color, '#111111');
      expect(merged.android12!.image, 'a12.png');
      expect(merged.android12!.iconBackgroundColor, '#000000');
    });

    test('merging null returns the same values', () {
      const icon = IconConfig(image: 'a.png');
      expect(icon.merge(null), icon);
      expect(const BrandConfig(icon: icon).merge(null).icon, icon);
    });

    test('BrandConfig merges each section independently', () {
      const shared = BrandConfig(
        icon: IconConfig(image: 'a.png', removeAlphaIos: true),
        splash: SplashConfig(color: '#FFFFFF'),
      );
      const override = BrandConfig(icon: IconConfig(image: 'dev.png'));

      final merged = shared.merge(override);

      expect(merged.icon!.image, 'dev.png');
      expect(merged.icon!.removeAlphaIos, isTrue);
      expect(merged.splash!.color, '#FFFFFF');
    });

    test('an override can add a section the base does not have', () {
      const override = BrandConfig(splash: SplashConfig(color: '#000000'));
      final merged = BrandConfig.empty.merge(override);
      expect(merged.hasSplash, isTrue);
      expect(merged.hasIcon, isFalse);
    });
  });

  group('toYamlLines', () {
    const brand = BrandConfig(
      icon: IconConfig(image: 'a.png', removeAlphaIos: true),
      splash: SplashConfig(
        color: '#FFFFFF',
        android12: Android12SplashConfig(color: '#000000'),
      ),
    );

    test('renders nested sections', () {
      expect(brand.toYamlLines(), [
        'icon:',
        '  image: "a.png"',
        '  remove_alpha_ios: true',
        'splash:',
        '  color: "#FFFFFF"',
        '  android_12:',
        '    color: "#000000"',
      ]);
    });

    test('honors the indent', () {
      expect(brand.toYamlLines(indent: 2).first, '  icon:');
    });

    test('is empty when there is nothing to write', () {
      expect(BrandConfig.empty.toYamlLines(), isEmpty);
    });

    test('round-trips through the parser', () {
      final yaml = loadYaml(brand.toYamlLines().join('\n')) as YamlMap;
      final parsed = BrandYamlParser.parseFrom(yaml);
      expect(parsed.icon, brand.icon);
      expect(parsed.splash, brand.splash);
    });

    test('escapes quotes and backslashes in strings', () {
      const tricky = BrandConfig(icon: IconConfig(image: r'a\"b.png'));
      final yaml = loadYaml(tricky.toYamlLines().join('\n')) as YamlMap;
      expect(BrandYamlParser.parseFrom(yaml).icon!.image, r'a\"b.png');
    });
  });
}
