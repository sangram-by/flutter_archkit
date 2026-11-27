import 'dart:io';

import 'package:path/path.dart' as p;

import 'brand_config.dart';
import 'brand_exceptions.dart';
import 'brand_target.dart';

/// Validates icon and splash settings before anything on disk is touched.
///
/// All problems are collected and reported together so the user can fix them
/// in one pass.
class BrandValidator {
  final String projectRoot;

  const BrandValidator({required this.projectRoot});

  static const _androidGravities = {
    'bottom',
    'center',
    'center_horizontal',
    'center_vertical',
    'clip_horizontal',
    'clip_vertical',
    'end',
    'fill',
    'fill_horizontal',
    'fill_vertical',
    'left',
    'right',
    'start',
    'top',
  };

  static const _iosContentModes = {
    'scaleToFill',
    'scaleAspectFit',
    'scaleAspectFill',
    'center',
    'top',
    'bottom',
    'left',
    'right',
    'topLeft',
    'topRight',
    'bottomLeft',
    'bottomRight',
  };

  static const _brandingModes = {'bottom', 'bottomRight', 'bottomLeft'};

  static final _hexColor =
      RegExp(r'^#?([0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$');

  /// Throws a [BrandConfigException] listing every problem found in
  /// [targets]. [checkIcon] / [checkSplash] limit validation to the steps that
  /// will actually run.
  void validate(
    List<BrandTarget> targets, {
    bool checkIcon = true,
    bool checkSplash = true,
  }) {
    final errors = <String>[];

    for (final target in targets) {
      final prefix = target.flavor == null ? '' : '[${target.flavor}] ';
      void error(String message) => errors.add('$prefix$message');

      final icon = target.brand.icon;
      if (checkIcon && target.brand.hasIcon) {
        _validateIcon(icon!, error);
      }

      final splash = target.brand.splash;
      if (checkSplash && target.brand.hasSplash) {
        _validateSplash(splash!, error);
      }
    }

    if (errors.isNotEmpty) {
      throw BrandConfigException(
        errors.length == 1
            ? errors.first
            : 'Found ${errors.length} problems:\n'
                '${errors.map((e) => '   - $e').join('\n')}',
      );
    }
  }

  void _validateIcon(IconConfig icon, void Function(String) error) {
    if (icon.image == null &&
        icon.androidImage == null &&
        icon.iosImage == null) {
      error('icon needs an "image" (or "android_image" / "ios_image").');
    }
    if (!icon.androidEnabled && !icon.iosEnabled) {
      error('icon has both "android" and "ios" disabled; nothing to generate.');
    }
    if (icon.androidEnabled &&
        icon.image == null &&
        icon.androidImage == null) {
      error('icon.android is enabled but there is no "image" or '
          '"android_image".');
    }
    if (icon.iosEnabled && icon.image == null && icon.iosImage == null) {
      error('icon.ios is enabled but there is no "image" or "ios_image".');
    }
    if ((icon.adaptiveBackground == null) !=
        (icon.adaptiveForeground == null)) {
      error('icon.adaptive_background and icon.adaptive_foreground must be '
          'set together (Android adaptive icons need both).');
    }
    if (icon.minSdkAndroid != null && icon.minSdkAndroid! < 16) {
      error('icon.min_sdk_android must be 16 or higher.');
    }

    _file(icon.image, 'icon.image', error);
    _file(icon.androidImage, 'icon.android_image', error);
    _file(icon.iosImage, 'icon.ios_image', error);
    _file(icon.adaptiveForeground, 'icon.adaptive_foreground', error);
    _file(icon.adaptiveMonochrome, 'icon.adaptive_monochrome', error);
    // The adaptive background may be a color or an image.
    final background = icon.adaptiveBackground;
    if (background != null && !_hexColor.hasMatch(background)) {
      _file(background, 'icon.adaptive_background', error);
    }
    _color(icon.iosBackgroundColor, 'icon.ios_background_color', error);
  }

  void _validateSplash(SplashConfig splash, void Function(String) error) {
    if (!splash.androidEnabled && !splash.iosEnabled && splash.web != true) {
      error('splash has "android", "ios" and "web" disabled; nothing to '
          'generate.');
    }

    _file(splash.image, 'splash.image', error);
    _file(splash.darkImage, 'splash.dark_image', error);
    _file(splash.branding, 'splash.branding', error);
    _file(splash.brandingDark, 'splash.branding_dark', error);
    _color(splash.color, 'splash.color', error);
    _color(splash.darkColor, 'splash.dark_color', error);

    final a12 = splash.android12;
    if (a12 != null) {
      _file(a12.image, 'splash.android_12.image', error);
      _file(a12.darkImage, 'splash.android_12.dark_image', error);
      _file(a12.branding, 'splash.android_12.branding', error);
      _file(a12.brandingDark, 'splash.android_12.branding_dark', error);
      _color(a12.color, 'splash.android_12.color', error);
      _color(a12.darkColor, 'splash.android_12.dark_color', error);
      _color(a12.iconBackgroundColor,
          'splash.android_12.icon_background_color', error);
      _color(a12.iconBackgroundColorDark,
          'splash.android_12.icon_background_color_dark', error);
    }

    if (splash.autoPadEnabled &&
        splash.image == null &&
        splash.android12?.image == null) {
      error('splash.auto_pad needs "splash.image" or '
          '"splash.android_12.image" to pad.');
    }
    final scaling = splash.scaling;
    if (scaling != null && (scaling <= 0 || scaling > 1)) {
      error('splash.scaling must be greater than 0 and at most 1 '
          '(found $scaling).');
    }
    final gravity = splash.gravity;
    if (gravity != null &&
        !gravity.split('|').every((g) => _androidGravities.contains(g.trim()))) {
      error('splash.gravity "$gravity" is not a valid Android gravity.');
    }
    final mode = splash.iosContentMode;
    if (mode != null && !_iosContentModes.contains(mode)) {
      error('splash.ios_content_mode "$mode" is not valid. Use one of: '
          '${_iosContentModes.join(', ')}.');
    }
    final brandingMode = splash.brandingMode;
    if (brandingMode != null && !_brandingModes.contains(brandingMode)) {
      error('splash.branding_mode "$brandingMode" is not valid. Use one of: '
          '${_brandingModes.join(', ')}.');
    }
    if (splash.brandingBottomPadding != null &&
        splash.brandingBottomPadding! < 0) {
      error('splash.branding_bottom_padding cannot be negative.');
    }
  }

  void _file(String? path, String key, void Function(String) error) {
    if (path == null) return;
    final resolved = p.isAbsolute(path) ? path : p.join(projectRoot, path);
    if (!File(resolved).existsSync()) {
      error('$key: file not found at "$path".');
    }
  }

  void _color(String? value, String key, void Function(String) error) {
    if (value == null) return;
    if (!_hexColor.hasMatch(value)) {
      error('$key: "$value" is not a hex color such as "#FFFFFF".');
    }
  }
}
