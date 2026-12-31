import 'dart:io';

import '../src/rust/api.dart';
import '../window/texts.dart';

/// Splits the path of a `.typ` file into the folder of the paper and the name of
/// its main file. Throws a [Problem] for the user, in the language of [texts], if
/// there is no such file.
({String folder, String mainFile}) findPaper(String path, Texts texts) {
  if (FileSystemEntity.isFileSync(path)) {
    final file = File(path);
    final name = file.uri.pathSegments.last;
    // Hidden files start with a dot. macOS makes such copies on a USB stick.
    if (name.endsWith('.typ') && !name.startsWith('.')) {
      return (folder: file.parent.path, mainFile: name);
    }
  }
  final exists =
      FileSystemEntity.typeSync(path) != FileSystemEntityType.notFound;
  final message = exists ? texts.notAPaper : texts.notFound;
  throw Problem(
    kind: ProblemKind.other,
    message: '$message\n$path',
    values: const [],
    hints: const [],
  );
}
