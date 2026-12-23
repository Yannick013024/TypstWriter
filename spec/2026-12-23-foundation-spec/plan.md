# Plan: Foundation
Status: approved on 2026-12-24

## Worktree setup
Install: `flutter pub get` (Rust packages are fetched at the first build)
Needed on the computer: Flutter 3.50.4, Rust 1.100.1, `typst` 0.15.1, Xcode. All present on the programmer's Mac
Configuration: none. There are no secrets and no `.env` file
Separate per worktree: `build/`, `.dart_tool/` and `rust/target/` are inside the worktree. There is no database, port or container
Check: `scripts/test.sh`

## Feature 1: Test run on an empty project
Requirements: R-001, R-002, R-016
Depends on: none
Mode: sequential, because it sets up the shared configuration and dependencies
Files: `pubspec.yaml`, `lib/main.dart`, `rust/`, `hook/`, `macos/`, `windows/`, `linux/`, `integration_test/`, `scripts/test.sh`, `.github/workflows/test.yml`, `.gitattributes` (same line endings on every system)
Size: about 120 lines, without the files Flutter generates

1.1 Create the empty Flutter and Rust project in a temporary folder and copy it in. `README.md`, `LICENSE` and `CLAUDE.md` stay untouched. Versions are pinned to those in `spec/tech-stack.md`
1.2 Write the failing test: the app starts and shows its main window with a text that comes from the Rust core
1.3 Implement the empty window. On macOS, build for Apple silicon and macOS 14 or newer only
1.4 `scripts/test.sh`: formatting, code quality, Rust tests, Flutter tests, the app test, and a release build that is started and checked. Independent parts run at the same time
1.5 GitHub Actions on `ubuntu-26.04`, `windows-2025` and `macos-26`, with a read-only token. Only GitHub's own actions are used, pinned to an exact version
1.6 Network test: on Linux the released app runs while every connection attempt is recorded, and none may appear. On macOS, check that the released app has no network permission. Break it on purpose once, to prove that the test sees a connection
1.7 Open a draft pull request from the spec branch to `developer`, so every later push is tested. Open a second one with a test that fails on purpose, check that it turns red, and close it
1.8 If the Rust core does not build on Windows or Linux with build hooks: switch to Cargokit. If that also fails, **Stop:** show the programmer what fails
1.9 Refactor and review

## Feature 2: Code editor with typing speed test
Requirements: R-003 (code panel), R-012
Depends on: 1
Mode: sequential, because it adds dependencies and changes the start of the app
Files: `pubspec.yaml`, `lib/editor/`, `lib/main.dart`, `tool/speed/`, `scripts/speed.sh`, `test_data/essay-30-pages.typ`
Size: about 160 lines
Riskiest part

2.1 Make the 30-page essay: made-up text with headings, citations, footnotes, a table, an image and cross-references. Check with the official `typst` command that it has 30 pages
2.2 Write the failing tests for the editor boundary: show text, report each change, undo, paste, and difficult cases 1, 6 and 7. The same tests must pass for any later replacement
2.3 Implement the boundary with `re_editor`, with long lines wrapped and automatic closing of quotes and brackets turned off
2.4 Typing speed test, `scripts/speed.sh`: 300 characters at the start, middle and end of the essay, sent along the same route as a real keyboard, in a release build
2.5 If the target is missed: tune settings and make small fixes, at most one round
2.6 **Stop:** show the programmer the measurements. If the target is still missed, also show the alternatives: adapt the package, build our own editor, or change the target. Feature 3 starts only after the programmer's choice
2.7 Refactor and review

## Feature 3: Link between editor and core
Requirements: R-003 and R-012 (typing stays correct and fast with the core connected)
Depends on: 2
Mode: sequential, because it changes how the editor of feature 2 reports changes
Files: `rust/Cargo.toml`, `rust/src/document.rs`, `rust/src/api/`, `lib/editor/`, `lib/src/rust/` (generated)
Size: about 120 lines

3.1 Write the failing tests for the document in the core: difficult cases 2, 3, 4, 5 and 8
3.2 Write the failing test with thousands of made-up edits: after each edit, editor and core hold the same text
3.3 Implement the document in the core, and the conversion between the way Dart and Rust count characters. Use exact positions, not Typst's own text comparison
3.4 Implement the link, including the check that both texts are equal and the repair if they are not
3.5 Run `scripts/speed.sh` again. If the target is now missed, **Stop:** show the programmer the difference with feature 2
3.6 Refactor and review

## Feature 4: App window
Requirements: R-003, R-004, R-005, R-006, R-007, R-131
Depends on: 2
Mode: sequential, because it changes the same start file as features 2 and 3
Files: `lib/app/`, `lib/l10n/`, `lib/main.dart`, `fonts/` (Roboto), the start size and minimum size in `macos/`, `windows/` and `linux/`
Size: about 300 lines

4.1 Write the failing tests: both panels are visible, dragging and arrow keys move the divider, the limits hold, the system setting is followed, each button changes only its own panel, Dutch and English texts are complete, and difficult cases 9, 10 and 11
4.2 Implement the two panels with the divider, and the line in the empty page panel
4.3 Implement light and dark with a button per panel, and both languages
4.4 Buttons and divider have a name for screen readers and work with the keyboard
4.5 **Stop:** show the programmer the real window in blue, teal and neutral grey, each in light and dark. The programmer picks one
4.6 Write the test for the shared reference image. The position and size of every element must be the same on the three systems, to within 1 pixel. In the image, at most 2% of the pixels may differ clearly (more than 10% in brightness or colour), because each system smooths letters differently
4.7 **Stop:** the programmer approves the reference images, light and dark. If the systems differ more than 2%, show the differences and let the programmer decide. The limit is never raised without asking
4.8 Refactor and review
