import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../brand_config.dart';
import '../splash_image_padder.dart';
import 'asset_files.dart';
import 'brand_image.dart';

/// Writes the Android native splash: launch drawables, the `LaunchTheme`
/// style, and the Android 12+ splash theme.
///
/// [resRoot] is relative to the project root (`android/app/src/main/res`, or
/// `android/app/src/<flavor>/res` for a flavor).
class AndroidSplashWriter {
  AndroidSplashWriter({
    required this.projectRoot,
    required this.resRoot,
  });

  final String projectRoot;
  final String resRoot;

  static const _defaultColor = '#FFFFFF';
  static const _nodpi = 'drawable-nodpi';
  static const _parent = '@android:style/Theme.Light.NoTitleBar';

  String get _base => p.join(projectRoot, resRoot);

  void write(SplashConfig splash) {
    final color = splash.color ?? _defaultColor;
    final darkColor = splash.darkColor;
    final a12 = splash.android12;

    final hasImage = _writeImage(splash.image, '$_nodpi/launch_image.png');
    final hasDarkImage =
        _writeImage(splash.darkImage, '$_nodpi/launch_image_dark.png');
    final hasBranding =
        _writeImage(splash.branding, '$_nodpi/launch_branding.png');
    final hasBrandingDark =
        _writeImage(splash.brandingDark, '$_nodpi/launch_branding_dark.png');

    final gravity = splash.gravity ?? 'center';
    final brandingGravity = _brandingGravity(splash.brandingMode);

    // Flutter's template ships a drawable-v21 copy that wins on API 21+, so
    // the light background goes into both folders.
    final lightXml = _layerList(
      color: androidColor(color),
      image: hasImage ? 'launch_image' : null,
      gravity: gravity,
      branding: hasBranding ? 'launch_branding' : null,
      brandingGravity: brandingGravity,
      brandingPadding: splash.brandingBottomPadding,
    );
    _writeText('drawable/launch_background.xml', lightXml);
    _writeText('drawable-v21/launch_background.xml', lightXml);

    // drawable-night-v21 outranks drawable-night on API 21+, so the dark
    // background goes into both. Without a dark variant, leftover night files
    // are removed or they would hide the light splash in dark mode.
    if (darkColor != null || hasDarkImage) {
      final darkXml = _layerList(
        color: androidColor(darkColor ?? color),
        image: hasDarkImage
            ? 'launch_image_dark'
            : (hasImage ? 'launch_image' : null),
        gravity: gravity,
        branding: hasBrandingDark
            ? 'launch_branding_dark'
            : (hasBranding ? 'launch_branding' : null),
        brandingGravity: brandingGravity,
        brandingPadding: splash.brandingBottomPadding,
      );
      _writeText('drawable-night/launch_background.xml', darkXml);
      _writeText('drawable-night-v21/launch_background.xml', darkXml);
    } else {
      deleteAssetFile(_base, 'drawable-night/launch_background.xml');
      deleteAssetFile(_base, 'drawable-night-v21/launch_background.xml');
    }

    final launchItems = <String, String>{
      'android:windowBackground': '@drawable/launch_background',
      if (splash.fullscreen != null)
        'android:windowFullscreen': '${splash.fullscreen}',
    };
    _upsertStyles(
      'values/styles.xml',
      launchItems,
      includeNormalTheme: true,
    );

    // Android 12+ uses its own splash attributes. The icon is the padded or
    // plain Android 12 image, and the background is the Android 12 color.
    final hasA12 = _writeImage(
      a12?.image ?? splash.image,
      '$_nodpi/android12splash.png',
      pad: splash.autoPadEnabled,
      scaling: splash.effectiveScaling,
    );
    final hasA12Dark = _writeImage(
      a12?.darkImage ?? splash.darkImage,
      '$_nodpi/android12splash_dark.png',
      pad: splash.autoPadEnabled,
      scaling: splash.effectiveScaling,
    );

    final a12Items = <String, String>{
      'android:windowBackground': '@drawable/launch_background',
      'android:windowSplashScreenBackground': androidColor(a12?.color ?? color),
      if (hasA12)
        'android:windowSplashScreenAnimatedIcon': '@drawable/android12splash',
      if (a12?.iconBackgroundColor != null)
        'android:windowSplashScreenIconBackgroundColor':
            androidColor(a12!.iconBackgroundColor!),
    };
    _upsertStyles('values-v31/styles.xml', a12Items);

    final hasA12DarkConfig = a12?.darkColor != null ||
        a12?.darkImage != null ||
        darkColor != null ||
        splash.darkImage != null;
    if (hasA12DarkConfig) {
      final darkItems = <String, String>{
        'android:windowBackground': '@drawable/launch_background',
        'android:windowSplashScreenBackground': androidColor(
          a12?.darkColor ?? darkColor ?? a12?.color ?? color,
        ),
        if (hasA12 || hasA12Dark)
          'android:windowSplashScreenAnimatedIcon': hasA12Dark
              ? '@drawable/android12splash_dark'
              : '@drawable/android12splash',
        if (a12?.iconBackgroundColorDark != null)
          'android:windowSplashScreenIconBackgroundColor':
              androidColor(a12!.iconBackgroundColorDark!),
      };
      _upsertStyles('values-night-v31/styles.xml', darkItems);
    }
  }

  /// Writes the image at [source] (project relative) to [relative] under
  /// [resRoot]. Returns false when there is no image. With [pad] the Android 12
  /// safe-zone padding is applied.
  bool _writeImage(
    String? source,
    String relative, {
    bool pad = false,
    double scaling = 0.65,
  }) {
    if (source == null) return false;
    if (pad) {
      final resolved =
          p.isAbsolute(source) ? source : p.join(projectRoot, source);
      SplashImagePadder.pad(
        sourcePath: resolved,
        outputPath: p.join(_base, relative),
        scaling: scaling,
      );
    } else {
      final image = loadBrandImage(projectRoot, source);
      writeAssetBytes(_base, relative, img.encodePng(image));
    }
    _clearShadows(p.basename(relative));
    return true;
  }

  /// Removes same-named images from density and night folders that would
  /// override the file just written to `drawable-nodpi`. For a flavor the
  /// `main` source set is cleaned too, since its folders are merged in.
  void _clearShadows(String fileName) {
    deleteShadowingDrawables(_base, fileName, keepFolder: _nodpi);
    final main = p.join(projectRoot, 'android', 'app', 'src', 'main', 'res');
    if (!p.equals(main, _base)) {
      deleteShadowingDrawables(main, fileName, keepFolder: _nodpi);
    }
  }

  void _writeText(String relative, String text) =>
      writeAssetText(_base, relative, text);

  /// Gravity of the branding image inside the splash.
  static String _brandingGravity(String? mode) => switch (mode) {
        'bottomRight' => 'bottom|right',
        'bottomLeft' => 'bottom|left',
        _ => 'bottom|center_horizontal',
      };

  static String _layerList({
    required String color,
    String? image,
    required String gravity,
    String? branding,
    required String brandingGravity,
    int? brandingPadding,
  }) {
    final items = StringBuffer()
      ..writeln('    <item>')
      ..writeln('        <shape android:shape="rectangle">')
      ..writeln('            <solid android:color="$color"/>')
      ..writeln('        </shape>')
      ..writeln('    </item>');
    if (image != null) {
      items
        ..writeln('    <item>')
        ..writeln(
            '        <bitmap android:gravity="$gravity" android:src="@drawable/$image"/>')
        ..writeln('    </item>');
    }
    if (branding != null) {
      final padding = brandingPadding == null
          ? ''
          : ' android:bottom="${brandingPadding}dp"';
      items
        ..writeln('    <item android:gravity="$brandingGravity"$padding>')
        ..writeln(
            '        <bitmap android:gravity="$brandingGravity" android:src="@drawable/$branding"/>')
        ..writeln('    </item>');
    }
    return '<?xml version="1.0" encoding="utf-8"?>\n'
        '<layer-list xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '$items'
        '</layer-list>\n';
  }

  /// Sets [items] on the `LaunchTheme` style in `values*/styles.xml`. An
  /// existing file keeps its other styles and items. A missing file is created.
  void _upsertStyles(
    String relative,
    Map<String, String> items, {
    bool includeNormalTheme = false,
  }) {
    final file = File(p.join(_base, relative));
    final current = file.existsSync() ? file.readAsStringSync() : null;
    final next = current == null
        ? _freshStylesFile(items, includeNormalTheme: includeNormalTheme)
        : _updateLaunchTheme(current, items);
    writeAssetText(_base, relative, next);
  }

  static String _freshStylesFile(
    Map<String, String> items, {
    required bool includeNormalTheme,
  }) {
    final normal = includeNormalTheme
        ? '''
    <style name="NormalTheme" parent="$_parent">
        <item name="android:windowBackground">?android:colorBackground</item>
    </style>
'''
        : '';
    return '''
<?xml version="1.0" encoding="utf-8"?>
<resources>
    ${_styleBlock(items)}
$normal</resources>
''';
  }

  static String _styleBlock(Map<String, String> items) {
    final lines = items.entries
        .map((e) => '        <item name="${e.key}">${e.value}</item>')
        .join('\n');
    return '<style name="LaunchTheme" parent="$_parent">\n$lines\n    </style>';
  }

  static String _updateLaunchTheme(String xml, Map<String, String> items) {
    final style =
        RegExp(r'(<style name="LaunchTheme"[^>]*>)([\s\S]*?)(</style>)');
    final match = style.firstMatch(xml);
    if (match == null) {
      final end = xml.lastIndexOf('</resources>');
      if (end == -1) return _freshStylesFile(items, includeNormalTheme: false);
      return '${xml.substring(0, end)}    ${_styleBlock(items)}\n${xml.substring(end)}';
    }

    var body = match.group(2)!;
    for (final entry in items.entries) {
      final item = '<item name="${entry.key}">${entry.value}</item>';
      final existing =
          RegExp('<item name="${RegExp.escape(entry.key)}"[^>]*>[^<]*</item>');
      if (existing.hasMatch(body)) {
        body = body.replaceFirst(existing, item);
      } else {
        body = '${body.trimRight()}\n        $item\n    ';
      }
    }
    return xml.replaceRange(
      match.start,
      match.end,
      '${match.group(1)}$body${match.group(3)}',
    );
  }
}
