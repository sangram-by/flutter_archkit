import 'package:flutter_archkit/src/brand/brand_config.dart';
import 'package:flutter_archkit/src/brand/brand_exceptions.dart';
import 'package:flutter_archkit/src/brand/brand_target.dart';
import 'package:flutter_archkit/src/brand/brand_validator.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  late TestProject project;
  late BrandValidator validator;

  setUp(() {
    project = TestProject.create();
    validator = BrandValidator(projectRoot: project.path);
  });
  tearDown(() => project.delete());

  BrandTarget target(
    BrandConfig brand, {
    String? flavor,
  }) =>
      BrandTarget(flavor: flavor, brand: brand);

  Matcher problem(String text) => throwsA(
        isA<BrandConfigException>()
            .having((e) => e.message, 'message', contains(text)),
      );

  test('accepts a complete, valid configuration', () {
    expect(
      () => validator.validate([
        target(const BrandConfig(
          icon: IconConfig(
            image: 'assets/logo.png',
            adaptiveBackground: '#FFFFFF',
            adaptiveForeground: 'assets/logo.png',
          ),
          splash: SplashConfig(
            color: '#FFFFFF',
            image: 'assets/logo.png',
            gravity: 'center|fill_horizontal',
            iosContentMode: 'scaleAspectFit',
            scaling: 0.8,
            autoPad: true,
          ),
        )),
      ]),
      returnsNormally,
    );
  });

  test('the adaptive background may be an image', () {
    expect(
      () => validator.validate([
        target(const BrandConfig(
          icon: IconConfig(
            image: 'assets/logo.png',
            adaptiveBackground: 'assets/logo_dev.png',
            adaptiveForeground: 'assets/logo.png',
          ),
        )),
      ]),
      returnsNormally,
    );
  });

  test('reports a missing image file', () {
    expect(
      () => validator.validate([
        target(const BrandConfig(icon: IconConfig(image: 'assets/nope.png'))),
      ]),
      problem('icon.image: file not found at "assets/nope.png"'),
    );
  });

  test('requires some image for an icon', () {
    expect(
      () => validator.validate([
        target(const BrandConfig(icon: IconConfig(removeAlphaIos: true))),
      ]),
      problem('icon needs an "image"'),
    );
  });

  test('adaptive background and foreground must come as a pair', () {
    expect(
      () => validator.validate([
        target(const BrandConfig(
          icon: IconConfig(
            image: 'assets/logo.png',
            adaptiveBackground: '#FFFFFF',
          ),
        )),
      ]),
      problem('must be set together'),
    );
  });

  test('rejects invalid colors, scaling, gravity, and content mode', () {
    try {
      validator.validate([
        target(const BrandConfig(
          splash: SplashConfig(
            color: 'white',
            darkColor: '#12',
            scaling: 1.5,
            gravity: 'middle',
            iosContentMode: 'stretch',
            brandingMode: 'top',
          ),
        )),
      ]);
      fail('expected a BrandConfigException');
    } on BrandConfigException catch (e) {
      expect(e.message, contains('splash.color: "white"'));
      expect(e.message, contains('splash.dark_color: "#12"'));
      expect(e.message, contains('splash.scaling'));
      expect(e.message, contains('splash.gravity "middle"'));
      expect(e.message, contains('splash.ios_content_mode "stretch"'));
      expect(e.message, contains('splash.branding_mode "top"'));
      expect(e.message, contains('Found 6 problems'));
    }
  });

  test('auto_pad needs an image to pad', () {
    expect(
      () => validator.validate([
        target(const BrandConfig(
          splash: SplashConfig(color: '#FFFFFF', autoPad: true),
        )),
      ]),
      problem('splash.auto_pad needs'),
    );
  });

  test('rejects an icon with both platforms disabled', () {
    expect(
      () => validator.validate([
        target(const BrandConfig(
          icon: IconConfig(
            image: 'assets/logo.png',
            android: false,
            ios: false,
          ),
        )),
      ]),
      problem('both "android" and "ios" disabled'),
    );
  });

  test('prefixes problems with the flavor name', () {
    expect(
      () => validator.validate([
        target(
          const BrandConfig(icon: IconConfig(image: 'missing.png')),
          flavor: 'dev',
        ),
      ]),
      problem('[dev] icon.image'),
    );
  });

  test('only checks the steps that will run', () {
    final broken = target(const BrandConfig(
      icon: IconConfig(image: 'missing.png'),
      splash: SplashConfig(color: '#FFFFFF'),
    ));

    expect(
      () => validator.validate([broken], checkIcon: false),
      returnsNormally,
    );
    expect(() => validator.validate([broken]), throwsA(isA<BrandConfigException>()));
  });
}
