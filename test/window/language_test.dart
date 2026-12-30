import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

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
    window.expectCheckedInMenu(['English']);

    await window.tester.tap(find.text('Nederlands'));
    await window.tester.pump();
    expect(find.text(dutch), findsOneWidget);
    await window.type('b');
    expect(window.text, 'abstart');
    await window.wait(milliseconds: 1000);
    expect(find.text('Nederlands'), findsNothing, reason: 'the menu closes');

    await window.click(window.button('Instellingen'));
    window.expectCheckedInMenu(['Nederlands']);
    await window.click(find.text('English'));
    expect(find.text(english), findsOneWidget);
  });
}
