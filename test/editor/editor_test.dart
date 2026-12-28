import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/editor/editor.dart';

import 'mac_keyboard.dart';

void main() {
  testEditor('R-004: a typed letter appears in the text', '', (editor) async {
    await editor.keyboard.type('a');
    expect(editor.text, 'a');
  });

  testEditor('R-004: a bracket is not closed automatically', '', (e) async {
    await e.keyboard.type('#text(red)[');
    expect(e.text, '#text(red)[');
  });
}

/// The editor on a simulated Mac, on every system that runs the tests.
void testEditor(
  String name,
  String text,
  Future<void> Function(EditorTester editor) test,
) {
  testWidgets(name, (tester) async {
    final editor = EditorTester(tester, EditorController(text: text));
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        builder: (context, _) => EditorView(controller: editor.controller),
      ),
    );
    await tester.pump();
    await test(editor);

    // The cursor of re_editor keeps blinking until the editor is gone.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    editor.controller.dispose();
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}

class EditorTester {
  EditorTester(this.tester, this.controller) : keyboard = MacKeyboard(tester);

  final WidgetTester tester;
  final EditorController controller;
  final MacKeyboard keyboard;

  String get text => controller.text;
}
