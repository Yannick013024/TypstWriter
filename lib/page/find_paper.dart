import 'dart:io';

import '../src/rust/api.dart';
import '../window/texts.dart';

/// Finds the main file of the paper in this folder, or takes the path of a
/// `.typ` file. Throws a [Problem] for the user, in the language of [texts], if
/// there is no such file.
({String folder, String mainFile}) findPaper(String path, Texts texts) {
  Problem problem(String message) =>
      Problem(message: '$message\n$path', hints: const []);

  switch (FileSystemEntity.typeSync(path)) {
    case FileSystemEntityType.directory:
      final names = <String>[];
      try {
        for (final entry in Directory(path).listSync()) {
          if (_isPaper(entry.path)) names.add(_name(entry));
        }
      } on FileSystemException {
        throw problem(texts.unreadableFolder);
      }
      if (names.contains('main.typ')) {
        return (folder: path, mainFile: 'main.typ');
      }
      if (names.isEmpty) throw problem(texts.noPaper);
      if (names.length > 1) {
        names.sort();
        throw problem(texts.severalPapers(names.join(', ')));
      }
      return (folder: path, mainFile: names.single);
    case FileSystemEntityType.notFound:
      throw problem(texts.notFound);
    default:
      if (!_isPaper(path)) {
        throw problem(texts.notAPaper);
      }
      final file = File(path);
      return (folder: file.parent.path, mainFile: _name(file));
  }
}

/// Hidden files start with a dot. macOS makes such copies on a USB stick.
bool _isPaper(String path) {
  final name = _name(File(path));
  return name.endsWith('.typ') &&
      !name.startsWith('.') &&
      FileSystemEntity.isFileSync(path);
}

String _name(FileSystemEntity entry) => entry.uri.pathSegments.last;
