import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

/// Writes a solid-color PNG of [width] x [height] at [path].
void writePng(String path, {int width = 200, int height = 100}) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(200, 30, 30));
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(img.encodePng(image));
}

/// A throw-away Flutter project layout for brand tests.
class TestProject {
  final Directory dir;

  TestProject._(this.dir);

  String get path => dir.path;

  String file(String relative) => p.join(dir.path, relative);

  bool exists(String relative) =>
      FileSystemEntity.typeSync(file(relative)) !=
      FileSystemEntityType.notFound;

  String read(String relative) => File(file(relative)).readAsStringSync();

  void write(String relative, String content) {
    File(file(relative))
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  }

  void delete() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }

  /// Creates a project with pubspec, android/, ios/ and logo assets.
  static TestProject create({
    String pubspec = '''
name: demo
dependencies:
  flutter:
    sdk: flutter
dev_dependencies:
  flutter_lints: ^6.0.0
''',
    bool android = true,
    bool ios = true,
  }) {
    final project =
        TestProject._(Directory.systemTemp.createTempSync('archkit_brand_'));
    project.write('pubspec.yaml', pubspec);
    if (android) {
      project.write(
        'android/app/src/main/AndroidManifest.xml',
        'original-manifest',
      );
    }
    if (ios) {
      project.write('ios/Runner/Info.plist', 'original-plist');
    }
    writePng(project.file('assets/logo.png'), width: 1024, height: 1024);
    writePng(project.file('assets/logo_dev.png'), width: 1024, height: 1024);
    return project;
  }
}
