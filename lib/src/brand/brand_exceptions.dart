/// Base class for errors raised while reading, validating, or applying the
/// `icon:` / `splash:` (brand) configuration.
abstract class BrandException implements Exception {
  final String message;
  const BrandException(this.message);
}

/// The brand configuration is malformed or references missing files.
class BrandConfigException extends BrandException {
  const BrandConfigException(super.message);

  @override
  String toString() => '❌ Brand Configuration Error: $message';
}

/// A step of the brand pipeline failed. If a backup was taken the project has
/// already been restored by the time this is thrown.
class BrandRunException extends BrandException {
  final bool rolledBack;
  const BrandRunException(super.message, {this.rolledBack = false});

  @override
  String toString() => '❌ Brand Generation Failed: $message'
      '${rolledBack ? '\n   The project was restored from the backup.' : ''}';
}
