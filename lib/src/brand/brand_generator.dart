import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../services/process_service.dart';
import 'brand_backup.dart';
import 'brand_config.dart';
import 'brand_exceptions.dart';
import 'brand_target.dart';
import 'brand_validator.dart';
import 'icon_yaml_builder.dart';
import 'splash_image_padder.dart';
import 'splash_yaml_builder.dart';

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

/// Generates launcher icons and native splash screens by driving
/// `flutter_launcher_icons` and `flutter_native_splash`.
///
/// The pipeline, in order: validate, back up, install missing worker packages,
/// run the optional [run] `beforeBrand` step (rename / flavor setup), write the
/// worker YAML files, run the workers, `flutter pub get`, clean up. Any failure
/// restores the backup.
class BrandGenerator {
  /// Extra paths that the flavor generators modify; they are backed up too when
  /// the flavor setup runs inside [run].
  static const flavorBackupTargets = [
    'lib/main.dart',
    'lib/core/config',
    '.vscode',
    '.run',
  ];

  static const _iconPackage = 'flutter_launcher_icons';
  static const _splashPackage = 'flutter_native_splash';
  static const _tempDirectory = '.dart_tool/archkit';

  final String projectRoot;
  final List<BrandTarget> targets;
  final Set<BrandStep> steps;
  final bool backup;
  final bool keepConfigs;
  final List<String> extraBackupTargets;
  final ProcessService processService;
  final void Function(String message) log;
  final void Function(String message) warn;

  BrandGenerator({
    required this.projectRoot,
    required this.targets,
    Set<BrandStep>? steps,
    this.backup = true,
    this.keepConfigs = false,
    this.extraBackupTargets = const [],
    ProcessService? processService,
    void Function(String message)? log,
    void Function(String message)? warn,
  })  : steps = steps ?? BrandStep.values.toSet(),
        processService = processService ?? ProcessService(),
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
  /// [beforeBrand] is awaited after the backup is taken and before any
  /// worker runs, so a rename or flavor setup is rolled back together with the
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

    final generatedFiles = <String>[];
    var succeeded = false;
    try {
      await beforeBrand?.call();
      final summary = await _generate(generatedFiles);
      succeeded = true;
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
    } finally {
      await _cleanup(generatedFiles, keepConfigs: succeeded && keepConfigs);
    }
  }

  Future<BrandRunSummary> _generate(List<String> generatedFiles) async {
    final iconTargets = _adaptTargets(_iconTargets, forIcon: true);
    final splashTargets = _adaptTargets(_splashTargets, forIcon: false);

    if (iconTargets.isEmpty && splashTargets.isEmpty) {
      warn('⚠️  Nothing to generate: the project has none of the platform '
          'folders the icon/splash settings target.');
      return BrandRunSummary.nothing;
    }

    await _ensureWorkerPackages(
      needIcons: iconTargets.isNotEmpty,
      needSplash: splashTargets.isNotEmpty,
    );

    if (iconTargets.isNotEmpty) {
      await _generateIcons(iconTargets, generatedFiles);
    }
    if (splashTargets.isNotEmpty) {
      await _generateSplash(splashTargets, generatedFiles);
    }

    log('📦 Syncing dependencies (dart pub get)...');
    final pubGet = await processService.runDart(
      ['pub', 'get'],
      workingDirectory: projectRoot,
    );
    if (pubGet.exitCode != 0) {
      warn('⚠️  "dart pub get" failed. Run it manually.\n'
          '${_tail(pubGet)}');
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
        final android = icon.androidEnabled && hasAndroid;
        final ios = icon.iosEnabled && hasIos;
        final webOnly = icon.web == true ||
            icon.windows == true ||
            icon.macos == true;
        if (!android && !ios && !webOnly) {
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
        final android = splash.androidEnabled && hasAndroid;
        final ios = splash.iosEnabled && hasIos;
        if (!android && !ios && splash.web != true) {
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

  /// Adds the worker packages to the project's dev dependencies when missing.
  Future<void> _ensureWorkerPackages({
    required bool needIcons,
    required bool needSplash,
  }) async {
    final declared = _declaredPackages();
    final missing = <String>[
      if (needIcons && !declared.contains(_iconPackage)) _iconPackage,
      if (needSplash && !declared.contains(_splashPackage)) _splashPackage,
    ];

    if (missing.isEmpty) {
      log('✅ Worker packages already present.');
      return;
    }

    log('📦 Adding dev dependencies: ${missing.join(', ')}...');
    final result = await processService.runFlutterPubAdd(
      projectPath: projectRoot,
      packages: missing,
      dev: true,
    );
    if (result.exitCode != 0) {
      throw BrandRunException(
        'Could not add ${missing.join(' and ')} to pubspec.yaml '
        '(exit ${result.exitCode}).\n${_tail(result)}',
      );
    }
  }

  Set<String> _declaredPackages() {
    final file = File(p.join(projectRoot, 'pubspec.yaml'));
    final names = <String>{};
    try {
      final doc = loadYaml(file.readAsStringSync());
      if (doc is YamlMap) {
        for (final section in const [
          'dependencies',
          'dev_dependencies',
          'dependency_overrides',
        ]) {
          final node = doc[section];
          if (node is YamlMap) {
            names.addAll(node.keys.map((k) => k.toString()));
          }
        }
      }
    } on YamlException {
      // An unreadable pubspec is reported by `flutter pub add` below.
    }
    return names;
  }

  Future<void> _generateIcons(
    List<BrandTarget> iconTargets,
    List<String> generatedFiles,
  ) async {
    log('🎨 Generating launcher icons for '
        '${iconTargets.map((t) => t.label).join(', ')}...');

    for (final target in iconTargets) {
      final name = IconYamlBuilder.fileName(target.flavor);
      File(p.join(projectRoot, name))
          .writeAsStringSync(IconYamlBuilder.build(target.brand.icon!));
      generatedFiles.add(name);
    }

    // With flavor files present, flutter_launcher_icons generates every
    // flavor on its own, so no extra arguments are needed.
    await _runWorker(
      'flutter_launcher_icons',
      ['run', _iconPackage],
    );
  }

  Future<void> _generateSplash(
    List<BrandTarget> splashTargets,
    List<String> generatedFiles,
  ) async {
    log('💦 Generating native splash screens for '
        '${splashTargets.map((t) => t.label).join(', ')}...');

    for (final target in splashTargets) {
      final splash = target.brand.splash!;
      String? android12Image;
      String? android12DarkImage;

      if (splash.autoPadEnabled && splash.androidEnabled) {
        android12Image = _padAndroid12(
          target,
          source: splash.android12?.image ?? splash.image,
          fileName: 'android12.png',
        );
        android12DarkImage = _padAndroid12(
          target,
          source: splash.android12?.darkImage ?? splash.darkImage,
          fileName: 'android12_dark.png',
        );
      }

      final name = SplashYamlBuilder.fileName(target.flavor);
      File(p.join(projectRoot, name)).writeAsStringSync(
        SplashYamlBuilder.build(
          splash,
          android12Image: android12Image,
          android12DarkImage: android12DarkImage,
        ),
      );
      generatedFiles.add(name);
    }

    final flavors = splashTargets
        .map((t) => t.flavor)
        .whereType<String>()
        .toList();
    await _runWorker('flutter_native_splash', [
      'run',
      '$_splashPackage:create',
      if (flavors.length == 1) ...['--flavor', flavors.single],
      if (flavors.length > 1) ...['--flavors', flavors.join(',')],
    ]);
  }

  /// Pads [source] into the Android 12 safe zone and returns the project
  /// relative path of the padded copy, or `null` when there is no [source].
  String? _padAndroid12(
    BrandTarget target, {
    required String? source,
    required String fileName,
  }) {
    if (source == null) return null;
    final relative = p.posix.join(_tempDirectory, target.id, fileName);
    SplashImagePadder.pad(
      sourcePath: p.isAbsolute(source) ? source : p.join(projectRoot, source),
      outputPath: p.join(projectRoot, relative),
      scaling: target.brand.splash!.effectiveScaling,
    );
    return relative;
  }

  Future<void> _runWorker(String label, List<String> dartArgs) async {
    final result = await processService.runDart(
      dartArgs,
      workingDirectory: projectRoot,
    );
    if (result.exitCode != 0) {
      throw BrandRunException(
        '$label failed (exit ${result.exitCode}).\n${_tail(result)}',
      );
    }
  }

  Future<void> _cleanup(
    List<String> generatedFiles, {
    required bool keepConfigs,
  }) async {
    if (!keepConfigs) {
      for (final name in generatedFiles) {
        final file = File(p.join(projectRoot, name));
        if (await file.exists()) await file.delete();
      }
    }
    final temp = Directory(p.join(projectRoot, _tempDirectory));
    if (await temp.exists()) await temp.delete(recursive: true);
  }

  /// The last lines of a process' output, for error messages.
  static String _tail(ProcessResult result, {int lines = 15}) {
    final output = '${result.stdout}\n${result.stderr}'
        .split('\n')
        .map((l) => l.trimRight())
        .where((l) => l.isNotEmpty)
        .toList();
    final start = output.length > lines ? output.length - lines : 0;
    return output.sublist(start).map((l) => '   $l').join('\n');
  }
}
