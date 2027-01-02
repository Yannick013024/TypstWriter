# Plan: Window
Status: approved on 2027-01-02 (first approved on 2026-12-30; features 3 to 5 changed since)

Goal: you write in a real window with menus, in light or dark mode, and search your paper.

## Worktree setup
- Install: `flutter pub get`, Rust 1.100.1 through `rust/rust-toolchain.toml`, and the official Typst program 0.15.1.
- Configuration: none, and no secrets.
- Separate per worktree: `build/`, `.dart_tool/` and `rust/target/` are already separate. Each test makes its own temporary folder.
- Quick check: cargo test, flutter analyze and flutter test
- Full check: tool/test_macos.sh, once per phase
- Lock file: `~/TypstWriter-worktrees/heavy.lock`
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

## Feature 3: Search bar
Status: todo
Try it: press Cmd+F, type a word, and press Enter to go through the matches.
Requirements: R-120
Depends on: 1
Mode: parallel
Files: `lib/editor/search.dart` (new), `lib/window/search_bar.dart` (new), `lib/window/components.dart`, `lib/window/toolbar.dart`, `lib/window/mac_menu_bar.dart`, the three text files in `lib/window/`, `lib/page/paper_window.dart`, `lib/editor/editor.dart`, `lib/editor/keys.dart`, `test/editor/`, `test/window/`, `integration_test/editor_speed_test.dart`
Run alone: `flutter test integration_test` and `tool/test_macos.sh` one at a time, because they open a window. The measurement of 3.4 with nothing else running.
Size: about 195 lines
Review: single
Model: opus

3.1 Failing tests, then implement: our own search in Dart, without a window (F-07, B7, B9, B10 and B18).
3.2 Failing tests, then implement: the marks in the editor (B17).
3.3 Failing tests, then implement: the bar with its keys and the count (F-06, B1 to B3, B13, B16), also in a small window. The four search shortcuts of `re_editor` are removed.
3.4 Failing tests, then implement: the button in the toolbar and "Find…" in the Mac menu. Then measure typing with the bar open (F-08, B14).
3.5 Refactor and review. You approve the new images of the window.

If marking all matches does not work with `re_editor`: only the current match is marked.

## Feature 4: Replace in the search bar
Status: todo
Try it: replace one word, then all, and bring everything back with one Cmd+Z.
Requirements: R-125, and the button for upper and lower case of R-120
Depends on: 3
Mode: sequential, because it needs the search and the bar of feature 3
Files: `lib/editor/search.dart`, `lib/editor/editing.dart`, `lib/editor/editor.dart`, `lib/window/search_bar.dart`, `lib/window/components.dart`, the three text files in `lib/window/`, `test/editor/`, `test/window/`, `integration_test/app_test.dart`
Run alone: `flutter test integration_test` and `tool/test_macos.sh` one at a time, because they open a window.
Size: about 105 lines
Review: double, because it changes the user's text in many places at once
Model: opus

4.1 Failing tests: F-01 to F-05, and B4 to B6, B11, B12 and B15.
4.2 Implement: replacing one and all, without a window.
4.3 Failing tests, then implement: the field and the two buttons in the bar, and the button for upper and lower case (B8).
4.4 One test of the whole action in the real app: find, replace all, see the page change, undo.
4.5 Refactor and review.

## Feature 5: Undo and redo buttons, Page Up and Page Down
Status: todo
Try it: undo and redo with the buttons, and go through a long paper with Page Down and Page Up.
Requirements: R-126, R-127
Depends on: 1
Mode: parallel
Files: `lib/editor/editor.dart`, `lib/editor/editing.dart`, `lib/editor/keys.dart`, `lib/editor/undo_steps.dart`, `lib/window/components.dart`, `lib/window/toolbar.dart`, `lib/page/paper_window.dart`, `test/editor/`, `test/window/`
Run alone: `flutter test integration_test` and `tool/test_macos.sh` one at a time, because they open a window.
Size: about 100 lines
Review: single
Model: opus

5.1 Failing tests, then implement: the editor tells whether there is something to undo or redo (F-09).
5.2 Failing tests, then implement: both buttons (F-10), and Ctrl+Y on Windows and Linux.
5.3 Failing tests, then implement: Page Up and Page Down (F-11, C1 to C4).
5.4 Refactor and review. You approve the new images of the window.

Features 3 and 5 both change the images of the window, the menu and the dialog. The second pull request first takes in the spec branch, makes these images again, and asks you to approve them.

The tests of features together in `validation.md` belong to the pull request that is merged last of the features in that row.
