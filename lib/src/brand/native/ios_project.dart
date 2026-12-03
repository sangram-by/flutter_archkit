import 'dart:io';

import 'package:dart_xcodeproj/dart_xcodeproj.dart';
import 'package:path/path.dart' as p;

/// Edits `ios/Runner.xcodeproj/project.pbxproj` for generated brand assets.
class IosProjectEditor {
  IosProjectEditor(this.projectRoot);

  final String projectRoot;

  static const _modes = ['Debug', 'Profile', 'Release'];

  String get _xcodeprojPath => p.join(projectRoot, 'ios', 'Runner.xcodeproj');

  /// Without a project file there is nothing to edit (for example a project
  /// without an `ios/` folder, or a test fixture).
  bool get _hasProject =>
      File(p.join(_xcodeprojPath, 'project.pbxproj')).existsSync();

  /// The default `LaunchScreen.storyboard` entry (a variant group in a
  /// Flutter project). New launch screens are added next to it.
  static bool _isDefaultLaunchScreen(AbstractObject object) {
    const name = 'LaunchScreen.storyboard';
    if (object is PBXFileReference) {
      return object.name == name || object.path == name;
    }
    if (object is PBXGroup) {
      return object.name == name || object.path == name;
    }
    return false;
  }

  /// Points the `<Mode>-<flavor>` build configurations of every native target
  /// at the app icon set [setName].
  Future<void> setAppIconSet({
    required String flavor,
    required String setName,
  }) async {
    if (!_hasProject) return;
    final project = await XcodeProject.open(_xcodeprojPath);
    for (final target in project.targets.whereType<PBXNativeTarget>()) {
      final list = target.buildConfigurationList;
      if (list == null) continue;
      for (final mode in _modes) {
        final config = list['$mode-$flavor'];
        if (config == null) continue;
        config.buildSettings = {
          ...Map<String, dynamic>.from(config.buildSettings),
          'ASSETCATALOG_COMPILER_APPICON_NAME': setName,
        };
      }
    }
    await project.save();
  }

  /// Adds the storyboard [fileName] (in `Runner/Base.lproj`) to the Runner
  /// group and its resources build phase, so Xcode bundles it. Does nothing
  /// when the storyboard is already registered.
  Future<void> registerStoryboard(String fileName) async {
    if (!_hasProject) return;
    final project = await XcodeProject.open(_xcodeprojPath);

    final registered = project.files
        .whereType<PBXFileReference>()
        .any((f) => f.path?.endsWith(fileName) == true || f.name == fileName);
    if (registered) return;

    final runnerGroup = project.groups.cast<PBXGroup?>().firstWhere(
              (g) => g!.children.any(_isDefaultLaunchScreen),
              orElse: () => null,
            ) ??
        project.mainGroup;

    final reference = project.newObject<PBXFileReference>(
      (g, u) => PBXFileReference(g, u),
    );
    reference.name = fileName;
    reference.path = 'Base.lproj/$fileName';
    reference.sourceTree = '<group>';
    reference.lastKnownFileType = 'file.storyboard';
    runnerGroup.children.add(reference);

    final runner = project.targets
        .whereType<PBXNativeTarget>()
        .firstWhere((t) => t.name == 'Runner');
    final resources =
        runner.buildPhases.whereType<PBXResourcesBuildPhase>().first;
    final buildFile = project.newObject<PBXBuildFile>(
      (g, u) => PBXBuildFile(g, u),
    );
    buildFile.fileRef = reference;
    resources.files.add(buildFile);

    await project.save();
  }
}
