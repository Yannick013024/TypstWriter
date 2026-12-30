# Notes for phase 2: Window and files

Found on 2026-12-28 in a trial with `re_editor` 0.10.0, while preparing phase 1.

- **R-023, saving without changing a byte:** `re_editor` turns Windows line endings (CR LF) into LF. A text with both kinds also changes. Tabs and a final line break stay the same. Our own layer has to remember the line endings of a file and restore them when saving.
- **Opening a file on macOS:** the sandbox is switched off in phase 1, so the app can read the photos next to a `.typ` file.
- **R-019 and R-020, dark page:** the page image comes from the Rust part (`rust/src/`), which is where the recolouring belongs.
- **Keys that `re_editor` does not have:** Page Up and Page Down do nothing, and Ctrl+Y does not redo on Windows. The programmer wants both in phase 2 (2026-12-29).

Added on 2026-12-30, at the end of phase 1:

- **Undo buttons:** `canUndo` and `canRedo` of `re_editor` answer for its own history, which the app does not use. Our own `UndoSteps` in `lib/editor/undo_steps.dart` needs both.
- **Memory of undo:** measure it in a release build. A test build used about 2.7 GB after 5,000 steps in 575,000 characters.
- **Opening files:** recognise names that end in `.TYP`, and decide what saving does with a byte order mark.
- **Window of 0 x 0:** Windows may give this size when a window is minimised. It fails an assertion of `re_editor` in a debug build. About 8 lines solve it.
- **Material library:** Flutter 3.50 marks its built-in one as deprecated, in favour of `material_ui`. `material_3_expressive` already uses that package. Propose it for the tech stack.
