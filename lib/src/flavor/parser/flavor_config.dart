import '../../brand/brand_config.dart';

/// Represents a single build flavor (dev, staging, prod, etc.)
class FlavorConfig {
  final String name; // e.g. "dev"
  final String appName; // e.g. "MyApp Dev"
  final String? androidAppName; // Optional platform override e.g. "Aritra Android"
  final String? iosAppName; // Optional platform override e.g. "Aritra iOS"
  final String applicationId; // e.g. "com.example.app.dev"
  final String bundleId; // e.g. "com.example.app.dev"
  final String baseUrl; // e.g. "https://dev.api.example.com"

  /// Optional per-flavor `icon:` / `splash:` overrides. These are merged on
  /// top of the shared `brand:` section (see [FlavorBrandConfig.resolve]).
  final BrandConfig brand;

  const FlavorConfig({
    required this.name,
    required this.appName,
    this.androidAppName,
    this.iosAppName,
    required this.applicationId,
    required this.bundleId,
    required this.baseUrl,
    this.brand = BrandConfig.empty,
  });

  String get effectiveAndroidAppName =>
      (androidAppName != null && androidAppName!.trim().isNotEmpty)
          ? androidAppName!.trim()
          : appName;

  String get effectiveIosAppName =>
      (iosAppName != null && iosAppName!.trim().isNotEmpty)
          ? iosAppName!.trim()
          : appName;

  Map<String, String> toTemplateVars() => {
    'FLAVOR_NAME': name,
    'APP_NAME': appName,
    'ANDROID_APP_NAME': effectiveAndroidAppName,
    'IOS_APP_NAME': effectiveIosAppName,
    'APPLICATION_ID': applicationId,
    'BUNDLE_ID': bundleId,
    'BASE_URL': baseUrl,
  };
}

/// The shared `brand:` section of `flavor.yaml` plus the per-flavor
/// overrides, with a helper to compute the effective brand of one flavor.
class FlavorBrandConfig {
  /// Settings from the top-level `brand:` section, applied to every flavor.
  final BrandConfig shared;

  /// Per-flavor overrides keyed by flavor name (only flavors that define
  /// `icon:` / `splash:` appear here).
  final Map<String, BrandConfig> overrides;

  const FlavorBrandConfig({
    this.shared = BrandConfig.empty,
    this.overrides = const {},
  });

  /// The effective icon/splash of [flavorName]: the per-flavor keys deep-merged
  /// over the shared brand.
  BrandConfig resolve(String flavorName) =>
      shared.merge(overrides[flavorName]);

  bool get isEmpty =>
      shared.isEmpty && overrides.values.every((brand) => brand.isEmpty);
}
