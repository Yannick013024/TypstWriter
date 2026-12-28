import 'dart:io';

/// Lets `tool/make_papers.py` write the 200-page paper into a new folder.
Directory makeLongPaper() {
  final folder = Directory.systemTemp.createTempSync('typstwriter_paper_');
  // On Windows, `python3` is often only a link to the Microsoft Store.
  final names = Platform.isWindows ? ['python', 'python3'] : ['python3'];
  for (final python in names) {
    try {
      final run = Process.runSync(python, ['tool/make_papers.py', folder.path]);
      if (run.exitCode == 0) return folder;
      stderr.write(run.stderr);
    } on ProcessException {
      continue; // This name does not exist here.
    }
  }
  folder.deleteSync(recursive: true);
  throw StateError('tool/make_papers.py failed. It needs Python 3.');
}
