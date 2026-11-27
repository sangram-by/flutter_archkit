import 'dart:io';
import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;
import 'package:flutter_archkit/src/brand/brand_exceptions.dart';
import 'package:flutter_archkit/src/brand/brand_generator.dart';
import 'package:flutter_archkit/src/brand/brand_target.dart';
import 'package:flutter_archkit/src/brand/brand_validator.dart';
import 'package:flutter_archkit/src/flavor/flavor_generator.dart';
import 'package:flutter_archkit/src/flavor/ios/ios_brand_patcher.dart';
import 'package:flutter_archkit/src/flavor/parser/flavor_exceptions.dart';
import 'package:flutter_archkit/src/flavor/parser/flavor_yaml_loader.dart';
import 'package:flutter_archkit/src/rename/rename_to_flavor_converter.dart';

class FlavorCommand extends Command<int> {
  @override
  String get name => 'flavor';

  @override
  List<String> get aliases => const ['flavors', 'setup_flavor'];

  @override
  String get description =>
      'Set up multi-flavor environments (Android, iOS, Dart, IDEs) plus per-flavor launcher icons and splash screens';

  FlavorCommand() {
    argParser
      ..addMultiOption(
        'only',
        help: 'Run only the selected parts (default: everything in the config)',
        allowed: const ['flavor', 'icon', 'splash'],
        allowedHelp: const {
          'flavor': 'Android/iOS flavors, ServerConfig, and IDE run configs',
          'icon': 'Launcher icons (flutter_launcher_icons)',
          'splash': 'Native splash screens (flutter_native_splash)',
        },
      )
      ..addFlag(
        'backup',
        help: 'Back up the project and roll back automatically if a step fails',
        defaultsTo: true,
      )
      ..addFlag(
        'keep-configs',
        help: 'Keep the generated flutter_launcher_icons / flutter_native_splash YAML files',
        negatable: false,
      )
      ..addFlag(
        'init',
        help: 'Create a sample flavor.yaml at the project root',
        negatable: false,
      )
      ..addFlag(
        'validate',
        help: 'Validate the existing flavor.yaml configuration file',
        negatable: false,
      )
      ..addOption(
        'config',
        help: 'Path to custom flavor configuration YAML file (default: flavor.yaml)',
      )
      ..addOption(
        'path',
        abbr: 'p',
        help: 'Target project path (defaults to current directory)',
      );
  }

  @override
  Future<int> run() async {
    final logger = Logger();
    final targetPath = argResults?['path'] as String? ?? Directory.current.path;
    final projectPath = p.canonicalize(targetPath);

    final isInit = argResults?['init'] as bool? ?? false;
    final configFile = argResults?['config'] as String? ?? 'flavor.yaml';
    final flavorFile = File(p.join(projectPath, configFile));
    final renameFileName = RenameToFlavorConverter.findRenameFileName(projectPath);

    if (isInit) {
      if (renameFileName != null) {
        try {
          final converter = RenameToFlavorConverter(projectRoot: projectPath);
          await converter.convertAndSave(
            renameFileName: renameFileName,
            flavorFileName: configFile,
            overwrite: true,
            deleteRenameFile: true,
          );
          logger.info(
            '${lightGreen.wrap('✨')} Detected $renameFileName! Generated $configFile and removed $renameFileName.',
          );
          logger.info(
            '👉 From now on, $configFile will manage all app name and environment configurations.',
          );
          return ExitCode.success.code;
        } catch (e) {
          logger.warn('⚠️ Failed to convert $renameFileName ($e), creating default template instead.');
        }
      }

      if (await flavorFile.exists()) {
        logger.warn('⚠️ $configFile already exists at project root.');
        return ExitCode.success.code;
      }

      await flavorFile.writeAsString('''# Optional: launcher icon & native splash shared by every flavor.
# Each flavor can override individual keys with its own icon:/splash: section.
# brand:
#   icon:
#     image: assets/icon/icon.png
#     adaptive_background: "#FFFFFF"
#     adaptive_foreground: assets/icon/foreground.png
#   splash:
#     color: "#FFFFFF"
#     image: assets/icon/splash.png
#     auto_pad: true

flavors:
  dev:
    app:
      name: "Example Dev"
      baseUrl: "https://dev-api.example.com"
    android:
      applicationId: "com.example.app.dev"
    ios:
      bundleId: "com.example.app.dev"
    # icon:
    #   image: assets/icon/icon_dev.png
    # splash:
    #   color: "#FFE0B2"

  prod:
    app:
      name: "Example"
      baseUrl: "https://api.example.com"
    android:
      applicationId: "com.example.app"
    ios:
      bundleId: "com.example.app"
''');
      logger.info('${lightGreen.wrap('✨')} Created sample $configFile at project root.');
      return ExitCode.success.code;
    }

    if (!await flavorFile.exists() && renameFileName != null) {
      try {
        final converter = RenameToFlavorConverter(projectRoot: projectPath);
        await converter.convertAndSave(
          renameFileName: renameFileName,
          flavorFileName: configFile,
          overwrite: false,
          deleteRenameFile: true,
        );
        logger.info(
          '${lightGreen.wrap('🔄')} Detected $renameFileName! Converted to $configFile and removed $renameFileName.',
        );
      } catch (_) {}
    }

    final isValidate = argResults?['validate'] as bool? ?? false;
    final loader = FlavorYamlLoader(projectRoot: projectPath, fileName: configFile);

    try {
      final flavors = await loader.load();

      logger.info(
        '🚀 Loaded ${flavors.length} flavor(s) from $configFile: '
        '${flavors.map((f) => f.name).join(', ')}',
      );

      final brand = await loader.loadBrand();
      final targets = [
        for (final flavor in flavors)
          BrandTarget(flavor: flavor.name, brand: brand.resolve(flavor.name)),
      ];

      if (isValidate) {
        BrandValidator(projectRoot: projectPath).validate(targets);
        logger.info('${lightGreen.wrap('✅')} Configuration in $configFile is valid!');
        for (final target in targets) {
          if (target.brand.hasIcon) logger.info('   ${target.flavor}: icon ${target.brand.icon!.image ?? ''}'.trimRight());
          if (target.brand.hasSplash) logger.info('   ${target.flavor}: splash ${target.brand.splash!.image ?? target.brand.splash!.color ?? ''}'.trimRight());
        }
        return ExitCode.success.code;
      }

      final only = (argResults?['only'] as List<String>?) ?? const <String>[];
      final runFlavor = only.isEmpty || only.contains('flavor');
      final steps = <BrandStep>{
        if (only.isEmpty || only.contains('icon')) BrandStep.icon,
        if (only.isEmpty || only.contains('splash')) BrandStep.splash,
      };

      final generator = FlavorGenerator(
        flavors: flavors,
        projectRoot: projectPath,
      );

      final brandGenerator = BrandGenerator(
        projectRoot: projectPath,
        targets: targets,
        steps: steps,
        backup: argResults?['backup'] as bool? ?? true,
        keepConfigs: argResults?['keep-configs'] as bool? ?? false,
        extraBackupTargets: BrandGenerator.flavorBackupTargets,
        log: logger.info,
        warn: logger.warn,
      );

      // The flavor setup runs first (inside the backup) so the iOS build
      // configurations exist before flutter_launcher_icons edits them.
      final summary = await brandGenerator.run(
        beforeBrand: runFlavor ? generator.run : null,
      );

      // Point each flavor's iOS build at its own launch screen (no-op unless
      // flutter_native_splash created per-flavor storyboards).
      await IosBrandPatcher(flavors: flavors, projectRoot: projectPath).run();

      if (summary.iconTargets.isNotEmpty) {
        logger.info('${lightGreen.wrap('✅')} Generated launcher icons for: ${summary.iconTargets.join(', ')}');
      }
      if (summary.splashTargets.isNotEmpty) {
        logger.info('${lightGreen.wrap('✅')} Generated native splash screens for: ${summary.splashTargets.join(', ')}');
      }
      return ExitCode.success.code;
    } on FlavorConfigException catch (e) {
      logger.err(e.toString());
      return ExitCode.config.code;
    } on BrandConfigException catch (e) {
      logger.err(e.toString());
      return ExitCode.config.code;
    } on BrandRunException catch (e) {
      logger.err(e.toString());
      return ExitCode.software.code;
    } catch (e, stack) {
      logger.err('❌ Unexpected error while setting up flavors: $e');
      logger.err(stack.toString());
      return ExitCode.software.code;
    }
  }
}
