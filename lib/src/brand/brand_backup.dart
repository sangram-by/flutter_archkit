import 'dart:io';

import 'package:path/path.dart' as p;

import 'brand_exceptions.dart';

/// Backs up the files a brand run may change, and restores them on failure.
///
/// Targets are paths relative to the project root. A target that did not exist
/// when the backup was taken is deleted on [restore], so files created by a
/// failed run do not stay behind. Build outputs and dependency folders
/// (`build`, `.gradle`, `Pods`, ...) are neither copied nor deleted.
class BrandBackup {
  /// Files and folders a rename, flavor, icon, or splash run can modify.
  static const defaultTargets = [
    'pubspec.yaml',
    'android',
    'ios',
    'web',
    'macos',
    'windows',
    'linux',
  ];

  /// Folder names that are skipped everywhere (build output, caches, pods).
  static const _excludedNames = {
    'build',
    '.gradle',
    '.symlinks',
    'Pods',
    'DerivedData',
    '.dart_tool',
  };

  static const directoryName = '.archkit_backup';
  static const _manifestName = '.manifest';

  final String projectRoot;
  final List<String> targets;

  BrandBackup({
    required this.projectRoot,
    List<String> extraTargets = const [],
  }) : targets = [...defaultTargets, ...extraTargets];

  Directory get _dir => Directory(p.join(projectRoot, directoryName));

  /// Copies every existing target into the backup folder.
  ///
  /// Throws [BrandRunException] if a backup from an earlier, interrupted run
  /// is still present, because overwriting it would lose the original files.
  Future<void> create() async {
    if (await _dir.exists()) {
      throw const BrandRunException(
        'A backup from an earlier run was found in "$directoryName". '
        'Restore your files from it (or delete the folder if the project is '
        'fine) and run again.',
      );
    }
    await _dir.create(recursive: true);

    final existing = <String>[];
    for (final target in targets) {
      final path = p.join(projectRoot, target);
      final type = FileSystemEntity.typeSync(path, followLinks: false);
      if (type == FileSystemEntityType.notFound) continue;
      existing.add(target);
      final destination = p.join(_dir.path, target);
      if (type == FileSystemEntityType.directory) {
        await _copyDirectory(Directory(path), Directory(destination));
      } else if (type == FileSystemEntityType.file) {
        await Directory(p.dirname(destination)).create(recursive: true);
        await File(path).copy(destination);
      }
    }
    await File(p.join(_dir.path, _manifestName))
        .writeAsString(existing.join('\n'));
  }

  /// Puts every target back as it was when [create] ran, then removes the
  /// backup folder.
  Future<void> restore() async {
    if (!await _dir.exists()) return;

    final manifest = File(p.join(_dir.path, _manifestName));
    final existed = await manifest.exists()
        ? (await manifest.readAsString()).split('\n').toSet()
        : <String>{};

    for (final target in targets) {
      final path = p.join(projectRoot, target);
      final source = p.join(_dir.path, target);
      final type = FileSystemEntity.typeSync(path, followLinks: false);

      if (type == FileSystemEntityType.directory) {
        await _clearDirectory(Directory(path));
      } else if (type == FileSystemEntityType.file) {
        await File(path).delete();
      }

      if (!existed.contains(target)) {
        // It did not exist before the run: remove what is left of it.
        final dir = Directory(path);
        if (await dir.exists() && (await dir.list().isEmpty)) {
          await dir.delete();
        }
        continue;
      }

      final sourceType = FileSystemEntity.typeSync(source, followLinks: false);
      if (sourceType == FileSystemEntityType.directory) {
        await _copyDirectory(Directory(source), Directory(path));
      } else if (sourceType == FileSystemEntityType.file) {
        await Directory(p.dirname(path)).create(recursive: true);
        await File(source).copy(path);
      }
    }

    await discard();
  }

  /// Deletes the backup folder.
  ///
  /// Windows often keeps a freshly copied folder locked for a moment
  /// (indexer, antivirus), so a locked delete is retried before it fails.
  Future<void> discard() async {
    if (!await _dir.exists()) return;

    Object? lastError;
    for (var attempt = 0; attempt < 5; attempt++) {
      try {
        await _dir.delete(recursive: true);
        return;
      } on FileSystemException catch (error) {
        lastError = error;
        await Future<void>.delayed(Duration(milliseconds: 250 * (attempt + 1)));
      }
    }
    Error.throwWithStackTrace(lastError!, StackTrace.current);
  }

  Future<void> _copyDirectory(Directory source, Directory destination) async {
    await destination.create(recursive: true);
    await for (final entity in source.list(followLinks: false)) {
      final name = p.basename(entity.path);
      if (entity is Directory) {
        if (_excludedNames.contains(name)) continue;
        await _copyDirectory(entity, Directory(p.join(destination.path, name)));
      } else if (entity is File) {
        await entity.copy(p.join(destination.path, name));
      }
    }
  }

  /// Deletes the contents of [directory] except the excluded folders.
  Future<void> _clearDirectory(Directory directory) async {
    await for (final entity in directory.list(followLinks: false)) {
      final name = p.basename(entity.path);
      if (entity is Directory) {
        if (_excludedNames.contains(name)) continue;
        await _clearDirectory(entity);
        if (await entity.list().isEmpty) await entity.delete();
      } else {
        await entity.delete();
      }
    }
  }
}
