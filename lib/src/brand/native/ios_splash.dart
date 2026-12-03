import 'dart:convert';

import 'package:image/image.dart' as img;

import '../brand_config.dart';
import 'asset_files.dart';
import 'brand_image.dart';

/// Writes the iOS launch screen: a storyboard plus the `LaunchBackground` and
/// `LaunchImage` asset sets it uses.
///
/// [suffix] is empty for the default app, or the capitalized flavor name
/// (`Dev`) so each flavor gets `LaunchScreenDev`, `LaunchImageDev`, and
/// `LaunchBackgroundDev`.
class IosSplashWriter {
  IosSplashWriter({
    required this.projectRoot,
    required this.suffix,
  });

  final String projectRoot;
  final String suffix;

  static const _catalog = 'ios/Runner/Assets.xcassets';
  static const _storyboards = 'ios/Runner/Base.lproj';
  static const _defaultColor = '#FFFFFF';

  /// Logo sizes in points: 1x, 2x and 3x of a 168pt logo.
  static const _logoPoints = 168;

  String get storyboardName => 'LaunchScreen$suffix';
  String get _logoSet => 'LaunchImage$suffix';
  String get _backgroundSet => 'LaunchBackground$suffix';

  /// Writes the launch screen and returns the storyboard file name.
  String write(SplashConfig splash) {
    _writeBackground(splash);
    final hasLogo = splash.image != null;
    if (hasLogo) _writeLogo(splash);

    final storyboard = _storyboard(
      contentMode: splash.iosContentMode ?? 'center',
      hasLogo: hasLogo,
    );
    writeAssetText(
      projectRoot,
      '$_storyboards/$storyboardName.storyboard',
      storyboard,
    );
    return '$storyboardName.storyboard';
  }

  void _writeBackground(SplashConfig splash) {
    final light = splash.color ?? _defaultColor;
    final dark = splash.darkColor;
    final set = '$_catalog/$_backgroundSet.imageset';
    deleteAssetDir(projectRoot, set);

    final lightFile = '$_backgroundSet.png';
    writeAssetBytes(projectRoot, '$set/$lightFile', _solidPng(light));
    final entries = <Map<String, Object>>[
      {'idiom': 'universal', 'filename': lightFile, 'scale': '1x'},
    ];
    if (dark != null) {
      final darkFile = '${_backgroundSet}Dark.png';
      writeAssetBytes(projectRoot, '$set/$darkFile', _solidPng(dark));
      entries.add(_darkEntry(darkFile, scale: '1x'));
    }
    _writeContents('$set/Contents.json', entries);
  }

  void _writeLogo(SplashConfig splash) {
    final set = '$_catalog/$_logoSet.imageset';
    deleteAssetDir(projectRoot, set);

    final entries = <Map<String, Object>>[];
    _addLogoScales(
      source: splash.image!,
      set: set,
      baseName: _logoSet,
      entries: entries,
      dark: false,
    );
    if (splash.darkImage != null) {
      _addLogoScales(
        source: splash.darkImage!,
        set: set,
        baseName: '${_logoSet}Dark',
        entries: entries,
        dark: true,
      );
    }
    _writeContents('$set/Contents.json', entries);
  }

  void _addLogoScales({
    required String source,
    required String set,
    required String baseName,
    required List<Map<String, Object>> entries,
    required bool dark,
  }) {
    final image = loadBrandImage(projectRoot, source);
    final square = fitOnSquare(image, _logoPoints * 3);
    for (final scale in const [1, 2, 3]) {
      final file = scale == 1 ? '$baseName.png' : '$baseName@${scale}x.png';
      writeAssetBytes(
        projectRoot,
        '$set/$file',
        img.encodePng(resizeTo(square, _logoPoints * scale)),
      );
      entries.add(
        dark
            ? _darkEntry(file, scale: '${scale}x')
            : {'idiom': 'universal', 'filename': file, 'scale': '${scale}x'},
      );
    }
  }

  String _storyboard({required String contentMode, required bool hasLogo}) {
    final logo = hasLogo
        ? '''
                        <imageView userInteractionEnabled="NO" contentMode="$contentMode" image="$_logoSet" id="archkitLogo">
                            <rect key="frame" x="0.0" y="0.0" width="393" height="852"/>
                            <autoresizingMask key="autoresizingMask" widthSizable="YES" heightSizable="YES"/>
                        </imageView>
'''
        : '';
    final logoResource = hasLogo
        ? '        <image name="$_logoSet" width="$_logoPoints" height="$_logoPoints"/>\n'
        : '';
    return '''
<?xml version="1.0" encoding="UTF-8"?>
<document type="com.apple.InterfaceBuilder3.CocoaTouch.Storyboard.XIB" version="3.0" toolsVersion="32700.99.1234" targetRuntime="iOS.CocoaTouch" propertyAccessControl="none" useAutolayout="NO" launchScreen="YES" useTraitCollections="YES" colorMatchedToSimulator="YES" initialViewController="archkitVC">
    <dependencies>
        <deployment identifier="iOS"/>
        <plugIn identifier="com.apple.InterfaceBuilder.IBCocoaTouchPlugin" version="32524"/>
    </dependencies>
    <scenes>
        <scene sceneID="archkitScene">
            <objects>
                <viewController id="archkitVC" sceneMemberID="viewController">
                    <view key="view" contentMode="scaleToFill" id="archkitView">
                        <rect key="frame" x="0.0" y="0.0" width="393" height="852"/>
                        <autoresizingMask key="autoresizingMask" widthSizable="YES" heightSizable="YES"/>
                        <subviews>
                            <imageView userInteractionEnabled="NO" contentMode="scaleToFill" image="$_backgroundSet" id="archkitBackground">
                                <rect key="frame" x="0.0" y="0.0" width="393" height="852"/>
                                <autoresizingMask key="autoresizingMask" widthSizable="YES" heightSizable="YES"/>
                            </imageView>
$logo                        </subviews>
                        <color key="backgroundColor" systemColor="systemBackgroundColor"/>
                    </view>
                </viewController>
                <placeholder placeholderIdentifier="IBFirstResponder" id="archkitResponder" userLabel="First Responder" sceneMemberID="firstResponder"/>
            </objects>
            <point key="canvasLocation" x="0" y="0"/>
        </scene>
    </scenes>
    <resources>
        <image name="$_backgroundSet" width="1" height="1"/>
$logoResource    </resources>
</document>
''';
  }

  static Map<String, Object> _darkEntry(String file, {required String scale}) =>
      {
        'appearances': [
          {'appearance': 'luminosity', 'value': 'dark'},
        ],
        'idiom': 'universal',
        'filename': file,
        'scale': scale,
      };

  void _writeContents(String relative, List<Map<String, Object>> images) {
    writeAssetText(
      projectRoot,
      relative,
      const JsonEncoder.withIndent('  ').convert({
        'images': images,
        'info': {'version': 1, 'author': 'xcode'},
      }),
    );
  }

  static List<int> _solidPng(String hexColor) {
    final image = img.Image(width: 1, height: 1, numChannels: 3);
    img.fill(image, color: parseHexColor(hexColor));
    return img.encodePng(image);
  }
}
