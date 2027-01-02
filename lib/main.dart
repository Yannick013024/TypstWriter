import 'dart:io';

import 'package:flutter/widgets.dart';

import 'page/find_paper.dart';
import 'page/paper_window.dart';
import 'src/rust/api.dart';
import 'src/rust/frb_generated.dart';
import 'window/app.dart';
import 'window/settings.dart';
import 'window/texts.dart';

/// Starts the app. [args] has the path of a `.typ` file, if the user gave one in
/// the terminal.
Future<void> main(List<String> args) async {
  // Otherwise the language of the computer is not known yet.
  WidgetsFlutterBinding.ensureInitialized();
  // Asked now, so that the answer can come while Rust starts. The paper only opens
  // after that.
  final accent = readAccent();
  await RustLib.init();
  runApp(
    await openPaper(
      args.firstOrNull ?? _samplePaper,
      accent: await inTime(accent),
    ),
  );
}

/// The main file of the sample paper. Flutter puts it next to the program.
String get _samplePaper {
  final program = File(Platform.resolvedExecutable).parent;
  final data = Platform.isMacOS
      ? '${program.parent.path}/Frameworks/App.framework/Resources'
      : '${program.path}/data';
  return '$data/flutter_assets/assets/sample/main.typ';
}

/// The window with this paper, or with the reason why it cannot be opened.
Future<Widget> openPaper(String path, {StartAccent? accent}) async {
  try {
    final (:folder, :mainFile) = findPaper(path, Texts.ofComputer());
    final paper = await Paper.open(folder: folder, mainFile: mainFile);
    return WindowApp(
      accent: accent,
      child: PaperWindow(paper: paper, text: await paper.text()),
    );
  } on Problem catch (problem) {
    return WindowApp(
      accent: accent,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          // Gives the context inside `WindowApp`, where the language is.
          child: Builder(
            builder: (context) => Text(
              WindowSettings.of(context).texts.problem(problem),
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),
      ),
    );
  }
}
