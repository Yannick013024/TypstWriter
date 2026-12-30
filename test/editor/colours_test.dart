import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/editor/editor.dart';

import 'editor_tester.dart';

void main() {
  const dark = EditorColours(
    text: _InRelease(0xFFEEEEEE),
    underline: _InRelease(0xFFFF9999),
  );
  const light = EditorColours(
    text: _InRelease(0xFF111111),
    underline: _InRelease(0xFF990000),
  );
  const paleUnderline = EditorColours(
    text: _InRelease(0xFF111111),
    underline: _InRelease(0xFFFF9999),
  );

  for (final (name, from, to) in const [
    ('dark to light', dark, light),
    ('light to dark', light, dark),
    ('another underline', light, paleUnderline),
  ]) {
    testEditor(
      'R-017: every line has the new colours at once in a release build: $name',
      'een fout\ntwee\ndrie fout\nvier',
      (e) async {
        Future<void> show(EditorColours colours) => e.tester.pumpWidget(
          WidgetsApp(
            color: const Color(0xFFFFFFFF),
            debugShowCheckedModeBanner: false,
            builder: (context, _) =>
                EditorView(controller: e.controller, colours: colours),
          ),
        );
        await show(from);
        e.underlineWord('fout');
        await e.tester.pump();
        expect(e.lineColours, List.filled(4, from.text));
        expect(e.underlineColours, [from.underline]);

        await show(to);
        expect(e.lineColours, List.filled(4, to.text));
        expect(e.underlineColours, [to.underline]);
      },
    );
  }
}

/// A colour as in the app that a user has: Flutter takes the text form of its own
/// classes out of a release build. So a colour that changes looks the same there
/// to code that uses this text.
class _InRelease extends Color {
  const _InRelease(super.value);

  @override
  String toString() => "Instance of 'Color'";
}
