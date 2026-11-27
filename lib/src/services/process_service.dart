import 'dart:io';

class ProcessService {
  /// Runs a Flutter CLI command, trying `flutter` first, and falling back to `fvm flutter`
  /// if `flutter` is not found or fails in an FVM-only environment.
  Future<ProcessResult> _runFlutterCommand({
    required List<String> flutterArgs,
    String? workingDirectory,
  }) async {
    // 1. Try standard 'flutter' executable
    try {
      final result = await Process.run(
        'flutter',
        flutterArgs,
        workingDirectory: workingDirectory,
        runInShell: true,
      );
      if (result.exitCode == 0) {
        return result;
      }
    } catch (_) {}

    // 2. Fallback to 'fvm flutter' for FVM environments
    try {
      final fvmResult = await Process.run(
        'fvm',
        ['flutter', ...flutterArgs],
        workingDirectory: workingDirectory,
        runInShell: true,
      );
      if (fvmResult.exitCode == 0) {
        return fvmResult;
      }
    } catch (_) {}

    // 3. Final attempt using standard 'flutter' to capture exitCode & output
    return Process.run(
      'flutter',
      flutterArgs,
      workingDirectory: workingDirectory,
      runInShell: true,
    );
  }

  /// Exit codes a shell reports when the executable itself was not found
  /// (127 on POSIX shells, 9009 on Windows `cmd`).
  static bool _isCommandNotFound(int exitCode) =>
      exitCode == 127 || exitCode == 9009;

  /// Runs [tool] (for example `flutter` or `dart`). Only when the tool cannot
  /// be found does it retry through `fvm <tool>`; a command that ran and
  /// failed is never re-run.
  Future<ProcessResult> _runTool(
    String tool,
    List<String> args, {
    String? workingDirectory,
  }) async {
    try {
      final result = await Process.run(
        tool,
        args,
        workingDirectory: workingDirectory,
        runInShell: true,
      );
      if (!_isCommandNotFound(result.exitCode)) return result;
    } on ProcessException {
      // fall through to FVM
    }

    try {
      return await Process.run(
        'fvm',
        [tool, ...args],
        workingDirectory: workingDirectory,
        runInShell: true,
      );
    } on ProcessException {
      // fall through to the plain tool so the caller sees its real error
    }

    return Process.run(
      tool,
      args,
      workingDirectory: workingDirectory,
      runInShell: true,
    );
  }

  /// Runs `flutter <args>` in [workingDirectory].
  Future<ProcessResult> runFlutter(
    List<String> args, {
    String? workingDirectory,
  }) =>
      _runTool('flutter', args, workingDirectory: workingDirectory);

  /// Runs `dart <args>` in [workingDirectory].
  Future<ProcessResult> runDart(
    List<String> args, {
    String? workingDirectory,
  }) =>
      _runTool('dart', args, workingDirectory: workingDirectory);

  /// Adds [packages] to the project's `pubspec.yaml` with `dart pub add`.
  ///
  /// `dart pub add` is used instead of `flutter pub add` because the Flutter
  /// tool exits with an error on Windows when Developer Mode (symlink
  /// support) is off, even after the dependency was added successfully.
  Future<ProcessResult> runFlutterPubAdd({
    required String projectPath,
    required List<String> packages,
    bool dev = false,
  }) =>
      runDart(
        ['pub', 'add', if (dev) '--dev', ...packages],
        workingDirectory: projectPath,
      );

  Future<ProcessResult> runFlutterCreate({
    required String name,
    required String organization,
    required List<String> platforms,
    String? workingDirectory,
  }) async {
    final args = [
      'create',
      '--org',
      organization,
    ];
    if (platforms.isNotEmpty) {
      args.addAll(['--platforms', platforms.join(',')]);
    }
    args.add(name);

    return _runFlutterCommand(
      flutterArgs: args,
      workingDirectory: workingDirectory,
    );
  }

  Future<ProcessResult> runFlutterPubGet({
    required String projectPath,
  }) async {
    return _runFlutterCommand(
      flutterArgs: ['pub', 'get'],
      workingDirectory: projectPath,
    );
  }
}
