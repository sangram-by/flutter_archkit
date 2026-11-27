import '../../brand/brand_config.dart';

class RenameConfig {
  final String? appName;
  final String? packageName;

  // Platform-specific overrides
  final String? androidAppName;
  final String? androidPackageName;

  final String? iosAppName;
  final String? iosBundleId;

  final String? webAppName;
  final String? webDescription;

  final String? macosAppName;
  final String? macosBundleId;

  final String? windowsAppName;

  final String? linuxAppName;
  final String? linuxPackageName;

  /// Optional `icon:` section (launcher icon generation).
  final IconConfig? icon;

  /// Optional `splash:` section (native splash screen generation).
  final SplashConfig? splash;

  const RenameConfig({
    this.appName,
    this.packageName,
    this.androidAppName,
    this.androidPackageName,
    this.iosAppName,
    this.iosBundleId,
    this.webAppName,
    this.webDescription,
    this.macosAppName,
    this.macosBundleId,
    this.windowsAppName,
    this.linuxAppName,
    this.linuxPackageName,
    this.icon,
    this.splash,
  });

  /// The icon and splash settings as a single [BrandConfig].
  BrandConfig get brand => BrandConfig(icon: icon, splash: splash);

  String? get effectiveAndroidAppName => androidAppName ?? appName;
  String? get effectiveAndroidPackageName => androidPackageName ?? packageName;

  String? get effectiveIosAppName => iosAppName ?? appName;
  String? get effectiveIosBundleId => iosBundleId ?? packageName;

  String? get effectiveWebAppName => webAppName ?? appName;

  String? get effectiveMacosAppName => macosAppName ?? appName;
  String? get effectiveMacosBundleId => macosBundleId ?? packageName;

  String? get effectiveWindowsAppName => windowsAppName ?? appName;

  String? get effectiveLinuxAppName => linuxAppName ?? appName;
  String? get effectiveLinuxPackageName => linuxPackageName ?? packageName;

  /// Whether anything is configured: a rename, an icon, or a splash screen.
  bool get hasAnyChange => hasRenameChange || !brand.isEmpty;

  /// Whether the config asks for an app name or package/bundle id change.
  bool get hasRenameChange =>
      (appName != null && appName!.isNotEmpty) ||
      (packageName != null && packageName!.isNotEmpty) ||
      (androidAppName != null && androidAppName!.isNotEmpty) ||
      (androidPackageName != null && androidPackageName!.isNotEmpty) ||
      (iosAppName != null && iosAppName!.isNotEmpty) ||
      (iosBundleId != null && iosBundleId!.isNotEmpty) ||
      (webAppName != null && webAppName!.isNotEmpty) ||
      (webDescription != null && webDescription!.isNotEmpty) ||
      (macosAppName != null && macosAppName!.isNotEmpty) ||
      (macosBundleId != null && macosBundleId!.isNotEmpty) ||
      (windowsAppName != null && windowsAppName!.isNotEmpty) ||
      (linuxAppName != null && linuxAppName!.isNotEmpty) ||
      (linuxPackageName != null && linuxPackageName!.isNotEmpty);
}
