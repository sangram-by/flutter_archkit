import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

import 'brand_exceptions.dart';

/// Pads a splash logo into the Android 12 safe zone.
///
/// Android 12 masks the splash icon with a circle, so a logo that fills the
/// whole image gets cropped. The padder centers the logo (aspect ratio
/// preserved) on a transparent square canvas, at [scaling] of the canvas size.
class SplashImagePadder {
  const SplashImagePadder._();

  /// Edge length of the generated square canvas, in pixels.
  static const canvasSize = 1152;

  /// Writes a padded copy of [sourcePath] to [outputPath] and returns
  /// [outputPath]. Throws [BrandConfigException] if the image cannot be read.
  static String pad({
    required String sourcePath,
    required String outputPath,
    double scaling = 0.65,
  }) {
    final source = File(sourcePath);
    if (!source.existsSync()) {
      throw BrandConfigException('Image not found at: $sourcePath');
    }

    final original = img.decodeImage(source.readAsBytesSync());
    if (original == null) {
      throw BrandConfigException(
        'Could not decode "$sourcePath". Use a PNG, JPG, or another '
        'supported raster image.',
      );
    }

    final target = canvasSize * scaling;
    final ratio = math.min(target / original.width, target / original.height);
    final width = math.max(1, (original.width * ratio).round());
    final height = math.max(1, (original.height * ratio).round());

    final resized = img.copyResize(
      original,
      width: width,
      height: height,
      interpolation: img.Interpolation.cubic,
    );

    final canvas = img.Image(
      width: canvasSize,
      height: canvasSize,
      numChannels: 4,
    );
    img.compositeImage(
      canvas,
      resized,
      dstX: (canvasSize - width) ~/ 2,
      dstY: (canvasSize - height) ~/ 2,
    );

    final output = File(outputPath);
    output.parent.createSync(recursive: true);
    output.writeAsBytesSync(img.encodePng(canvas));
    return outputPath;
  }
}
