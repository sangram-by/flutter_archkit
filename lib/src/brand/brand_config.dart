/// Typed models for the `icon:` and `splash:` sections shared by
/// `rename.yaml` and `flavor.yaml`.
///
/// Every model can be flattened to a snake_case map ([toMap]) and rebuilt from
/// one ([fromMap]). Merging (a flavor override on top of the shared brand) is
/// done on those maps, so a key that is absent in the override never erases
/// a value from the base.
library;

/// App launcher icon settings (consumed by `flutter_launcher_icons`).
class IconConfig {
  final String? image;
  final String? androidImage;
  final String? iosImage;
  final bool? android;
  final bool? ios;
  final String? adaptiveBackground;
  final String? adaptiveForeground;
  final String? adaptiveMonochrome;
  final int? minSdkAndroid;
  final bool? removeAlphaIos;
  final String? iosBackgroundColor;
  final bool? web;
  final bool? windows;
  final bool? macos;

  const IconConfig({
    this.image,
    this.androidImage,
    this.iosImage,
    this.android,
    this.ios,
    this.adaptiveBackground,
    this.adaptiveForeground,
    this.adaptiveMonochrome,
    this.minSdkAndroid,
    this.removeAlphaIos,
    this.iosBackgroundColor,
    this.web,
    this.windows,
    this.macos,
  });

  /// Keys accepted inside an `icon:` section.
  static const knownKeys = <String>{
    'image',
    'android_image',
    'ios_image',
    'android',
    'ios',
    'adaptive_background',
    'adaptive_foreground',
    'adaptive_monochrome',
    'min_sdk_android',
    'remove_alpha_ios',
    'ios_background_color',
    'web',
    'windows',
    'macos',
  };

  factory IconConfig.fromMap(Map<String, Object?> map) => IconConfig(
        image: map['image'] as String?,
        androidImage: map['android_image'] as String?,
        iosImage: map['ios_image'] as String?,
        android: map['android'] as bool?,
        ios: map['ios'] as bool?,
        adaptiveBackground: map['adaptive_background'] as String?,
        adaptiveForeground: map['adaptive_foreground'] as String?,
        adaptiveMonochrome: map['adaptive_monochrome'] as String?,
        minSdkAndroid: map['min_sdk_android'] as int?,
        removeAlphaIos: map['remove_alpha_ios'] as bool?,
        iosBackgroundColor: map['ios_background_color'] as String?,
        web: map['web'] as bool?,
        windows: map['windows'] as bool?,
        macos: map['macos'] as bool?,
      );

  Map<String, Object?> toMap() => _nonNull({
        'image': image,
        'android_image': androidImage,
        'ios_image': iosImage,
        'android': android,
        'ios': ios,
        'adaptive_background': adaptiveBackground,
        'adaptive_foreground': adaptiveForeground,
        'adaptive_monochrome': adaptiveMonochrome,
        'min_sdk_android': minSdkAndroid,
        'remove_alpha_ios': removeAlphaIos,
        'ios_background_color': iosBackgroundColor,
        'web': web,
        'windows': windows,
        'macos': macos,
      });

  bool get isEmpty => toMap().isEmpty;

  /// Returns a copy where every non-null value of [override] wins.
  IconConfig merge(IconConfig? override) {
    if (override == null) return this;
    return IconConfig.fromMap({...toMap(), ...override.toMap()});
  }

  bool get androidEnabled => android ?? true;
  bool get iosEnabled => ios ?? true;

  /// Whether Android adaptive icons can be generated (needs both a background
  /// and a foreground).
  bool get hasAdaptive =>
      adaptiveBackground != null && adaptiveForeground != null;

  @override
  bool operator ==(Object other) =>
      other is IconConfig && _mapEquals(toMap(), other.toMap());

  @override
  int get hashCode => toMap().toString().hashCode;
}

/// Android 12+ splash settings (the `android_12:` block of
/// `flutter_native_splash`).
class Android12SplashConfig {
  final String? color;
  final String? image;
  final String? darkColor;
  final String? darkImage;
  final String? iconBackgroundColor;
  final String? iconBackgroundColorDark;
  final String? branding;
  final String? brandingDark;

  const Android12SplashConfig({
    this.color,
    this.image,
    this.darkColor,
    this.darkImage,
    this.iconBackgroundColor,
    this.iconBackgroundColorDark,
    this.branding,
    this.brandingDark,
  });

  static const knownKeys = <String>{
    'color',
    'image',
    'dark_color',
    'dark_image',
    'icon_background_color',
    'icon_background_color_dark',
    'branding',
    'branding_dark',
  };

  factory Android12SplashConfig.fromMap(Map<String, Object?> map) =>
      Android12SplashConfig(
        color: map['color'] as String?,
        image: map['image'] as String?,
        darkColor: map['dark_color'] as String?,
        darkImage: map['dark_image'] as String?,
        iconBackgroundColor: map['icon_background_color'] as String?,
        iconBackgroundColorDark: map['icon_background_color_dark'] as String?,
        branding: map['branding'] as String?,
        brandingDark: map['branding_dark'] as String?,
      );

  Map<String, Object?> toMap() => _nonNull({
        'color': color,
        'image': image,
        'dark_color': darkColor,
        'dark_image': darkImage,
        'icon_background_color': iconBackgroundColor,
        'icon_background_color_dark': iconBackgroundColorDark,
        'branding': branding,
        'branding_dark': brandingDark,
      });

  bool get isEmpty => toMap().isEmpty;

  Android12SplashConfig merge(Android12SplashConfig? override) {
    if (override == null) return this;
    return Android12SplashConfig.fromMap({...toMap(), ...override.toMap()});
  }
}

/// Native splash screen settings (consumed by `flutter_native_splash`).
class SplashConfig {
  final String? color;
  final String? image;
  final String? darkColor;
  final String? darkImage;

  /// Android gravity of the splash image (for example `center`).
  final String? gravity;

  /// iOS content mode of the splash image (for example `center`).
  final String? iosContentMode;
  final bool? fullscreen;
  final bool? android;
  final bool? ios;
  final bool? web;
  final String? branding;
  final String? brandingDark;
  final String? brandingMode;
  final int? brandingBottomPadding;

  /// When true, images are padded into the Android 12 safe zone before the
  /// splash is generated.
  final bool? autoPad;

  /// Logo size (0 < value <= 1) used by [autoPad]. Defaults to 0.65.
  final double? scaling;
  final Android12SplashConfig? android12;

  const SplashConfig({
    this.color,
    this.image,
    this.darkColor,
    this.darkImage,
    this.gravity,
    this.iosContentMode,
    this.fullscreen,
    this.android,
    this.ios,
    this.web,
    this.branding,
    this.brandingDark,
    this.brandingMode,
    this.brandingBottomPadding,
    this.autoPad,
    this.scaling,
    this.android12,
  });

  static const knownKeys = <String>{
    'color',
    'image',
    'dark_color',
    'dark_image',
    'gravity',
    'ios_content_mode',
    'fullscreen',
    'android',
    'ios',
    'web',
    'branding',
    'branding_dark',
    'branding_mode',
    'branding_bottom_padding',
    'auto_pad',
    'scaling',
    'android_12',
  };

  factory SplashConfig.fromMap(Map<String, Object?> map) {
    final a12 = map['android_12'];
    return SplashConfig(
      color: map['color'] as String?,
      image: map['image'] as String?,
      darkColor: map['dark_color'] as String?,
      darkImage: map['dark_image'] as String?,
      gravity: map['gravity'] as String?,
      iosContentMode: map['ios_content_mode'] as String?,
      fullscreen: map['fullscreen'] as bool?,
      android: map['android'] as bool?,
      ios: map['ios'] as bool?,
      web: map['web'] as bool?,
      branding: map['branding'] as String?,
      brandingDark: map['branding_dark'] as String?,
      brandingMode: map['branding_mode'] as String?,
      brandingBottomPadding: map['branding_bottom_padding'] as int?,
      autoPad: map['auto_pad'] as bool?,
      scaling: (map['scaling'] as num?)?.toDouble(),
      android12: a12 is Map<String, Object?>
          ? Android12SplashConfig.fromMap(a12)
          : (a12 is Android12SplashConfig ? a12 : null),
    );
  }

  Map<String, Object?> toMap() {
    final map = _nonNull({
      'color': color,
      'image': image,
      'dark_color': darkColor,
      'dark_image': darkImage,
      'gravity': gravity,
      'ios_content_mode': iosContentMode,
      'fullscreen': fullscreen,
      'android': android,
      'ios': ios,
      'web': web,
      'branding': branding,
      'branding_dark': brandingDark,
      'branding_mode': brandingMode,
      'branding_bottom_padding': brandingBottomPadding,
      'auto_pad': autoPad,
      'scaling': scaling,
    });
    final a12 = android12;
    if (a12 != null && !a12.isEmpty) {
      map['android_12'] = a12.toMap();
    }
    return map;
  }

  bool get isEmpty => toMap().isEmpty;

  /// Returns a copy where every non-null value of [override] wins. The
  /// `android_12` block is merged key by key.
  SplashConfig merge(SplashConfig? override) {
    if (override == null) return this;
    final merged = {...toMap(), ...override.toMap()};
    final a12 = (android12 ?? const Android12SplashConfig())
        .merge(override.android12);
    if (a12.isEmpty) {
      merged.remove('android_12');
    } else {
      merged['android_12'] = a12.toMap();
    }
    return SplashConfig.fromMap(merged);
  }

  bool get androidEnabled => android ?? true;
  bool get iosEnabled => ios ?? true;
  bool get autoPadEnabled => autoPad ?? false;
  double get effectiveScaling => scaling ?? 0.65;

  @override
  bool operator ==(Object other) =>
      other is SplashConfig && _mapEquals(toMap(), other.toMap());

  @override
  int get hashCode => toMap().toString().hashCode;
}

/// The icon and splash settings that apply to one build (the whole app, or a
/// single flavor once the shared `brand:` section has been merged in).
class BrandConfig {
  final IconConfig? icon;
  final SplashConfig? splash;

  const BrandConfig({this.icon, this.splash});

  static const empty = BrandConfig();

  bool get hasIcon => icon != null && !icon!.isEmpty;
  bool get hasSplash => splash != null && !splash!.isEmpty;
  bool get isEmpty => !hasIcon && !hasSplash;

  /// Returns a copy where [override] is merged on top of this config.
  BrandConfig merge(BrandConfig? override) {
    if (override == null) return this;
    return BrandConfig(
      icon: _mergeNullable(icon, override.icon, (a, b) => a.merge(b)),
      splash: _mergeNullable(splash, override.splash, (a, b) => a.merge(b)),
    );
  }

  /// Renders the `icon:` and `splash:` sections as YAML lines at [indent]
  /// spaces. Returns an empty list when there is nothing to write.
  List<String> toYamlLines({int indent = 0}) {
    final lines = <String>[];
    if (hasIcon) {
      lines.add('${' ' * indent}icon:');
      lines.addAll(yamlLinesForMap(icon!.toMap(), indent: indent + 2));
    }
    if (hasSplash) {
      lines.add('${' ' * indent}splash:');
      lines.addAll(yamlLinesForMap(splash!.toMap(), indent: indent + 2));
    }
    return lines;
  }
}

/// Renders [map] as YAML lines. Strings are double-quoted and escaped, bools
/// and numbers are written as-is, and nested maps are indented.
List<String> yamlLinesForMap(Map<String, Object?> map, {int indent = 0}) {
  final pad = ' ' * indent;
  final lines = <String>[];
  map.forEach((key, value) {
    if (value == null) return;
    if (value is Map<String, Object?>) {
      lines.add('$pad$key:');
      lines.addAll(yamlLinesForMap(value, indent: indent + 2));
    } else {
      lines.add('$pad$key: ${yamlScalar(value)}');
    }
  });
  return lines;
}

/// Formats a scalar for YAML output.
String yamlScalar(Object value) {
  if (value is bool || value is num) return '$value';
  final escaped =
      value.toString().replaceAll(r'\', r'\\').replaceAll('"', r'\"');
  return '"$escaped"';
}

Map<String, Object?> _nonNull(Map<String, Object?> input) {
  final result = <String, Object?>{};
  input.forEach((key, value) {
    if (value != null) result[key] = value;
  });
  return result;
}

T? _mergeNullable<T>(T? a, T? b, T Function(T a, T b) merge) {
  if (a == null) return b;
  if (b == null) return a;
  return merge(a, b);
}

bool _mapEquals(Map<String, Object?> a, Map<String, Object?> b) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    final other = b[entry.key];
    final value = entry.value;
    if (value is Map<String, Object?> && other is Map<String, Object?>) {
      if (!_mapEquals(value, other)) return false;
    } else if (value != other) {
      return false;
    }
  }
  return true;
}
