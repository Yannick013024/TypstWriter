import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typst_writer/src/rust/api.dart';

import 'window_tester.dart';

/// Every message of the app itself: what it is about, in English and in Dutch.
const _messages = <(ProblemKind, List<String>, String, String)>[
  (
    ProblemKind.crash,
    [],
    'Typst stopped unexpectedly on this text.',
    'Typst stopte onverwacht bij het genereren van deze tekst.',
  ),
  (
    ProblemKind.pageTooLarge,
    ['12', '200', '1200000', '8192'],
    'Page 12 is too large to show at this size: 200 × 1,200,000 pixels. '
        'The maximum is 8,192 in width and height.',
    'Pagina 12 is te groot om op dit formaat te tonen: 200 × 1.200.000 pixels. '
        'Het maximum is 8.192 in breedte en hoogte.',
  ),
  (
    ProblemKind.noFolder,
    ['/a/b'],
    'This folder does not exist: /a/b',
    'Deze map bestaat niet: /a/b',
  ),
  (
    ProblemKind.notAFolder,
    ['/a/b'],
    'This is not a folder: /a/b',
    'Dit is geen map: /a/b',
  ),
  (
    ProblemKind.notText,
    ['main.typ'],
    'main.typ is not readable text (UTF-8)',
    'main.typ is geen leesbare tekst (UTF-8)',
  ),
  (
    ProblemKind.noPackages,
    [],
    'TypstWriter does not support packages yet',
    'TypstWriter ondersteunt nog geen packages',
  ),
  (
    ProblemKind.linkToOutside,
    [],
    'This link points to a place outside the project folder.',
    'Deze link verwijst naar een plek buiten de projectmap.',
  ),
];

void main() {
  testWindow('R-015: every message is in the language that the user chose', (
    window,
  ) async {
    await window.answer();
    for (final (kind, values, english, dutch) in _messages) {
      await window.type('a');
      // For the last two, Typst has a sentence too. Only ours is shown.
      await window.answerProblem(
        Problem(
          kind: kind,
          message: values.isEmpty ? 'failed to load (…)' : '',
          values: values,
          hints: const [],
        ),
      );
      await window.wait(milliseconds: 1000);
      expect(find.text(english), findsOneWidget);
      await window.click(window.button('Settings'));
      await window.click(find.text('Nederlands'));
      expect(find.text(dutch), findsOneWidget);
      expect(find.textContaining('failed'), findsNothing);
      await window.click(window.button('Instellingen'));
      await window.click(find.text('English'));
    }
  });

  for (final (name, error, english, dutch)
      in <(String, Object, String, String)>[
        (
          'that is too large',
          Problem(
            kind: _messages[1].$1,
            message: '',
            values: _messages[1].$2,
            hints: const [],
          ),
          _messages[1].$3,
          _messages[1].$4,
        ),
        (
          'that cannot be drawn',
          StateError('no memory'),
          'This page cannot be shown.',
          'Deze pagina kan niet worden getoond.',
        ),
      ]) {
    testWindow('R-015: the message of a page $name is in both languages', (
      window,
    ) async {
      await window.answer();
      window.typst.drawing.single.answer.completeError(error);
      await window.wait(milliseconds: 0);
      expect(find.text(english), findsOneWidget);
      // Without drawing the page again.
      await window.click(window.button('Settings'));
      await window.click(find.text('Nederlands'));
      expect(find.text(dutch), findsOneWidget);
      expect(window.typst.drawing, hasLength(1));
    });
  }

  testWindow('R-015: an exception while compiling gives a message in Dutch', (
    window,
  ) async {
    window.typst.compiling.last.answer.completeError(StateError('no thread'));
    await window.wait(milliseconds: 1000);
    await window.wait(milliseconds: 1000);
    expect(find.text(_messages[0].$4), findsOneWidget);
  }, languages: const [Locale('nl')]);

  test('R-015: no kind of message is forgotten in the test above', () {
    final tested = {for (final (kind, _, _, _) in _messages) kind};
    expect(tested, ProblemKind.values.toSet()..remove(ProblemKind.other));
  });

  testWindow(
    'R-015: what Typst itself says stays in English',
    languages: const [Locale('nl')],
    (window) async {
      await window.type('a');
      await window.answer(errors: ['unclosed delimiter'], hints: ['try b']);
      await window.wait(milliseconds: 1000);
      expect(find.text('unclosed delimiter'), findsOneWidget);
      expect(find.text('Tip: try b'), findsOneWidget);
    },
  );
}
