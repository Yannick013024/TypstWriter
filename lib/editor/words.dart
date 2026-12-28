// re_editor only knows a to z and digits as the letters of a word. With these
// rules `één` is one word too, also if its accents are loose characters, and so
// is `foto's`. An apostrophe at the edge, as in `'s avonds`, is not part of it.

const _letter = r'[\p{L}\p{N}][\p{M}\u200C\u200D]*';
final _word = RegExp("(?:$_letter)+(?:['’](?:$_letter)+)*", unicode: true);

/// Where the word in front of [offset] starts. Spaces in between are skipped. A
/// row of other characters counts as a word too, as in re_editor.
int wordStart(String line, int offset) {
  while (offset > 0 && line[offset - 1] == ' ') {
    offset--;
  }
  var start = 0;
  for (final word in _word.allMatches(line)) {
    if (word.start >= offset) break;
    start = word.end < offset ? word.end : word.start;
  }
  return start;
}

/// Where the word behind [offset] ends.
int wordEnd(String line, int offset) {
  while (offset < line.length && line[offset] == ' ') {
    offset++;
  }
  for (final word in _word.allMatches(line)) {
    if (word.end > offset) return word.start > offset ? word.start : word.end;
  }
  return line.length;
}
