import 'brand_config.dart';

/// A part of the app that gets its own icon and splash screen.
///
/// Non-flavor projects have exactly one target with a null [flavor]. Flavor
/// projects have one target per flavor, each holding the shared brand merged
/// with that flavor's overrides.
class BrandTarget {
  /// The flavor name, or `null` when the whole app shares one brand.
  final String? flavor;
  final BrandConfig brand;

  const BrandTarget({this.flavor, required this.brand});

  /// Short label used in log and error messages.
  String get label => flavor == null ? 'app' : 'flavor "$flavor"';

  /// A file-system friendly id (used for temporary asset folders).
  String get id => flavor ?? 'default';

  BrandTarget copyWith({BrandConfig? brand}) =>
      BrandTarget(flavor: flavor, brand: brand ?? this.brand);
}
