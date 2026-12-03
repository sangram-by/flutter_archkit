import 'dart:io';

import 'package:path/path.dart' as p;

/// Writes a file below [base], creating folders as needed.
void writeAssetBytes(String base, String relative, List<int> bytes) {
  final file = File(p.join(base, relative));
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(bytes);
}

/// Writes a text file below [base], creating folders as needed.
void writeAssetText(String base, String relative, String text) {
  final file = File(p.join(base, relative));
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(text);
}

/// Deletes [relative] under [base] when it exists, recursively.
void deleteAssetDir(String base, String relative) {
  final dir = Directory(p.join(base, relative));
  if (dir.existsSync()) dir.deleteSync(recursive: true);
}

/// Deletes [relative] under [base] when the file exists.
void deleteAssetFile(String base, String relative) {
  final file = File(p.join(base, relative));
  if (file.existsSync()) file.deleteSync();
}

/// Deletes [fileName] from every `drawable*` folder under [base] except
/// [keepFolder].
///
/// Android picks the most specific folder, so a leftover
/// `drawable-xxhdpi/<name>` from another tool would hide the file written to
/// `drawable-nodpi`.
void deleteShadowingDrawables(
  String base,
  String fileName, {
  required String keepFolder,
}) {
  final root = Directory(base);
  if (!root.existsSync()) return;
  for (final folder in root.listSync().whereType<Directory>()) {
    final name = p.basename(folder.path);
    final isDrawable = name == 'drawable' || name.startsWith('drawable-');
    if (!isDrawable || name == keepFolder) continue;
    final file = File(p.join(folder.path, fileName));
    if (file.existsSync()) file.deleteSync();
  }
}

/// Removes `<color name="[colorName]">` from every `values/*.xml` file under
/// [base] except [exceptFile], so the same color is not defined twice (a
/// build error). A file left with no resources is deleted.
void removeDuplicateColor(
  String base,
  String colorName, {
  required String exceptFile,
}) {
  final dir = Directory(p.join(base, 'values'));
  if (!dir.existsSync()) return;
  final color = RegExp(
    '[ \\t]*<color name="${RegExp.escape(colorName)}">[^<]*</color>[ \\t]*\\r?\\n?',
  );
  final empty = RegExp(r'<resources[^>]*>\s*</resources>');
  for (final file in dir.listSync().whereType<File>()) {
    if (!file.path.endsWith('.xml') || p.basename(file.path) == exceptFile) {
      continue;
    }
    final text = file.readAsStringSync();
    if (!color.hasMatch(text)) continue;
    final next = text.replaceAll(color, '');
    final withoutComments = next.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
    if (empty.hasMatch(withoutComments)) {
      file.deleteSync();
    } else {
      file.writeAsStringSync(next);
    }
  }
}
