import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../brand_exceptions.dart';

/// Source images smaller than this give blurry launcher icons.
const recommendedIconSize = 1024;

final _hexPattern =
    RegExp(r'^#?([0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$');

/// Whether [value] is a hex color (`#RGB`, `#RRGGBB` or `#RRGGBBAA`).
bool isHexColor(String value) => _hexPattern.hasMatch(value.trim());

/// Parses a hex color into RGBA. Accepts the forms [isHexColor] accepts.
img.ColorRgba8 parseHexColor(String value) {
  if (!isHexColor(value)) {
    throw BrandConfigException('"$value" is not a hex color.');
  }
  var hex = value.trim().replaceFirst('#', '');
  if (hex.length == 3) hex = hex.split('').map((c) => '$c$c').join();
  if (hex.length == 6) hex += 'FF';
  final n = int.parse(hex, radix: 16);
  return img.ColorRgba8(
    (n >> 24) & 0xFF,
    (n >> 16) & 0xFF,
    (n >> 8) & 0xFF,
    n & 0xFF,
  );
}

/// Android color resource form: `#AARRGGBB`.
String androidColor(String value) {
  final c = parseHexColor(value);
  String hex(num v) =>
      v.toInt().toRadixString(16).padLeft(2, '0').toUpperCase();
  return '#${hex(c.a)}${hex(c.r)}${hex(c.g)}${hex(c.b)}';
}

/// Decodes a source image from the project. Throws [BrandConfigException]
/// when the file is missing or is not a supported image.
img.Image loadBrandImage(String projectRoot, String path) {
  final resolved = File(p.isAbsolute(path) ? path : p.join(projectRoot, path));
  if (!resolved.existsSync()) {
    throw BrandConfigException('Image not found at: $path');
  }
  final decoded = img.decodeImage(resolved.readAsBytesSync());
  if (decoded == null) {
    throw BrandConfigException(
      'Could not decode "$path". Use a PNG, JPG, or another supported raster '
      'image.',
    );
  }
  return decoded;
}

/// Warns when [source] is smaller than [recommendedIconSize].
void checkIconSource(
    img.Image source, String path, void Function(String) warn) {
  if (source.width < recommendedIconSize ||
      source.height < recommendedIconSize) {
    warn('⚠️  "$path" is ${source.width}x${source.height}. Use at least '
        '${recommendedIconSize}x$recommendedIconSize for sharp icons.');
  }
}

/// Fits [source] into a transparent [canvas]x[canvas] square. The logo keeps
/// its aspect ratio and takes [fraction] of the canvas, centered.
img.Image fitOnSquare(img.Image source, int canvas, {double fraction = 1.0}) {
  final target = canvas * fraction;
  final ratio = math.min(target / source.width, target / source.height);
  final width = math.max(1, (source.width * ratio).round());
  final height = math.max(1, (source.height * ratio).round());

  final resized = img.copyResize(
    source,
    width: width,
    height: height,
    interpolation: img.Interpolation.average,
  );
  final out = img.Image(width: canvas, height: canvas, numChannels: 4);
  img.compositeImage(
    out,
    resized,
    dstX: (canvas - width) ~/ 2,
    dstY: (canvas - height) ~/ 2,
  );
  return out;
}

/// Returns an opaque RGB copy of [source], composited over [hexColor]. Used
/// where the store rejects transparency (iOS icons with `remove_alpha_ios`).
img.Image flattenOnto(img.Image source, String hexColor) {
  final out =
      img.Image(width: source.width, height: source.height, numChannels: 3);
  img.fill(out, color: parseHexColor(hexColor));
  img.compositeImage(out, source);
  return out;
}

/// Resizes [source] to [size]x[size].
img.Image resizeTo(img.Image source, int size) => img.copyResize(
      source,
      width: size,
      height: size,
      interpolation: img.Interpolation.average,
    );
