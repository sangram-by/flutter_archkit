import 'package:flutter_archkit/src/flavor/ios/ios_brand_patcher.dart';
import 'package:flutter_archkit/src/flavor/parser/flavor_config.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

FlavorConfig _flavor(String name) => FlavorConfig(
      name: name,
      appName: 'App $name',
      applicationId: 'com.example.$name',
      bundleId: 'com.example.$name',
      baseUrl: 'https://$name.example.com',
    );

const _plist = '''
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0">
<dict>
	<key>UILaunchStoryboardName</key>
	<string>LaunchScreen</string>
</dict>
</plist>
''';

void main() {
  late TestProject project;
  final flavors = [_flavor('dev'), _flavor('prod')];

  setUp(() {
    project = TestProject.create();
    for (final config in ['Debug', 'Profile', 'Release']) {
      for (final flavor in ['dev', 'prod']) {
        project.write('ios/Flutter/$config-$flavor.xcconfig', 'FOO=bar\n');
      }
    }
    project.write('ios/Flutter/Debug.xcconfig', '#include "Generated.xcconfig"');
    project.write('ios/Flutter/Release.xcconfig', '#include "Generated.xcconfig"');
    project.write('ios/Runner/Info.plist', _plist);
  });
  tearDown(() => project.delete());

  test('storyboard names follow flutter_native_splash (capitalized flavor)', () {
    expect(IosBrandPatcher.storyboardName('dev'), 'LaunchScreenDev');
    expect(IosBrandPatcher.storyboardName('STAGING'), 'LaunchScreenStaging');
  });

  test('does nothing when no per-flavor storyboard exists', () async {
    await IosBrandPatcher(flavors: flavors, projectRoot: project.path).run();

    expect(project.read('ios/Flutter/Debug-dev.xcconfig'), 'FOO=bar\n');
    expect(project.read('ios/Runner/Info.plist'), _plist);
  });

  test('links each flavor to its storyboard and defaults the rest', () async {
    project.write('ios/Runner/Base.lproj/LaunchScreenDev.storyboard', '<xml/>');

    await IosBrandPatcher(flavors: flavors, projectRoot: project.path).run();

    for (final config in ['Debug', 'Profile', 'Release']) {
      expect(
        project.read('ios/Flutter/$config-dev.xcconfig'),
        contains('LAUNCH_SCREEN_STORYBOARD=LaunchScreenDev'),
      );
      expect(
        project.read('ios/Flutter/$config-prod.xcconfig'),
        contains('LAUNCH_SCREEN_STORYBOARD=LaunchScreen\n'),
      );
    }
    expect(
      project.read('ios/Flutter/Debug.xcconfig'),
      contains('LAUNCH_SCREEN_STORYBOARD=LaunchScreen'),
    );
    expect(
      project.read('ios/Runner/Info.plist'),
      contains(r'<string>$(LAUNCH_SCREEN_STORYBOARD)</string>'),
    );
    expect(project.read('ios/Runner/Info.plist'),
        isNot(contains('<string>LaunchScreen</string>')));
  });

  test('is idempotent and updates a stale value', () async {
    project.write('ios/Runner/Base.lproj/LaunchScreenDev.storyboard', '<xml/>');
    project.write(
      'ios/Flutter/Debug-dev.xcconfig',
      'FOO=bar\nLAUNCH_SCREEN_STORYBOARD=LaunchScreen\n',
    );
    final patcher =
        IosBrandPatcher(flavors: flavors, projectRoot: project.path);

    await patcher.run();
    final first = project.read('ios/Flutter/Debug-dev.xcconfig');
    await patcher.run();

    expect(project.read('ios/Flutter/Debug-dev.xcconfig'), first);
    expect(
      RegExp('LAUNCH_SCREEN_STORYBOARD').allMatches(first).length,
      1,
    );
    expect(first, contains('LAUNCH_SCREEN_STORYBOARD=LaunchScreenDev'));
  });

  test('adds UILaunchStoryboardName when the plist lacks it', () async {
    project.write('ios/Runner/Base.lproj/LaunchScreenDev.storyboard', '<xml/>');
    project.write(
      'ios/Runner/Info.plist',
      '<plist>\n<dict>\n\t<key>A</key>\n\t<string>b</string>\n</dict>\n</plist>\n',
    );

    await IosBrandPatcher(flavors: flavors, projectRoot: project.path).run();

    expect(
      project.read('ios/Runner/Info.plist'),
      contains(r'<key>UILaunchStoryboardName</key>'),
    );
  });
}
