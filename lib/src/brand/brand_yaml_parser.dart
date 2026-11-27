import 'package:yaml/yaml.dart';

import 'brand_config.dart';
import 'brand_exceptions.dart';

/// Parses the `icon:` and `splash:` sections found in `rename.yaml`
/// (top level) and in `flavor.yaml` (`brand:` and per flavor).
///
/// Unknown keys and wrongly typed values are reported as
/// [BrandConfigException] with the full path of the offending key, so typos
/// do not silently turn into a missing icon.
class BrandYamlParser {
  const BrandYamlParser._();

  /// Parses an `icon:` node. Returns `null` when [node] is `null`.
  static IconConfig? parseIcon(Object? node, {String path = 'icon'}) {
    if (node == null) return null;
    final map = _asMap(node, path);
    _rejectUnknown(map, IconConfig.knownKeys, path);
    return IconConfig(
      image: _string(map, 'image', path),
      androidImage: _string(map, 'android_image', path),
      iosImage: _string(map, 'ios_image', path),
      android: _bool(map, 'android', path),
      ios: _bool(map, 'ios', path),
      adaptiveBackground: _string(map, 'adaptive_background', path),
      adaptiveForeground: _string(map, 'adaptive_foreground', path),
      adaptiveMonochrome: _string(map, 'adaptive_monochrome', path),
      minSdkAndroid: _int(map, 'min_sdk_android', path),
      removeAlphaIos: _bool(map, 'remove_alpha_ios', path),
      iosBackgroundColor: _string(map, 'ios_background_color', path),
      web: _bool(map, 'web', path),
      windows: _bool(map, 'windows', path),
      macos: _bool(map, 'macos', path),
    );
  }

  /// Parses a `splash:` node. Returns `null` when [node] is `null`.
  static SplashConfig? parseSplash(Object? node, {String path = 'splash'}) {
    if (node == null) return null;
    final map = _asMap(node, path);
    _rejectUnknown(map, SplashConfig.knownKeys, path);

    Android12SplashConfig? android12;
    final a12Node = map['android_12'];
    if (a12Node != null) {
      final a12Path = '$path.android_12';
      final a12 = _asMap(a12Node, a12Path);
      _rejectUnknown(a12, Android12SplashConfig.knownKeys, a12Path);
      android12 = Android12SplashConfig(
        color: _string(a12, 'color', a12Path),
        image: _string(a12, 'image', a12Path),
        darkColor: _string(a12, 'dark_color', a12Path),
        darkImage: _string(a12, 'dark_image', a12Path),
        iconBackgroundColor: _string(a12, 'icon_background_color', a12Path),
        iconBackgroundColorDark:
            _string(a12, 'icon_background_color_dark', a12Path),
        branding: _string(a12, 'branding', a12Path),
        brandingDark: _string(a12, 'branding_dark', a12Path),
      );
    }

    return SplashConfig(
      color: _string(map, 'color', path),
      image: _string(map, 'image', path),
      darkColor: _string(map, 'dark_color', path),
      darkImage: _string(map, 'dark_image', path),
      gravity: _string(map, 'gravity', path),
      iosContentMode: _string(map, 'ios_content_mode', path),
      fullscreen: _bool(map, 'fullscreen', path),
      android: _bool(map, 'android', path),
      ios: _bool(map, 'ios', path),
      web: _bool(map, 'web', path),
      branding: _string(map, 'branding', path),
      brandingDark: _string(map, 'branding_dark', path),
      brandingMode: _string(map, 'branding_mode', path),
      brandingBottomPadding: _int(map, 'branding_bottom_padding', path),
      autoPad: _bool(map, 'auto_pad', path),
      scaling: _double(map, 'scaling', path),
      android12: android12,
    );
  }

  /// Parses the `icon` and `splash` children of [parent] into a [BrandConfig].
  /// [path] is the prefix used in error messages (for example `flavors.dev`).
  static BrandConfig parseFrom(YamlMap parent, {String path = ''}) {
    final prefix = path.isEmpty ? '' : '$path.';
    return BrandConfig(
      icon: parseIcon(parent['icon'], path: '${prefix}icon'),
      splash: parseSplash(parent['splash'], path: '${prefix}splash'),
    );
  }

  static Map<dynamic, dynamic> _asMap(Object node, String path) {
    if (node is Map) return node;
    throw BrandConfigException(
      '"$path" must be a map of settings, but found "${node.runtimeType}".',
    );
  }

  static void _rejectUnknown(
    Map<dynamic, dynamic> map,
    Set<String> known,
    String path,
  ) {
    for (final key in map.keys) {
      if (!known.contains(key.toString())) {
        throw BrandConfigException(
          'Unknown key "$path.$key". Allowed keys: '
          '${(known.toList()..sort()).join(', ')}.',
        );
      }
    }
  }

  static String? _string(Map<dynamic, dynamic> map, String key, String path) {
    final value = map[key];
    if (value == null) return null;
    if (value is! String) {
      throw BrandConfigException(
        '"$path.$key" must be a string, but found "$value". '
        'Wrap colors in quotes, for example "#FFFFFF".',
      );
    }
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static bool? _bool(Map<dynamic, dynamic> map, String key, String path) {
    final value = map[key];
    if (value == null) return null;
    if (value is! bool) {
      throw BrandConfigException(
        '"$path.$key" must be true or false, but found "$value".',
      );
    }
    return value;
  }

  static int? _int(Map<dynamic, dynamic> map, String key, String path) {
    final value = map[key];
    if (value == null) return null;
    if (value is! int) {
      throw BrandConfigException(
        '"$path.$key" must be a whole number, but found "$value".',
      );
    }
    return value;
  }

  static double? _double(Map<dynamic, dynamic> map, String key, String path) {
    final value = map[key];
    if (value == null) return null;
    if (value is! num) {
      throw BrandConfigException(
        '"$path.$key" must be a number, but found "$value".',
      );
    }
    return value.toDouble();
  }
}
