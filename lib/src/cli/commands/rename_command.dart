import 'dart:io';
import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;
import 'package:flutter_archkit/src/brand/brand_exceptions.dart';
import 'package:flutter_archkit/src/brand/brand_generator.dart';
import 'package:flutter_archkit/src/brand/brand_target.dart';
import 'package:flutter_archkit/src/brand/brand_validator.dart';
import 'package:flutter_archkit/src/rename/parser/rename_exceptions.dart';
import 'package:flutter_archkit/src/rename/parser/rename_yaml_loader.dart';
import 'package:flutter_archkit/src/rename/rename_generator.dart';

class RenameCommand extends Command<int> {
  @override
  String get name => 'rename';

  @override
  List<String> get aliases => const ['app_name', 'set_name', 'change_name'];

  @override
  String get description =>
      'Rename the app and package/bundle id, and generate launcher icons and native splash screens';

  RenameCommand() {
    argParser
      ..addMultiOption(
        'only',
        help: 'Run only the selected parts (default: everything in the config)',
        allowed: const ['rename', 'icon', 'splash'],
        allowedHelp: const {
          'rename': 'App name and package/bundle id',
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
        help: 'Create a sample rename.yaml configuration file at the project root',
        negatable: false,
      )
      ..addFlag(
        'validate',
        help: 'Validate the existing rename.yaml configuration file',
        negatable: false,
      )
      ..addOption(
        'config',
        help: 'Path to custom rename configuration YAML file (default: rename.yaml)',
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
    final isValidate = argResults?['validate'] as bool? ?? false;
    final configFile = argResults?['config'] as String? ?? 'rename.yaml';

    if (isInit) {
      final defaultFile = File(p.join(projectPath, configFile));
      if (await defaultFile.exists()) {
        logger.warn('⚠️ $configFile already exists at project root.');
        return ExitCode.success.code;
      }

      final flavorFile = File(p.join(projectPath, 'flavor.yaml'));
      final flavorYml = File(p.join(projectPath, 'flavor.yml'));
      if (await flavorFile.exists() || await flavorYml.exists()) {
        logger.warn(
          '⚠️ This project already uses multi-flavors (flavor.yaml).\n'
          '   App names and package configurations are managed via flavors.\n'
          '   👉 Run "archkit flavor" to apply changes.',
        );
        return ExitCode.success.code;
      }

      await defaultFile.writeAsString('''# flutter_archkit App & Package Rename Configuration
# Run "archkit rename" to apply this configuration to all platforms.
# Run "archkit flavor --init" if you want to switch to multi-flavor environments.

app_name: "My Awesome App"
package_name: "com.example.my_awesome_app"

# Optional: Platform-specific overrides
# android:
#   app_name: "My Awesome App Android"
#   package_name: "com.example.my_awesome_app"
# ios:
#   app_name: "My Awesome App iOS"
#   bundle_id: "com.example.my_awesome_app"
# web:
#   app_name: "My Awesome App Web"
#   description: "My Awesome App Web Application"
# macos:
#   app_name: "My Awesome App macOS"
#   bundle_id: "com.example.my_awesome_app"
# windows:
#   app_name: "My Awesome App Windows"
# linux:
#   app_name: "My Awesome App Linux"
#   package_name: "com.example.my_awesome_app"

# Optional: launcher icon (generated with flutter_launcher_icons)
# icon:
#   image: assets/icon/icon.png
#   adaptive_background: "#FFFFFF"        # Android adaptive icon (needs both)
#   adaptive_foreground: assets/icon/foreground.png
#   remove_alpha_ios: true
#   web: true
#   windows: true
#   macos: true

# Optional: native splash screen (generated with flutter_native_splash)
# splash:
#   color: "#FFFFFF"
#   image: assets/icon/splash.png
#   dark_color: "#111111"
#   dark_image: assets/icon/splash_dark.png
#   auto_pad: true                        # pad the Android 12 image into the safe zone
#   android_12:
#     color: "#FFFFFF"
#     icon_background_color: "#FFFFFF"
''');
      logger.info('${lightGreen.wrap('✨')} Created sample $configFile at project root.');
      return ExitCode.success.code;
    }

    // If rename file doesn't exist, check if flavor file exists
    final renameFile = File(p.join(projectPath, configFile));
    final renameYmlFile = File(p.join(projectPath, 'rename.yml'));
    if (!await renameFile.exists() && !await renameYmlFile.exists()) {
      final flavorFile = File(p.join(projectPath, 'flavor.yaml'));
      final flavorYmlFile = File(p.join(projectPath, 'flavor.yml'));
      if (await flavorFile.exists() || await flavorYmlFile.exists()) {
        logger.info(
          'ℹ️ Found flavor.yaml! This project uses multi-flavor environments.\n'
          '   App names and bundle identifiers are managed via flavor configurations.\n'
          '   👉 Run "archkit flavor" to update and apply flavor setups.',
        );
        return ExitCode.success.code;
      }
    }

    final loader = RenameYamlLoader(projectRoot: projectPath, fileName: configFile);

    try {
      final config = await loader.load();

      if (isValidate) {
        BrandValidator(projectRoot: projectPath).validate([
          BrandTarget(brand: config.brand),
        ]);
        logger.info('${lightGreen.wrap('✅')} Configuration in $configFile is valid!');
        if (config.appName != null) logger.info('   App Name: ${config.appName}');
        if (config.packageName != null) logger.info('   Package/Bundle ID: ${config.packageName}');
        if (config.androidAppName != null) logger.info('   Android App Name: ${config.androidAppName}');
        if (config.androidPackageName != null) logger.info('   Android Package: ${config.androidPackageName}');
        if (config.iosAppName != null) logger.info('   iOS App Name: ${config.iosAppName}');
        if (config.iosBundleId != null) logger.info('   iOS Bundle ID: ${config.iosBundleId}');
        if (config.brand.hasIcon) logger.info('   Icon: ${config.icon!.image ?? '(platform-specific images)'}');
        if (config.brand.hasSplash) {
          logger.info('   Splash: ${config.splash!.image ?? config.splash!.color ?? '(configured)'}');
        }
        return ExitCode.success.code;
      }

      final only = (argResults?['only'] as List<String>?) ?? const <String>[];
      final runRename = only.isEmpty || only.contains('rename');
      final steps = <BrandStep>{
        if (only.isEmpty || only.contains('icon')) BrandStep.icon,
        if (only.isEmpty || only.contains('splash')) BrandStep.splash,
      };

      final brandGenerator = BrandGenerator(
        projectRoot: projectPath,
        targets: [BrandTarget(brand: config.brand)],
        steps: steps,
        backup: argResults?['backup'] as bool? ?? true,
        keepConfigs: argResults?['keep-configs'] as bool? ?? false,
        log: logger.info,
        warn: logger.warn,
      );

      final shouldRename = runRename && config.hasRenameChange;
      var updated = <String>[];

      Future<void> renameStep() async {
        if (!shouldRename) return;

        final appNameDisplay = config.appName ??
            config.androidAppName ??
            config.iosAppName ??
            '(Platform-specific)';
        final pkgNameDisplay = config.packageName ??
            config.androidPackageName ??
            config.iosBundleId ??
            '(Platform-specific)';

        logger.info(
          '🚀 Applying rename configuration from $configFile:\n'
          '   • App Name: $appNameDisplay\n'
          '   • Package ID: $pkgNameDisplay',
        );

        updated = await RenameGenerator(
          config: config,
          projectRoot: projectPath,
        ).run();
      }

      final summary = await brandGenerator.run(beforeBrand: renameStep);

      if (shouldRename) {
        if (updated.isEmpty) {
          logger.warn(
            '⚠️ No platform directories (android, ios, web, macos, windows, linux) found in $projectPath.',
          );
        } else {
          logger.info(
            '${lightGreen.wrap('✅')} Successfully updated platforms: ${updated.join(', ')}',
          );
        }
      }

      if (summary.iconTargets.isNotEmpty) {
        logger.info('${lightGreen.wrap('✅')} Generated launcher icons.');
      }
      if (summary.splashTargets.isNotEmpty) {
        logger.info('${lightGreen.wrap('✅')} Generated native splash screens.');
      }
      if (!shouldRename && summary.isEmpty) {
        logger.warn(
          '⚠️ Nothing to do for the selected parts (${only.isEmpty ? 'all' : only.join(', ')}) in $configFile.',
        );
      }

      return ExitCode.success.code;
    } on RenameConfigException catch (e) {
      logger.err(e.toString());
      return ExitCode.config.code;
    } on BrandConfigException catch (e) {
      logger.err(e.toString());
      return ExitCode.config.code;
    } on BrandRunException catch (e) {
      logger.err(e.toString());
      return ExitCode.software.code;
    } catch (e, stack) {
      logger.err('❌ Unexpected error while renaming package/app: $e');
      logger.err(stack.toString());
      return ExitCode.software.code;
    }
  }
}
