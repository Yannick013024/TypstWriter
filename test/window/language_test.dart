import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';

import 'window_tester.dart';

const english =
    'Nothing is saved. Copy your text before you close TypstWriter.';
const dutch =
    'Er wordt niets opgeslagen. '
    'Kopieer je tekst voordat je TypstWriter sluit.';

void main() {
  group('R-015: the window starts in the language of the computer:', () {
    <String, (List<Locale>, String)>{
      'Dutch': ([const Locale('nl', 'BE'), const Locale('en')], dutch),
      'English': ([const Locale('en', 'GB'), const Locale('nl')], english),
      'English on a French computer': ([const Locale('fr')], english),
    }.forEach((name, computer) {
      final (languages, notice) = computer;
      testWindow(name, languages: languages, (window) async {
        expect(find.text(notice), findsOneWidget);
      });
    });
  });

  testWindow('R-015: the user chooses a language in the menu', (window) async {
    await window.type('a');
    await window.click(window.button('Settings'));
    window.expectCheckedInMenu([
      'English',
      'Follow system settings',
      "Computer's accent colour",
    ]);

    await window.tester.tap(find.text('Nederlands'));
    await window.tester.pump();
    expect(find.text(dutch), findsOneWidget);
    await window.type('b');
    expect(window.text, 'abstart');
    await window.wait(milliseconds: 1000);
    expect(find.text('Nederlands'), findsNothing, reason: 'the menu closes');

    await window.click(window.button('Instellingen'));
    window.expectCheckedInMenu([
      'Nederlands',
      'Volg systeeminstellingen',
      'Accentkleur van de computer',
    ]);
    await window.click(find.text('English'));
    expect(find.text(english), findsOneWidget);
  });

  group('R-015: all texts, also for a screen reader, in', () {
    // From Typst, and the names of the languages themselves.
    const same = {'TypstWriter', 'an error', 'English', 'Nederlands'};
    <String, (Locale, Set<String>)>{
      'English': (
        const Locale('en'),
        {
          'Settings',
          'Language',
          'Appearance',
          'Light',
          'Dark',
          'Follow system settings',
          "Computer's accent colour",
          'About TypstWriter',
          'A Typst editor for papers. '
              'Free software under the Apache 2.0 licence.',
          'Close',
          english,
          'Hint: try b',
          'and 2 more',
          'Typst has been busy for more than 10 seconds. '
              'The page shows an older version. If this does not stop, copy '
              'your text and restart TypstWriter.',
        },
      ),
      'Dutch': (
        const Locale('nl'),
        {
          'Instellingen',
          'Taal',
          'Weergave',
          'Licht',
          'Donker',
          'Volg systeeminstellingen',
          'Accentkleur van de computer',
          'Over TypstWriter',
          'Een Typst-editor voor papers. '
              'Vrije software onder de Apache 2.0-licentie.',
          'Sluiten',
          dutch,
          'Tip: try b',
          'en nog 2',
          'Typst is al meer dan 10 seconden bezig. '
              'De pagina toont een oudere versie. Als dit niet stopt, kopieer '
              'dan je tekst en start TypstWriter opnieuw.',
        },
      ),
    }.forEach((name, language) {
      final (locale, own) = language;
      testWindow(name, languages: [locale], (window) async {
        final screenReader = window.tester.ensureSemantics();
        final found = <String>{};
        await window.answer(pages: 1);
        await window.type('a');
        await window.answer(errors: ['an error', '2', '3'], hints: ['try b']);
        await window.wait(milliseconds: 1000);
        found.addAll(window.allTexts);
        await window.type('b');
        await window.wait(milliseconds: 10000);
        found.addAll(window.allTexts);

        await window.click(find.byType(M3EIconButton));
        found.addAll(window.allTexts);
        await window.click(find.textContaining(' TypstWriter').last);
        found.addAll(window.allTexts);
        expect(found, {...same, ...own});
        screenReader.dispose();
      });
    });
  });

  test('R-015: no text for the user outside the two languages', () {
    // Two known gaps. These files change in feature 2, which translates them.
    const later = {
      'Typst stopped unexpectedly on this text.',
      'This page cannot be shown.',
    };
    // A capital letter, and at least one more word.
    final sentence = RegExp(r'''['"]([A-Z][a-z]*( [^'"]+)+)['"]''');
    final found = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            !const {
              'english.dart',
              'dutch.dart',
            }.contains(file.uri.pathSegments.last))
          for (final line in file.readAsLinesSync())
            if (!line.trimLeft().startsWith('//'))
              for (final match in sentence.allMatches(line)) match[1],
    ];
    expect(found.toSet(), {...later, 'Courier New'}, reason: 'also a font');
  });
}
