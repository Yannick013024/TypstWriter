import 'package:flutter/widgets.dart';

// re_editor only knows a to z and digits as the letters of a word. With these
// rules `één` is one word too, also if its accents are loose characters.

/// Where the word in front of [offset] starts.
int wordStart(String line, int offset) =>
    offset - _length(line.substring(0, offset).characters.toList().reversed);

/// Where the word behind [offset] ends.
int wordEnd(String line, int offset) =>
    offset + _length(line.substring(offset).characters);

/// The length of the first word in [letters], with the spaces in front of it.
/// A row of other characters counts as a word too, as in re_editor.
int _length(Iterable<String> letters) {
  var length = 0;
  bool? inWord;
  for (final letter in letters) {
    final isWord = _wordLetter.hasMatch(letter);
    if (inWord == null) {
      if (letter != ' ') inWord = isWord;
    } else if (isWord != inWord) {
      break;
    }
    length += letter.length;
  }
  return length;
}

final _wordLetter = RegExp(r'^[\p{L}\p{N}]', unicode: true);
