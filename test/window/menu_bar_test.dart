import 'package:flutter_test/flutter_test.dart';

import 'window_tester.dart';

void main() {
  const english = {
    'TypstWriter': [
      'About TypstWriter',
      '-',
      'Hide TypstWriter ⌘H',
      'Hide Others ⌥⌘H',
      'Show All',
      '-',
      'Quit TypstWriter ⌘Q',
    ],
    'Edit': [
      'Undo ⌘Z',
      'Redo ⇧⌘Z',
      '-',
      'Cut ⌘X',
      'Copy ⌘C',
      'Paste ⌘V',
      'Select All ⌘A',
    ],
    'Window': ['Minimise ⌘M', 'Zoom'],
  };
  const dutch = {
    'TypstWriter': [
      'Over TypstWriter',
      '-',
      'Verberg TypstWriter ⌘H',
      'Verberg andere ⌥⌘H',
      'Toon alles',
      '-',
      'Stop TypstWriter ⌘Q',
    ],
    'Wijzig': [
      'Herstel ⌘Z',
      'Opnieuw ⇧⌘Z',
      '-',
      'Knip ⌘X',
      'Kopieer ⌘C',
      'Plak ⌘V',
      'Selecteer alles ⌘A',
    ],
    'Venster': ['Minimaliseer ⌘M', 'Zoom'],
  };

  testWindow('R-015: the menu bar of the Mac follows the language', (
    window,
  ) async {
    expect(window.menuBar, english);
    await window.click(window.button('Settings'));
    await window.click(find.text('Nederlands'));
    expect(window.menuBar, dutch);
  });
}
