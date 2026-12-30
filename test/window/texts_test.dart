import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Dart cannot list the texts of a class while it runs, so this reads the source.
/// A new text is therefore checked too, without a change here.
void main() {
  test('R-015: no English in the Dutch texts, and no Dutch in the English', () {
    const inBoth = {
      // Names.
      'typstwriter', 'typst', 'typ', 'main', 'apache',
      // Words that are the same in both languages.
      'computer', 'editor', 'is', 'of', 'papers', 'software', 'start', 'stop',
      'zoom',
    };
    final source = File('lib/window/texts.dart').readAsStringSync();
    final [_, english, dutch] = source.split(RegExp(r'\nclass \w+ '));
    expect(english, contains('const EnglishTexts();'));
    expect(dutch, contains('const DutchTexts();'));

    expect(_words(english).intersection(_words(dutch)), inBoth);
  });
}

/// Every word in the strings of this source, without values such as `$count`.
Set<String> _words(String source) => {
  for (final string in RegExp(r"""(['"])(.*?)\1""").allMatches(source))
    for (final word in RegExp(
      '[a-zà-ÿ]+',
    ).allMatches(string[2]!.replaceAll(RegExp(r'\$\w+'), '').toLowerCase()))
      word[0]!,
};
