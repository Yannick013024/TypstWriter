import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/editor/editor.dart';
import 'package:typst_writer/window/app.dart';

import 'image_difference.dart';
import 'window_tester.dart';

/// R-016: the window looks like the approved images in test/window/images. After
/// a change that the programmer approved, make them again on a Mac with:
/// flutter test --update-goldens test/window/images_test.dart
void main() {
  goldenFileComparator = _AlmostEqual(
    (goldenFileComparator as LocalFileComparator).basedir,
  );

  const text = '= A small paper\n\nText can be *bold*.\n\nThis is fuot.\n';
  for (final dark in const [false, true]) {
    final mode = dark ? 'dark' : 'light';

    void testImage(
      String name,
      Future<Finder> Function(WindowTester window) show,
    ) => testWindow(
      'R-016: $name, $mode',
      dark: dark,
      roboto: true,
      text: text,
      (window) async {
        await window.answer();
        final part = await show(window);
        await expectLater(part, matchesGoldenFile('images/${name}_$mode.png'));
      },
    );

    testImage('window', (window) async {
      await window.type(' ');
      await window.answer(
        errors: ['unclosed delimiter', '2'],
        hints: ['a hint'],
      );
      await window.wait(milliseconds: 1000);
      return find.byType(WindowApp);
    });
    testImage('menu', (window) async {
      await window.click(window.button('Settings'));
      return find.byType(WindowApp);
    });
    testImage('dialog', (window) async {
      await window.click(window.button('Settings'));
      await window.click(find.text('About TypstWriter'));
      return find.byType(WindowApp);
    });
    testImage('editor', (window) async {
      final editor = find.byType(EditorView);
      final start = text.indexOf('fuot');
      window.tester
          .widget<EditorView>(editor)
          .controller
          .underline(TextRange(start: start, end: start + 4));
      // A double click selects a word.
      final word = window.tester.getTopLeft(editor) + const Offset(50, 12);
      await window.tester.tapAt(word);
      await window.wait(milliseconds: 100);
      await window.tester.tapAt(word);
      await window.wait(milliseconds: 100);
      return editor;
    });
  }
}

/// The images come from a Mac, and there they must be exactly the same. Windows
/// and Linux draw the edges of letters slightly differently.
class _AlmostEqual extends LocalFileComparator {
  _AlmostEqual(Uri folder) : super(folder.resolve('images_test.dart'));

  @override
  Future<bool> compare(Uint8List image, Uri golden) async {
    final approved = Uint8List.fromList(await getGoldenBytes(golden));
    final result = await GoldenFileComparator.compareLists(image, approved);
    if (result.passed) return true;
    final difference = await findDifference(image, approved);
    if (!Platform.isMacOS && difference == null) return true;
    final files = await generateFailureOutput(result, golden, basedir);
    throw FlutterError('$files\n${difference ?? ''}');
  }
}
