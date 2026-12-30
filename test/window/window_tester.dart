import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/editor/editor.dart';
import 'package:typst_writer/page/paper_window.dart';
import 'package:typst_writer/src/rust/api.dart';

import '../editor/mac_keyboard.dart';
import '../page/fake_paper.dart';

/// The window on a simulated Mac, with a stand-in for Rust.
void testWindow(String name, Future<void> Function(WindowTester window) test) {
  testWidgets(name, (tester) async {
    tester.view
      ..physicalSize = const Size(1000, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final window = WindowTester(tester);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        builder: (context, _) =>
            PaperWindow(paper: window.typst, text: 'start'),
      ),
    );
    await tester.pump();
    await test(window);
    await window.close();
  }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));
}

class WindowTester {
  WindowTester(this.tester) : keyboard = MacKeyboard(tester);

  final WidgetTester tester;
  final MacKeyboard keyboard;
  final typst = FakePaper();
  bool _clicked = false;

  /// Types at the start of the text, or where the last letter was typed.
  Future<void> type(String letters) async {
    if (!_clicked) {
      final editor = tester.getTopLeft(find.byType(EditorView));
      await tester.tapAt(editor + const Offset(2, 12));
      await tester.pump();
      _clicked = true;
    }
    await keyboard.type(letters);
  }

  String get text =>
      tester.widget<EditorView>(find.byType(EditorView)).controller.text;

  Future<void> press(LogicalKeyboardKey key, LogicalKeyboardKey held) async {
    await tester.sendKeyDownEvent(held, platform: 'macos');
    await tester.sendKeyEvent(key, platform: 'macos');
    await tester.sendKeyUpEvent(held, platform: 'macos');
    await tester.pump();
  }

  /// Typst answers with pages, or with errors.
  Future<void> answer({
    int pages = 1,
    List<String> errors = const [],
    List<String> hints = const [],
  }) async {
    typst.compiling.last.answer.complete(
      Compiled(
        pages: List.filled(pages, a4),
        problems: [
          for (final error in errors) Problem(message: error, hints: hints),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> wait({required int milliseconds}) =>
      tester.pump(Duration(milliseconds: milliseconds));

  /// The cursor of re_editor keeps blinking until the editor is gone.
  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }
}
