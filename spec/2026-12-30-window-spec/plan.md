# Plan: Window
Status: approved on 2026-12-30

Goal: you write in a real window with menus, in light or dark mode, and search your paper.

## Worktree setup
- Install: `flutter pub get`, Rust 1.100.1 through `rust/rust-toolchain.toml`, and the official Typst program 0.15.1.
- Configuration: none, and no secrets.
- Separate per worktree: `build/`, `.dart_tool/` and `rust/target/` are already separate. Each test makes its own temporary folder.
- Quick check: cargo test, flutter analyze and flutter test
- Full check: tool/test_macos.sh, once per phase
- Memory: follow "Memory of the computer" in `CLAUDE.md`, also in subagents.

## Feature 1: Window in light and dark mode, in Dutch and English
Status: done
Requirements: R-014, R-015, R-016, R-017, R-018, R-128
Depends on: none
Mode: sequential, because features 2 and 3 add buttons and texts to its files
Files: `lib/window/` (new), `lib/main.dart`, `lib/page/paper_window.dart`, `lib/page/find_paper.dart`, `lib/editor/editor.dart`, `macos/Runner/`, `pubspec.yaml`, `pubspec.lock`, `test/window/`
Run alone: `flutter test integration_test` and `tool/test_macos.sh` one at a time, because they open a window. The speed measurement of 1.7 with nothing else running, because other work makes it unreliable.
Size: about 350 lines, of which 30 test tools + 250 lines of tests

1.1 Failing tests, then implement: a toolbar, a menu and a dialog of `material_3_expressive` behind our own layer, on all three platforms. **This is the unproven part, so it comes first.** If a component is missing or broken: `material_ui` behind the same layer.
1.2 Failing tests, then implement: every text of the window in Dutch and English, a language menu, and no English text left from the package, also not in tooltips and names for screen readers.
1.3 Failing tests, then implement: light, dark, or as the computer. The editor gets its colours from the theme.
1.4 Failing tests, then implement: the accent colour of the computer with a switch, and a contrast of at least 4.5:1 in both modes for our own colour and for every accent colour of macOS.
1.5 Implement: the short Mac menu bar in the chosen language. A test checks that Cmd+C, Cmd+V, Cmd+Z and accents still work in the editor.
1.6 **Stop:** you see pictures of the window in a few main colours, light and dark, and choose the app's own colour. Then you approve the images of the window, a menu, a dialog and the editor.
1.7 Measure again on the M3 Mac with the new window: a letter within 50 ms, and the page within 300 ms and 500 ms.
1.8 Refactor and review. Also solve the 0 x 0 window on Windows, and correct the old phase numbers in the comments of `lib/editor/underlines.dart` and `integration_test/app_test.dart`.

## Feature 2: Dark page with a button for the real colours
Status: done
Requirements: R-019, R-020, R-021, and R-015 for the messages from the Rust part
Depends on: 1
Mode: sequential, because feature 3 changes the same toolbar and text files in `lib/window/`
Files: `rust/src/dark.rs` (new), `rust/src/api.rs`, generated bridge files, `lib/page/live_paper.dart`, `lib/page/paper_view.dart`, `lib/window/`, `rust/tests/`, `test_papers/dark/`
Run alone: `flutter test integration_test` and `tool/test_macos.sh` one at a time, because they open a window.
Size: about 200 lines + 200 lines of tests

2.1 Failing tests: cases A1 to A9, on a small paper with our own content.
2.2 Implement: a copy of the compiled page with inverted text, lines, shapes, gradients and background. The original page stays unchanged.
2.3 Implement: logos, and SVG and PDF pictures without a photo, are drawn separately and inverted. An SVG or PDF with a photo inside, and another picture with transparency, gets a white background. Photos are skipped.
2.4 Failing tests, then implement: the page follows the theme, and the button shows the real colours for every page (A10).
2.5 **Stop:** you look at the test paper in dark mode and judge the shades, the highlight and the coloured cells. Only the shades can change here, not the rule.
2.6 Failing test, then implement: our own messages from the Rust part get a code, and the window shows them in Dutch or English.
2.7 Leave out the exception for photos on purpose to see the test for R-021 fail.
2.8 Refactor and review.

If text stays unreadable: the page stays light in dark mode, as in the tech stack.

## Feature 3: Search bar, undo and redo buttons, Page Up and Page Down
Status: todo
Requirements: R-120, R-125, R-126, R-127
Depends on: 1
Mode: sequential, after feature 2, because both change the toolbar and text files in `lib/window/`
Files: `lib/editor/search.dart` (new), `lib/window/search_bar.dart` (new), `lib/window/`, `lib/editor/editor.dart`, `lib/editor/keys.dart`, `lib/editor/undo_steps.dart`, `test/editor/`, `test/window/`
Run alone: `flutter test integration_test` and `tool/test_macos.sh` one at a time, because they open a window. The measurements of 3.5 with nothing else running, because other work makes them unreliable.
Size: about 280 lines + 300 lines of tests

3.1 Failing tests for finding and replacing without a window: cases B2 and B6 to B12, B14 and B15.
3.2 Implement: our own search in Dart.
3.3 Failing tests, then implement: the bar with its keys, the number of matches and the marked matches in the editor (B1, B3 to B5, B13). The shortcut for patterns of `re_editor` is removed.
3.4 Failing tests, then implement: undo and redo buttons that turn grey, Ctrl+Y on Windows, Page Up and Page Down.
3.5 Measure in a release build: typing with 72,000 matches in the 200-page paper within 50 ms, and the memory of 5,000 undo steps, with a guard at 4 GB and 2 minutes. Marking only the matches near the visible lines keeps drawing fast.
3.6 Refactor and review.

If marking all matches does not work with `re_editor`: only the current match is marked, as a selection. If undo uses more than 1 GB in the release build: stop and decide together.
