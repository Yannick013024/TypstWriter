import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Dart cannot list the texts of a class while it runs, so this reads the source.
/// A new text is therefore checked too, without a change here.
void main() {
  test('R-015: no English in the Dutch texts, and no Dutch in the English', () {
    const inBoth = {
      // Names.
      'typstwriter', 'typst', 'typ', 'apache',
      // Words that are the same in both languages.
      'computer', 'editor', 'in', 'is', 'link', 'maximum', 'packages', 'papers',
      'pixels', 'software', 'stop', 'utf', 'zoom',
    };
    // Without the imports.
    String source(String language) =>
        File('lib/window/$language.dart')
            .readAsStringSync()
            .split('\nclass ')
            .last;
    final english = source('english');
    final dutch = source('dutch');
    expect(english, contains('const EnglishTexts();'));
    expect(dutch, contains('const DutchTexts();'));

    expect(_words(english).intersection(_words(dutch)), inBoth);
  });
}

/// Every word in the strings of this source, without values such as `$count` and
/// `${values[0]}`.
Set<String> _words(String source) => {
  for (final string in RegExp(r"""(['"])(.*?)\1""").allMatches(source))
    for (final word in RegExp('[a-zà-ÿ]+').allMatches(
      string[2]!.replaceAll(RegExp(r'\$(\w+|\{[^}]*\})'), '').toLowerCase(),
    ))
      word[0]!,
};
