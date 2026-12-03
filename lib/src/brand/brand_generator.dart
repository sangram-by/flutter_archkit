import 'dart:io';

import 'package:path/path.dart' as p;

import '../flavor/ios/ios_brand_patcher.dart';
import 'brand_backup.dart';
import 'brand_config.dart';
import 'brand_exceptions.dart';
import 'brand_target.dart';
import 'brand_validator.dart';
import 'native/android_icons.dart';
import 'native/android_splash.dart';
import 'native/ios_icons.dart';
import 'native/ios_project.dart';
import 'native/ios_splash.dart';

/// The parts of the brand pipeline that can be run on their own.
enum BrandStep { icon, splash }

/// What a [BrandGenerator.run] call did.
class BrandRunSummary {
  /// Labels of the targets that got a launcher icon.
  final List<String> iconTargets;

  /// Labels of the targets that got a native splash screen.
  final List<String> splashTargets;

  const BrandRunSummary({
    this.iconTargets = const [],
    this.splashTargets = const [],
  });

  static const nothing = BrandRunSummary();

  bool get isEmpty => iconTargets.isEmpty && splashTargets.isEmpty;
}

/// Generates Android and iOS launcher icons and native splash screens.
///
/// Files are written by archkit itself (see the `native/` folder). No
/// packages are added to the app and no external tool runs.
///
/// The pipeline, in order: validate, back up, run the optional `beforeBrand`
/// step (rename or flavor setup), write the icons and splash files. Any
/// failure restores the backup.
class BrandGenerator {
  /// Extra paths that the flavor generators modify; they are backed up too when
  /// the flavor setup runs inside [run].
  static const flavorBackupTargets = [
    'lib/main.dart',
    'lib/core/config',
    '.vscode',
    '.run',
  ];

  final String projectRoot;
  final List<BrandTarget> targets;
  final Set<BrandStep> steps;
  final bool backup;
  final List<String> extraBackupTargets;
  final void Function(String message) log;
  final void Function(String message) warn;

  final Set<String> _warnedUnsupported = {};
  final Set<String> _emitted = {};

  /// Prints [message] once per run. Several writers check the same source
  /// image, so the same warning would otherwise repeat.
  void _warnOnce(String message) {
    if (_emitted.add(message)) warn(message);
  }

  BrandGenerator({
    required this.projectRoot,
    required this.targets,
    Set<BrandStep>? steps,
    this.backup = true,
    this.extraBackupTargets = const [],
    void Function(String message)? log,
    void Function(String message)? warn,
  })  : steps = steps ?? BrandStep.values.toSet(),
        log = log ?? _printLine,
        warn = warn ?? _printLine;

  static void _printLine(String message) => stdout.writeln(message);

  bool get isFlavorMode => targets.any((t) => t.flavor != null);

  List<BrandTarget> get _iconTargets => steps.contains(BrandStep.icon)
      ? targets.where((t) => t.brand.hasIcon).toList()
      : const [];

  List<BrandTarget> get _splashTargets => steps.contains(BrandStep.splash)
      ? targets.where((t) => t.brand.hasSplash).toList()
      : const [];

  /// Whether there is any icon or splash to generate for the selected steps.
  bool get hasWork => _iconTargets.isNotEmpty || _splashTargets.isNotEmpty;

  /// Runs the pipeline.
  ///
  /// [beforeBrand] is awaited after the backup is taken and before any file is
  /// written, so a rename or flavor setup is rolled back together with the
  /// brand step if something fails. It is also awaited when there is no icon or
  /// splash to generate, in which case no backup is taken.
  ///
  /// Throws [BrandConfigException] for invalid configuration (nothing has been
  /// modified), or [BrandRunException] when a step fails.
  Future<BrandRunSummary> run({Future<void> Function()? beforeBrand}) async {
    if (!hasWork) {
      await beforeBrand?.call();
      return BrandRunSummary.nothing;
    }

    BrandValidator(projectRoot: projectRoot).validate(
      targets,
      checkIcon: steps.contains(BrandStep.icon),
      checkSplash: steps.contains(BrandStep.splash),
    );

    if (!File(p.join(projectRoot, 'pubspec.yaml')).existsSync()) {
      throw BrandConfigException(
        'No pubspec.yaml found in "$projectRoot". Run this command from the '
        'root of your Flutter project.',
      );
    }

    final snapshot = backup
        ? BrandBackup(
            projectRoot: projectRoot,
            extraTargets: extraBackupTargets,
          )
        : null;
    await snapshot?.create();

    try {
      await beforeBrand?.call();
      final summary = await _generate();
      await snapshot?.discard();
      return summary;
    } catch (error) {
      var rolledBack = false;
      if (snapshot != null) {
        warn('⚠️  Rolling back the project to its original state...');
        try {
          await snapshot.restore();
          rolledBack = true;
        } catch (restoreError) {
          warn('❌ Could not restore the backup automatically: $restoreError\n'
              '   Your original files are in ${BrandBackup.directoryName}.');
        }
      }
      if (error is BrandRunException && error.rolledBack == rolledBack) {
        rethrow;
      }
      throw BrandRunException(
        error is BrandException ? error.message : error.toString(),
        rolledBack: rolledBack,
      );
    }
  }

  Future<BrandRunSummary> _generate() async {
    final iconTargets = _adaptTargets(_iconTargets, forIcon: true);
    final splashTargets = _adaptTargets(_splashTargets, forIcon: false);

    if (iconTargets.isEmpty && splashTargets.isEmpty) {
      warn('⚠️  Nothing to generate: the project has none of the platform '
          'folders the icon/splash settings target.');
      return BrandRunSummary.nothing;
    }

    for (final target in iconTargets) {
      await _writeIcon(target);
    }
    for (final target in splashTargets) {
      await _writeSplash(target);
    }

    return BrandRunSummary(
      iconTargets: iconTargets.map((t) => t.label).toList(),
      splashTargets: splashTargets.map((t) => t.label).toList(),
    );
  }

  /// Turns off platforms whose folder is missing, and drops targets left with
  /// nothing to generate.
  List<BrandTarget> _adaptTargets(
    List<BrandTarget> input, {
    required bool forIcon,
  }) {
    final hasAndroid = Directory(p.join(projectRoot, 'android')).existsSync();
    final hasIos = Directory(p.join(projectRoot, 'ios')).existsSync();
    final result = <BrandTarget>[];

    for (final target in input) {
      if (forIcon) {
        final icon = target.brand.icon!;
        _warnUnsupported(target, icon.web, icon.windows, icon.macos);
        final android = icon.androidEnabled && hasAndroid;
        final ios = icon.iosEnabled && hasIos;
        if (!android && !ios) {
          warn('⚠️  Skipping the icon for ${target.label}: no android/ios '
              'folder to generate it for.');
          continue;
        }
        final adapted = IconConfig.fromMap({
          ...icon.toMap(),
          'android': android,
          'ios': ios,
        });
        result.add(target.copyWith(
          brand: BrandConfig(icon: adapted, splash: target.brand.splash),
        ));
      } else {
        final splash = target.brand.splash!;
        _warnUnsupported(target, splash.web, null, null);
        final android = splash.androidEnabled && hasAndroid;
        final ios = splash.iosEnabled && hasIos;
        if (!android && !ios) {
          warn('⚠️  Skipping the splash for ${target.label}: no android/ios '
              'folder to generate it for.');
          continue;
        }
        final adapted = SplashConfig.fromMap({
          ...splash.toMap(),
          'android': android,
          'ios': ios,
        });
        result.add(target.copyWith(
          brand: BrandConfig(icon: target.brand.icon, splash: adapted),
        ));
      }
    }
    return result;
  }

  void _warnUnsupported(
    BrandTarget target,
    bool? web,
    bool? windows,
    bool? macos,
  ) {
    final platforms = [
      if (web == true) 'web',
      if (windows == true) 'windows',
      if (macos == true) 'macos',
    ];
    if (platforms.isEmpty) return;
    final key = '${target.label}:${platforms.join(',')}';
    if (!_warnedUnsupported.add(key)) return;
    warn('⚠️  ${platforms.join(', ')} icons and splash are not generated yet. '
        'Skipped for ${target.label}.');
  }

  Future<void> _writeIcon(BrandTarget target) async {
    final icon = target.brand.icon!;
    final flavor = target.flavor;
    log('🎨 Generating launcher icons for ${target.label}...');

    if (icon.androidEnabled) {
      AndroidIconWriter(
        projectRoot: projectRoot,
        resRoot: _androidResRoot(flavor),
        warn: _warnOnce,
      ).write(icon);
    }

    if (icon.iosEnabled) {
      final setName = flavor == null ? 'AppIcon' : 'AppIcon-$flavor';
      final written = IosIconWriter(projectRoot: projectRoot, warn: _warnOnce)
          .write(icon, setName: setName);
      if (written && flavor != null) {
        await IosProjectEditor(projectRoot)
            .setAppIconSet(flavor: flavor, setName: setName);
      }
    }
  }

  Future<void> _writeSplash(BrandTarget target) async {
    final splash = target.brand.splash!;
    final flavor = target.flavor;
    log('💦 Generating native splash screens for ${target.label}...');

    if (splash.androidEnabled) {
      AndroidSplashWriter(
        projectRoot: projectRoot,
        resRoot: _androidResRoot(flavor),
      ).write(splash);
    }

    if (splash.iosEnabled) {
      final storyboard = flavor == null
          ? 'LaunchScreen'
          : IosBrandPatcher.storyboardName(flavor);
      final suffix =
          flavor == null ? '' : storyboard.substring('LaunchScreen'.length);
      final fileName = IosSplashWriter(projectRoot: projectRoot, suffix: suffix)
          .write(splash);
      if (fileName != 'LaunchScreen.storyboard') {
        try {
          await IosProjectEditor(projectRoot).registerStoryboard(fileName);
        } catch (error) {
          warn('⚠️  Could not add $fileName to ios/Runner.xcodeproj. Add it to '
              'the Runner target in Xcode.\n   $error');
        }
      }
    }
  }

  static String _androidResRoot(String? flavor) => flavor == null
      ? 'android/app/src/main/res'
      : 'android/app/src/$flavor/res';
}
