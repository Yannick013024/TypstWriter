# Notes for phase 3: Write code, see pages

Found while preparing phase 1, on 2026-12-24.

## Difficult cases

- `re_editor` turns Windows line breaks (CRLF) and old Mac line breaks (CR) into LF when it loads text. Saving that text would change every line of a Windows file, which R-019 and "Typst is leading" forbid. The core has to remember the original line break of each line, also in files that mix them.
- A file can start with an invisible mark (U+FEFF). The bridge drops it when text goes from Rust to Dart, so the core has to keep it.
- A file can contain bytes that are not valid UTF-8. The app must not save over such a file.

## Findings

- The app from Flutter's template runs in the macOS sandbox. Opening a project folder and images or chapters next to a `.typ` file needs a permission there, or the sandbox has to go. Phase 13 also starts the `git` program. Decide this in phase 3.
- `re_editor` can fold code, but cutting or deleting around folded lines can delete hidden lines. Folding is off since phase 1. Do not turn it on before this is fixed.
- `re_highlight` does not include a Typst language, so the colours need another source, such as `typst-syntax` in the core.
