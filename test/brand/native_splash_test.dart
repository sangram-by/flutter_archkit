import 'dart:convert';
import 'dart:io';

import 'package:flutter_archkit/src/brand/brand_config.dart';
import 'package:flutter_archkit/src/brand/native/android_splash.dart';
import 'package:flutter_archkit/src/brand/native/ios_splash.dart';
import 'package:image/image.dart' as img;
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

const _res = 'android/app/src/main/res';

void main() {
  late TestProject project;

  setUp(() => project = TestProject.create());

  tearDown(() => project.delete());

  group('Android splash', () {
    AndroidSplashWriter writer([String resRoot = _res]) =>
        AndroidSplashWriter(projectRoot: project.path, resRoot: resRoot);

    test('writes the launch background with color, logo and branding', () {
      writer().write(const SplashConfig(
        color: '#1E78DC',
        image: 'assets/logo.png',
        branding: 'assets/logo_dev.png',
        brandingBottomPadding: 20,
      ));

      final xml = project.read('$_res/drawable/launch_background.xml');
      expect(xml, contains('android:color="#FF1E78DC"'));
      expect(xml, contains('@drawable/launch_image'));
      expect(xml, contains('@drawable/launch_branding'));
      expect(xml, contains('android:bottom="20dp"'));
      expect(project.exists('$_res/drawable-nodpi/launch_image.png'), isTrue);
    });

    test('also replaces drawable-v21, which the Flutter template ships', () {
      writer().write(const SplashConfig(color: '#1E78DC'));

      expect(
        project.read('$_res/drawable-v21/launch_background.xml'),
        project.read('$_res/drawable/launch_background.xml'),
      );
      expect(
        project.read('$_res/drawable-v21/launch_background.xml'),
        contains('#FF1E78DC'),
      );
    });

    test('removes density and night files left by other tools', () {
      for (final folder in [
        'drawable-xxhdpi',
        'drawable-night-xxhdpi',
        'drawable-night-hdpi',
      ]) {
        project.write('$_res/$folder/android12splash.png', 'old');
      }
      project.write('$_res/drawable-night-v21/launch_background.xml', 'old');
      project.write('$_res/drawable-night/launch_background.xml', 'old');

      writer().write(
          const SplashConfig(color: '#1E78DC', image: 'assets/logo.png'));

      expect(
          project.exists('$_res/drawable-nodpi/android12splash.png'), isTrue);
      expect(
          project.exists('$_res/drawable-xxhdpi/android12splash.png'), isFalse);
      expect(project.exists('$_res/drawable-night-xxhdpi/android12splash.png'),
          isFalse);
      expect(project.exists('$_res/drawable-night-hdpi/android12splash.png'),
          isFalse);
      // No dark variant is configured, so the old night backgrounds go.
      expect(project.exists('$_res/drawable-night-v21/launch_background.xml'),
          isFalse);
      expect(project.exists('$_res/drawable-night/launch_background.xml'),
          isFalse);
    });

    test('writes the dark background to drawable-night and night-v21', () {
      writer()
          .write(const SplashConfig(color: '#1E78DC', darkColor: '#0B2A4F'));

      for (final folder in ['drawable-night', 'drawable-night-v21']) {
        expect(
          project.read('$_res/$folder/launch_background.xml'),
          contains('#FF0B2A4F'),
        );
      }
    });

    test('a flavor also clears shadowing files in main', () {
      project.write('$_res/drawable-xxhdpi/android12splash.png', 'old');

      writer('android/app/src/dev/res').write(
          const SplashConfig(color: '#1E78DC', image: 'assets/logo.png'));

      expect(
          project.exists('$_res/drawable-xxhdpi/android12splash.png'), isFalse);
      expect(
        project.exists(
            'android/app/src/dev/res/drawable-nodpi/android12splash.png'),
        isTrue,
      );
    });

    test('writes a night background only when a dark color or image is set',
        () {
      writer().write(const SplashConfig(color: '#1E78DC'));
      expect(project.exists('$_res/drawable-night/launch_background.xml'),
          isFalse);

      writer()
          .write(const SplashConfig(color: '#1E78DC', darkColor: '#0B2A4F'));
      final night = project.read('$_res/drawable-night/launch_background.xml');
      expect(night, contains('android:color="#FF0B2A4F"'));
    });

    test('sets LaunchTheme and adds NormalTheme when styles.xml is missing',
        () {
      writer().write(const SplashConfig(color: '#1E78DC', fullscreen: true));

      final styles = project.read('$_res/values/styles.xml');
      expect(styles, contains('name="LaunchTheme"'));
      expect(styles,
          contains('android:windowBackground">@drawable/launch_background'));
      expect(styles, contains('android:windowFullscreen">true'));
      expect(styles, contains('name="NormalTheme"'));
    });

    test('updates LaunchTheme in an existing styles.xml and keeps the rest',
        () {
      project.write('$_res/values/styles.xml', '''
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="LaunchTheme" parent="@android:style/Theme.Light.NoTitleBar">
        <item name="android:windowBackground">@drawable/old</item>
        <item name="custom">yes</item>
    </style>
    <style name="Keep" parent="@android:style/Theme">
        <item name="android:colorPrimary">#000000</item>
    </style>
</resources>
''');

      writer().write(const SplashConfig(color: '#1E78DC'));

      final styles = project.read('$_res/values/styles.xml');
      expect(styles,
          contains('android:windowBackground">@drawable/launch_background'));
      expect(styles, isNot(contains('@drawable/old')));
      expect(styles, contains('name="custom">yes'));
      expect(styles, contains('name="Keep"'));
      expect(styles, contains('android:colorPrimary">#000000'));
    });

    test('writes Android 12 splash attributes and a padded icon', () {
      writer().write(const SplashConfig(
        color: '#1E78DC',
        image: 'assets/logo.png',
        darkColor: '#0B2A4F',
        autoPad: true,
      ));

      final v31 = project.read('$_res/values-v31/styles.xml');
      expect(v31, contains('android:windowSplashScreenBackground">#FF1E78DC'));
      expect(v31, contains('@drawable/android12splash'));

      final padded = img.decodeImage(
        File(project.file('$_res/drawable-nodpi/android12splash.png'))
            .readAsBytesSync(),
      )!;
      expect(padded.width, 1152);

      final night = project.read('$_res/values-night-v31/styles.xml');
      expect(
          night, contains('android:windowSplashScreenBackground">#FF0B2A4F'));
    });

    test('uses the Android 12 override colors and images', () {
      writer().write(const SplashConfig(
        color: '#1E78DC',
        image: 'assets/logo.png',
        android12: Android12SplashConfig(color: '#00FF00'),
      ));

      final v31 = project.read('$_res/values-v31/styles.xml');
      expect(v31, contains('android:windowSplashScreenBackground">#FF00FF00'));
    });
  });

  group('iOS launch screen', () {
    IosSplashWriter writer(String suffix) =>
        IosSplashWriter(projectRoot: project.path, suffix: suffix);

    test('writes a flavor storyboard, image sets and dark variants', () {
      final name = writer('Dev').write(const SplashConfig(
        color: '#1E78DC',
        image: 'assets/logo.png',
        darkColor: '#0B2A4F',
        darkImage: 'assets/logo.png',
        iosContentMode: 'scaleAspectFit',
      ));

      expect(name, 'LaunchScreenDev.storyboard');
      final storyboard =
          project.read('ios/Runner/Base.lproj/LaunchScreenDev.storyboard');
      expect(storyboard, contains('image="LaunchBackgroundDev"'));
      expect(storyboard, contains('image="LaunchImageDev"'));
      expect(storyboard, contains('contentMode="scaleAspectFit"'));

      const catalog = 'ios/Runner/Assets.xcassets';
      expect(
        project.exists(
            '$catalog/LaunchBackgroundDev.imageset/LaunchBackgroundDevDark.png'),
        isTrue,
      );
      expect(
        project.read('$catalog/LaunchImageDev.imageset/Contents.json'),
        contains('luminosity'),
      );
      final threeX = img.decodeImage(File(project.file(
        '$catalog/LaunchImageDev.imageset/LaunchImageDev@3x.png',
      )).readAsBytesSync())!;
      expect(threeX.width, 504);
    });

    test('writes the default LaunchScreen without a logo when no image is set',
        () {
      final name = writer('').write(const SplashConfig(color: '#FFFFFF'));

      expect(name, 'LaunchScreen.storyboard');
      final storyboard =
          project.read('ios/Runner/Base.lproj/LaunchScreen.storyboard');
      expect(storyboard, isNot(contains('id="archkitLogo"')));
      expect(
        project.exists('ios/Runner/Assets.xcassets/LaunchImage.imageset'),
        isFalse,
      );
      expect(
        project.exists(
            'ios/Runner/Assets.xcassets/LaunchBackground.imageset/Contents.json'),
        isTrue,
      );
    });

    test('background contents are valid JSON', () {
      writer('').write(const SplashConfig(color: '#1E78DC'));

      final contents = jsonDecode(project.read(
        'ios/Runner/Assets.xcassets/LaunchBackground.imageset/Contents.json',
      )) as Map;
      expect(contents['images'], isNotEmpty);
    });
  });
}
