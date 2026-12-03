import 'dart:convert';

import 'package:image/image.dart' as img;

import '../brand_config.dart';
import 'asset_files.dart';
import 'brand_image.dart';

/// Writes an iOS `AppIcon` asset set (`<name>.appiconset`) into the Runner
/// asset catalog.
class IosIconWriter {
  IosIconWriter({
    required this.projectRoot,
    required this.warn,
  });

  final String projectRoot;
  final void Function(String message) warn;

  static const _catalog = 'ios/Runner/Assets.xcassets';

  /// Point sizes per idiom, as Xcode lists them in `Contents.json`.
  static const _iphone = [
    ['20', 2],
    ['20', 3],
    ['29', 2],
    ['29', 3],
    ['40', 2],
    ['40', 3],
    ['60', 2],
    ['60', 3],
  ];
  static const _ipad = [
    ['20', 1],
    ['20', 2],
    ['29', 1],
    ['29', 2],
    ['40', 1],
    ['40', 2],
    ['76', 1],
    ['76', 2],
    ['83.5', 2],
  ];

  /// Writes the set named [setName] (for example `AppIcon` or
  /// `AppIcon-dev`). Replaces any previous set with that name. Returns false
  /// when there is no image, so no set was written.
  bool write(IconConfig icon, {required String setName}) {
    final source = icon.iosImage ?? icon.image;
    if (source == null) {
      warn('⚠️  No iOS icon image set, so the app icon was not changed. Set '
          '"image" or "ios_image".');
      return false;
    }

    final image = loadBrandImage(projectRoot, source);
    checkIconSource(image, source, warn);
    var base = fitOnSquare(image, 1024);
    if (icon.removeAlphaIos ?? false) {
      base = flattenOnto(base, icon.iosBackgroundColor ?? '#FFFFFF');
    }

    final setDir = '$_catalog/$setName.appiconset';
    deleteAssetDir(projectRoot, setDir);

    final images = <Map<String, Object>>[];
    void add(String idiom, List<Object> entry) {
      final points = entry[0] as String;
      final scale = entry[1] as int;
      final pixels = (double.parse(points) * scale).round();
      final fileName = 'Icon-App-${points}x$points@${scale}x.png';
      writeAssetBytes(
        projectRoot,
        '$setDir/$fileName',
        img.encodePng(resizeTo(base, pixels)),
      );
      images.add({
        'size': '${points}x$points',
        'idiom': idiom,
        'filename': fileName,
        'scale': '${scale}x',
      });
    }

    for (final entry in _iphone) {
      add('iphone', entry);
    }
    for (final entry in _ipad) {
      add('ipad', entry);
    }

    const marketingFile = 'Icon-App-1024x1024@1x.png';
    writeAssetBytes(
      projectRoot,
      '$setDir/$marketingFile',
      img.encodePng(resizeTo(base, 1024)),
    );
    images.add({
      'size': '1024x1024',
      'idiom': 'ios-marketing',
      'filename': marketingFile,
      'scale': '1x',
    });

    final contents = {
      'images': images,
      'info': {'version': 1, 'author': 'xcode'},
    };
    writeAssetText(
      projectRoot,
      '$setDir/Contents.json',
      const JsonEncoder.withIndent('  ').convert(contents),
    );
    return true;
  }
}
