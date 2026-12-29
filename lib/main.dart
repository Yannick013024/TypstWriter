import 'dart:io';

import 'package:flutter/widgets.dart';

import 'page/find_paper.dart';
import 'page/paper_window.dart';
import 'src/rust/api.dart';
import 'src/rust/frb_generated.dart';

/// Starts the app. [args] has the folder of a paper, or the path of a `.typ`
/// file, if the user gave one in the terminal.
Future<void> main(List<String> args) async {
  await RustLib.init();
  runApp(await openPaper(args.firstOrNull ?? _samplePaper));
}

/// The folder in which Flutter puts `assets/sample/` next to the program.
String get _samplePaper {
  final program = File(Platform.resolvedExecutable).parent;
  final data = Platform.isMacOS
      ? '${program.parent.path}/Frameworks/App.framework/Resources'
      : '${program.path}/data';
  return '$data/flutter_assets/assets/sample';
}

/// The window with this paper, or with the reason why it cannot be opened.
Future<Widget> openPaper(String path) async {
  try {
    final (:folder, :mainFile) = findPaper(path);
    final paper = await Paper.open(folder: folder, mainFile: mainFile);
    return _app(PaperWindow(paper: paper, text: await paper.text()));
  } on Problem catch (problem) {
    const style = TextStyle(color: Color(0xFF000000), fontSize: 16);
    return _app(
      Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Text(problem.message, style: style),
        ),
      ),
    );
  }
}

Widget _app(Widget window) => WidgetsApp(
  title: 'TypstWriter',
  color: const Color(0xFFFFFFFF),
  debugShowCheckedModeBanner: false,
  builder: (context, _) =>
      ColoredBox(color: const Color(0xFFFFFFFF), child: window),
);
