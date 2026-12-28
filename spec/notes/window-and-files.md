# Notes for phase 2: Window and files

Found on 2026-12-28 in a trial with `re_editor` 0.10.0, while preparing phase 1.

- **R-023, saving without changing a byte:** `re_editor` turns Windows line endings (CR LF) into LF. A text with both kinds also changes. Tabs and a final line break stay the same. Our own layer has to remember the line endings of a file and restore them when saving.
- **Opening a file on macOS:** the sandbox is switched off in phase 1, so the app can read the photos next to a `.typ` file.
- **R-019 and R-020, dark page:** the page image comes from the Rust part (`rust/src/`), which is where the recolouring belongs.
- **Keys that `re_editor` does not have:** Page Up and Page Down do nothing, and Ctrl+Y does not redo on Windows. The programmer wants both in phase 2 (2026-12-29).
