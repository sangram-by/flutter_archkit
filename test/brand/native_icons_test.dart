import 'dart:convert';
import 'dart:io';

import 'package:flutter_archkit/src/brand/brand_config.dart';
import 'package:flutter_archkit/src/brand/native/android_icons.dart';
import 'package:flutter_archkit/src/brand/native/ios_icons.dart';
import 'package:image/image.dart' as img;
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

img.Image _decode(String path) =>
    img.decodeImage(File(path).readAsBytesSync())!;

void main() {
  late TestProject project;
  late List<String> warnings;

  setUp(() {
    project = TestProject.create();
    warnings = [];
  });

  tearDown(() => project.delete());

  group('Android launcher icons', () {
    AndroidIconWriter writer([String resRoot = 'android/app/src/main/res']) =>
        AndroidIconWriter(
          projectRoot: project.path,
          resRoot: resRoot,
          warn: warnings.add,
        );

    test('writes the legacy launcher icon at every density size', () {
      writer().write(const IconConfig(image: 'assets/logo.png'));

      const sizes = {
        'mdpi': 48,
        'hdpi': 72,
        'xhdpi': 96,
        'xxhdpi': 144,
        'xxxhdpi': 192,
      };
      for (final entry in sizes.entries) {
        final image = _decode(project.file(
          'android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png',
        ));
        expect(image.width, entry.value, reason: entry.key);
        expect(image.height, entry.value, reason: entry.key);
      }
    });

    test('keeps the adaptive foreground inside the safe zone', () {
      writer().write(const IconConfig(
        image: 'assets/logo.png',
        adaptiveBackground: '#1E78DC',
        adaptiveForeground: 'assets/logo.png',
      ));

      final foreground = _decode(project.file(
        'android/app/src/main/res/drawable-xxxhdpi/ic_launcher_foreground.png',
      ));
      expect(foreground.width, 432);
      // 16dp of each 108dp layer is left empty: 64px at xxxhdpi.
      expect(foreground.getPixel(5, 5).a, 0);
      expect(foreground.getPixel(216, 216).a, 255);
    });

    test('writes a hex background as a color resource and the adaptive XML',
        () {
      writer().write(const IconConfig(
        image: 'assets/logo.png',
        adaptiveBackground: '#1E78DC',
        adaptiveForeground: 'assets/logo.png',
        adaptiveMonochrome: 'assets/logo.png',
      ));

      final color = project.read(
        'android/app/src/main/res/values/ic_launcher_background.xml',
      );
      expect(color, contains('#FF1E78DC'));

      final xml = project.read(
        'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
      );
      expect(xml, contains('@color/ic_launcher_background'));
      expect(xml, contains('@drawable/ic_launcher_foreground'));
      expect(xml, contains('@drawable/ic_launcher_monochrome'));
      expect(
        project.exists(
          'android/app/src/main/res/drawable-xxxhdpi/ic_launcher_monochrome.png',
        ),
        isTrue,
      );
    });

    test('removes an older duplicate ic_launcher_background color', () {
      const res = 'android/app/src/main/res';
      project.write('$res/values/colors.xml', '''
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#1E78DC</color>
</resources>
''');

      writer().write(const IconConfig(
        image: 'assets/logo.png',
        adaptiveBackground: '#FF0000',
        adaptiveForeground: 'assets/logo.png',
      ));

      expect(project.exists('$res/values/colors.xml'), isFalse);
      expect(
        project.read('$res/values/ic_launcher_background.xml'),
        contains('#FFFF0000'),
      );
    });

    test('keeps other colors when removing the duplicate', () {
      const res = 'android/app/src/main/res';
      project.write('$res/values/colors.xml', '''
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="brand">#123456</color>
    <color name="ic_launcher_background">#1E78DC</color>
</resources>
''');

      writer().write(const IconConfig(
        image: 'assets/logo.png',
        adaptiveBackground: '#FF0000',
        adaptiveForeground: 'assets/logo.png',
      ));

      final colors = project.read('$res/values/colors.xml');
      expect(colors, contains('name="brand"'));
      expect(colors, isNot(contains('ic_launcher_background')));
    });

    test('writes a path background as a drawable', () {
      writer().write(const IconConfig(
        image: 'assets/logo.png',
        adaptiveBackground: 'assets/logo.png',
        adaptiveForeground: 'assets/logo.png',
      ));

      expect(
        project.exists(
          'android/app/src/main/res/drawable-xxxhdpi/ic_launcher_background.png',
        ),
        isTrue,
      );
      expect(
        project
            .read('android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml'),
        contains('@drawable/ic_launcher_background'),
      );
    });

    test('writes into the flavor res folder', () {
      writer('android/app/src/dev/res').write(
        const IconConfig(image: 'assets/logo_dev.png'),
      );

      expect(
        project.exists('android/app/src/dev/res/mipmap-hdpi/ic_launcher.png'),
        isTrue,
      );
      expect(
        project.exists('android/app/src/main/res/mipmap-hdpi/ic_launcher.png'),
        isFalse,
      );
    });

    test('warns and writes nothing without an image', () {
      writer().write(const IconConfig(adaptiveBackground: '#FFFFFF'));

      expect(warnings.join('\n'), contains('No Android icon image set'));
      expect(
        project.exists('android/app/src/main/res/mipmap-mdpi/ic_launcher.png'),
        isFalse,
      );
    });
  });

  group('iOS app icon', () {
    IosIconWriter writer() =>
        IosIconWriter(projectRoot: project.path, warn: warnings.add);

    test('writes the standard set with a matching Contents.json', () {
      final wrote = writer().write(
        const IconConfig(image: 'assets/logo.png'),
        setName: 'AppIcon',
      );

      expect(wrote, isTrue);
      final set = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
      final contents = jsonDecode(project.read('$set/Contents.json')) as Map;
      final images = (contents['images'] as List).cast<Map>();
      expect(images, hasLength(18));

      for (final entry in images) {
        expect(
          project.exists('$set/${entry['filename']}'),
          isTrue,
          reason: '${entry['filename']} is listed but missing',
        );
      }

      final twoX = _decode(project.file('$set/Icon-App-83.5x83.5@2x.png'));
      expect(twoX.width, 167);
      final marketing = _decode(project.file('$set/Icon-App-1024x1024@1x.png'));
      expect(marketing.width, 1024);
    });

    test('flattens the marketing icon when remove_alpha_ios is set', () {
      writer().write(
        const IconConfig(
          image: 'assets/logo.png',
          removeAlphaIos: true,
          iosBackgroundColor: '#FFFFFF',
        ),
        setName: 'AppIcon',
      );

      final marketing = _decode(project.file(
        'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png',
      ));
      expect(marketing.hasAlpha, isFalse);
    });

    test('keeps transparency when remove_alpha_ios is not set', () {
      writer().write(
        const IconConfig(image: 'assets/logo.png'),
        setName: 'AppIcon',
      );

      final marketing = _decode(project.file(
        'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png',
      ));
      expect(marketing.hasAlpha, isTrue);
    });

    test('writes a flavor set with its own name', () {
      writer().write(
        const IconConfig(image: 'assets/logo_dev.png'),
        setName: 'AppIcon-dev',
      );

      expect(
        project.exists(
            'ios/Runner/Assets.xcassets/AppIcon-dev.appiconset/Contents.json'),
        isTrue,
      );
    });

    test('returns false without writing when there is no image', () {
      final wrote = writer().write(
        const IconConfig(removeAlphaIos: true),
        setName: 'AppIcon',
      );

      expect(wrote, isFalse);
      expect(warnings.join('\n'), contains('No iOS icon image set'));
      expect(project.exists('ios/Runner/Assets.xcassets/AppIcon.appiconset'),
          isFalse);
    });
  });
}
