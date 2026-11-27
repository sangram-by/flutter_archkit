import 'dart:io';

import '../parser/flavor_config.dart';

/// Points every iOS flavor at its own launch screen.
///
/// `flutter_native_splash` writes one storyboard per flavor
/// (`LaunchScreen<Flavor>.storyboard`, flavor name capitalized) but leaves it to
/// the project to choose which one a build uses. This patcher automates the
/// manual Xcode steps from its documentation:
///
/// * adds `LAUNCH_SCREEN_STORYBOARD=<storyboard>` to each
///   `ios/Flutter/<Config>-<flavor>.xcconfig`,
/// * adds a default `LAUNCH_SCREEN_STORYBOARD=LaunchScreen` to the base
///   `Debug.xcconfig` / `Release.xcconfig`,
/// * sets `UILaunchStoryboardName` in `ios/Runner/Info.plist` to
///   `$(LAUNCH_SCREEN_STORYBOARD)`.
///
/// It does nothing unless at least one per-flavor storyboard exists, and a
/// flavor without its own storyboard keeps the default `LaunchScreen`. It is
/// safe to run repeatedly.
class IosBrandPatcher {
  static const settingName = 'LAUNCH_SCREEN_STORYBOARD';
  static const _defaultStoryboard = 'LaunchScreen';

  final List<FlavorConfig> flavors;
  final String projectRoot;

  IosBrandPatcher({required this.flavors, this.projectRoot = '.'});

  /// The storyboard `flutter_native_splash` creates for [flavor].
  static String storyboardName(String flavor) {
    if (flavor.isEmpty) return _defaultStoryboard;
    return '$_defaultStoryboard${flavor[0].toUpperCase()}'
        '${flavor.substring(1).toLowerCase()}';
  }

  Future<void> run() async {
    final flutterDir = Directory('$projectRoot/ios/Flutter');
    final baseLproj = Directory('$projectRoot/ios/Runner/Base.lproj');
    if (!await flutterDir.exists() || !await baseLproj.exists()) return;

    final storyboards = <String, String>{};
    for (final flavor in flavors) {
      final name = storyboardName(flavor.name);
      if (await File('${baseLproj.path}/$name.storyboard').exists()) {
        storyboards[flavor.name] = name;
      }
    }
    if (storyboards.isEmpty) return;

    for (final flavor in flavors) {
      final value = storyboards[flavor.name] ?? _defaultStoryboard;
      for (final config in const ['Debug', 'Profile', 'Release']) {
        await _setBuildSetting(
          File('${flutterDir.path}/$config-${flavor.name}.xcconfig'),
          value,
        );
      }
    }

    for (final config in const ['Debug', 'Release']) {
      await _setBuildSetting(
        File('${flutterDir.path}/$config.xcconfig'),
        _defaultStoryboard,
        onlyIfMissing: true,
      );
    }

    await _patchInfoPlist();

    stdout.writeln(
      '✏️  Linked per-flavor launch screens: '
      '${storyboards.entries.map((e) => '${e.key} -> ${e.value}').join(', ')}',
    );
  }

  Future<void> _setBuildSetting(
    File file,
    String value, {
    bool onlyIfMissing = false,
  }) async {
    if (!await file.exists()) return;

    var content = await file.readAsString();
    final existing = RegExp('^$settingName\\s*=.*\$', multiLine: true);
    final line = '$settingName=$value';

    if (existing.hasMatch(content)) {
      if (onlyIfMissing) return;
      content = content.replaceFirst(existing, line);
    } else {
      if (content.isNotEmpty && !content.endsWith('\n')) content += '\n';
      content += '$line\n';
    }
    await file.writeAsString(content);
  }

  Future<void> _patchInfoPlist() async {
    final plist = File('$projectRoot/ios/Runner/Info.plist');
    if (!await plist.exists()) return;

    var content = await plist.readAsString();
    const value = '<string>\$($settingName)</string>';
    // Keep whatever whitespace the file already uses between key and value.
    final existing = RegExp(
      r'(<key>UILaunchStoryboardName</key>\s*)<string>[^<]*</string>',
    );

    if (existing.hasMatch(content)) {
      content = content.replaceFirstMapped(
        existing,
        (match) => '${match.group(1)}$value',
      );
    } else {
      final closing = content.lastIndexOf('</dict>');
      if (closing == -1) return;
      content = content.replaceRange(
        closing,
        closing,
        '\t<key>UILaunchStoryboardName</key>\n\t$value\n',
      );
    }
    await plist.writeAsString(content);
  }
}
