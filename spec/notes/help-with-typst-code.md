# Notes for phase 3: Help with Typst code

Found while building phase 1.

- **R-029, Typst colours, and Backspace between two quotes:** `re_editor` always removes both quotes, also in `"a""b"`, where they do not belong together (case D13 of phase 1). Once the editor recognises Typst code for the colours, it knows which quotes belong together. The programmer accepted the limit until then (2026-12-29).
- **R-030 and R-031, errors:** Typst also gives warnings, for example about a missing font. Phase 1 leaves them out. The programmer wants them in this phase, together with the underlined errors (2026-12-29).
- **R-030, place of the underline:** in phase 1, underlines follow an edit with a simple estimate, and undo does not bring them back (case D4). So give the editor the places from Typst again after every edit.
- **R-030, look of the underline:** a straight red line in phase 1. Choose the final look here.
- **R-029, Typst colours, and `^` in formulas:** with the U.S. International – PC layout, `x`, Shift+6, `a` gives `xâ` instead of `x^a`, and the same goes for `e`, `i`, `o` and `u`. Once the editor knows what is a formula, it can give `^a` there. Until then, the user presses space after Shift+6 (decision of the programmer, 2026-12-29).
- **W-024, closing `$`, `(` and `"` automatically:** turned off in phase 1 (`autocompleteSymbols` in `lib/editor/editor.dart`), because the version of `re_editor` also doubles the quote of an accent. The programmer wants it in a later phase (2026-12-29). Rules to decide: typing a closing symbol in front of the same symbol moves past it, nothing extra in `27"` or for the second `$` of a formula, and Backspace between `$$` removes both. Knowing what is a formula or a text makes this possible without guessing.
- **Keyboard layouts:** never decide by the name of the layout or the place of a key. Look only at what the system reports: does a character still wait for a letter, or is it final? With Dutch, `"` is final at once. With U.S. International – PC it waits, and becomes final or turns into `ë`. A rule for final characters, such as closing a pair, is then right for both. Lessons from phase 1:
  - The editor may not change text while an accent waits: macOS then drops the accent (D17).
  - macOS can send an accent and the next letter in one message or in two.
  - `UCKeyTranslate` in macOS tells for every installed layout what each key gives. A test tool can use that to try many layouts without a person at the keyboard. It does not replace a check with real key events.
  - Not looked at yet: on Windows, AltGr counts as Ctrl+Alt, and many European layouts need it for `[`, `]`, `{`, `}`, `@`, `#` or `\`. A shortcut with Ctrl+Alt can then block a character that Typst needs.
- **`^` and `~` on Windows and Linux:** the app replaces the look-alikes `ˆ` and `˜` only on macOS, so the two "R-004, D17" tests in `integration_test/app_test.dart` run only there. Try `x^2`, `$x^"max"$` and `~x` on a real Windows and Linux keyboard as soon as there is one, at the latest in phase 11 (R-097). If a look-alike appears there too, extend `_waitingSign` in `lib/editor/editing.dart` and run both tests on every system.
- **Error message:** let the user copy its text (found in phase 1, feature 4).
- **Real Windows or Linux computer:** the programmer does not have one, at least not during phase 2 (2026-12-30). Ask again while preparing this phase: speed and keyboard are not tried there yet.
