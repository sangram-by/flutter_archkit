import 'package:image/image.dart' as img;

import '../brand_config.dart';
import 'asset_files.dart';
import 'brand_image.dart';

/// Writes Android launcher icons (legacy and adaptive) into a `res` folder.
///
/// [resRoot] is relative to the project root, for example
/// `android/app/src/main/res` or `android/app/src/dev/res` for a flavor.
class AndroidIconWriter {
  AndroidIconWriter({
    required this.projectRoot,
    required this.resRoot,
    required this.warn,
  });

  final String projectRoot;
  final String resRoot;
  final void Function(String message) warn;

  /// Launcher icon sizes in pixels, per density.
  static const legacySizes = {
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
  };

  /// Adaptive layer sizes in pixels, per density (108dp at each density).
  static const adaptiveSizes = {
    'mdpi': 108,
    'hdpi': 162,
    'xhdpi': 216,
    'xxhdpi': 324,
    'xxxhdpi': 432,
  };

  /// Adaptive foreground and monochrome content is inset by this many dp on
  /// each side of the 108dp layer, so the logo stays inside the area Android
  /// keeps visible under every launcher mask. Not configurable in YAML.
  static const adaptiveInsetDp = 16;
  static const _adaptiveLayerDp = 108;

  void write(IconConfig icon) {
    final legacy = icon.androidImage ?? icon.image;
    if (legacy != null) {
      final source = loadBrandImage(projectRoot, legacy);
      checkIconSource(source, legacy, warn);
      for (final entry in legacySizes.entries) {
        writeAssetBytes(
          _base,
          'mipmap-${entry.key}/ic_launcher.png',
          img.encodePng(fitOnSquare(source, entry.value)),
        );
      }
    } else {
      warn('⚠️  No Android icon image set, so the launcher icon was not '
          'changed. Set "image" or "android_image".');
    }

    if (icon.hasAdaptive) _writeAdaptive(icon);
  }

  void _writeAdaptive(IconConfig icon) {
    final contentFraction =
        (_adaptiveLayerDp - 2 * adaptiveInsetDp) / _adaptiveLayerDp;

    final foreground = loadBrandImage(projectRoot, icon.adaptiveForeground!);
    checkIconSource(foreground, icon.adaptiveForeground!, warn);
    for (final entry in adaptiveSizes.entries) {
      writeAssetBytes(
        _base,
        'drawable-${entry.key}/ic_launcher_foreground.png',
        img.encodePng(
          fitOnSquare(foreground, entry.value, fraction: contentFraction),
        ),
      );
    }

    final monochrome = icon.adaptiveMonochrome;
    if (monochrome != null) {
      final mono = loadBrandImage(projectRoot, monochrome);
      for (final entry in adaptiveSizes.entries) {
        writeAssetBytes(
          _base,
          'drawable-${entry.key}/ic_launcher_monochrome.png',
          img.encodePng(
            fitOnSquare(mono, entry.value, fraction: contentFraction),
          ),
        );
      }
    }

    final background = icon.adaptiveBackground!;
    final String backgroundRef;
    if (isHexColor(background)) {
      // Older tools define this color in values/colors.xml. Two definitions
      // in one folder fail the build, so the old one goes.
      removeDuplicateColor(
        _base,
        'ic_launcher_background',
        exceptFile: 'ic_launcher_background.xml',
      );
      writeAssetText(
        _base,
        'values/ic_launcher_background.xml',
        _colorResource(androidColor(background)),
      );
      backgroundRef = '@color/ic_launcher_background';
    } else {
      final image = loadBrandImage(projectRoot, background);
      for (final entry in adaptiveSizes.entries) {
        writeAssetBytes(
          _base,
          'drawable-${entry.key}/ic_launcher_background.png',
          img.encodePng(fitOnSquare(image, entry.value)),
        );
      }
      backgroundRef = '@drawable/ic_launcher_background';
    }

    writeAssetText(
      _base,
      'mipmap-anydpi-v26/ic_launcher.xml',
      _adaptiveXml(
        backgroundRef: backgroundRef,
        hasMonochrome: monochrome != null,
        minSdk: icon.minSdkAndroid,
      ),
    );
  }

  String get _base => '$projectRoot/$resRoot';

  static String _colorResource(String color) => '''
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">$color</color>
</resources>
''';

  static String _adaptiveXml({
    required String backgroundRef,
    required bool hasMonochrome,
    int? minSdk,
  }) {
    final minSdkNote =
        minSdk == null ? '' : '<!-- min_sdk_android: $minSdk -->\n';
    final mono = hasMonochrome
        ? '    <monochrome android:drawable="@drawable/ic_launcher_monochrome"/>\n'
        : '';
    return '''
<?xml version="1.0" encoding="utf-8"?>
$minSdkNote<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="$backgroundRef"/>
    <foreground android:drawable="@drawable/ic_launcher_foreground"/>
$mono</adaptive-icon>
''';
  }
}
