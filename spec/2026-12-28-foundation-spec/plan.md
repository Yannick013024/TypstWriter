# Plan: Foundation
Status: approved on 2026-12-28. Feature 5 approved on 2026-12-29

Goal: you type Typst code on the left and see the real page on the right.

## Worktree setup
- Install: `flutter pub get`, Rust 1.100.1 through `rust/rust-toolchain.toml`, and the official Typst program 0.15.1.
- Configuration: none, and no secrets.
- Separate per worktree: `build/`, `.dart_tool/` and `rust/target/` are already separate. Each test makes its own temporary folder. Run `integration_test` in one worktree at a time, because it opens a window.
- Check: `cargo test --manifest-path rust/Cargo.toml`, `flutter analyze`, `flutter test`, `flutter test integration_test -d macos`.

## Feature 1: Automated test run with a tiny app
Requirements: R-001, R-002, R-011, R-012
Depends on: none
Mode: sequential, because it creates the shared configuration
Files: `.github/workflows/test.yml`, `tool/test_macos.sh`, `pubspec.yaml`, `lib/main.dart`, `hook/build.dart`, `rust/`, `macos/`, `windows/`, `linux/`
Size: about 170 lines + 80 lines of tests. Generated files do not count.

1.1 Failing tests: one line of text becomes one page through the bridge. No `[patch]`, no `typst` crate from outside crates.io, no web view package.
1.2 Implement: the app with native assets, the smallest Rust function, macOS sandbox off.
1.3 Implement: the workflow for Windows and Linux, with read-only rights and actions pinned to an exact version, and a script that runs the tests on the Mac and reports them as the `macOS` check. The script is tried on the red and the green pull request instead of with TDD.
1.4 Break the lock file checks on purpose to see them fail.
1.5 **Stop:** you look at two test pull requests, one red and one green, each with three checks. The red one is closed, never merged.
1.6 Refactor and review.

If the bridge does not build on Windows or Linux: plain C functions, as in the tech stack.

## Feature 2: Code editor
Requirements: R-003, R-004, R-005
Depends on: 1
Mode: parallel
Files: `lib/editor/`, `tool/make_papers.py`, `integration_test/editor_speed_test.dart`
Run alone: `flutter test integration_test` and `tool/test_macos.sh` one at a time, because they open a window. The typing speed measurement of 2.4 with nothing else running, because other work makes it unreliable.
Size: about 200 lines, of which 110 test tools + 200 lines of tests

2.1 Failing tests: cases D1 to D7, with simulated dead keys.
2.2 Implement: our own layer around `re_editor`, with automatic closing off and an underline that moves along.
2.3 Implement: the generator for the 200-page paper, with its own text, maths, footnotes and generated pictures.
2.4 Measure 1,000 typed letters: 95% within 50 ms on the M3 Mac.
2.5 **Stop:** you type the accents in the real editor, with the Dutch and the U.S. International layout.
2.6 Refactor and review.

If the speed or accents fail: switch to `code_forge` behind the same layer.

## Feature 3: Typst part in Rust
Requirements: R-010, R-013
Depends on: 1
Mode: parallel
Files: `rust/src/`, `rust/tests/`, `test_papers/`, generated bridge files
Run alone: `flutter test integration_test` and `tool/test_macos.sh` one at a time, because they open a window.
Size: about 220 lines, of which 50 test tools + 250 lines of tests

3.1 Failing tests for the folder boundary: cases A1 to A7. The Windows paths run on Windows in the test run.
3.2 Implement: read files only when their real location is inside the paper's folder. No package downloads.
3.3 Failing tests for identical pages: cases C1 to C7, compared with the official Typst program at two resolutions.
3.4 Implement: compile, draw one page at a time, return errors, and keep the last correct version (B2, B4 to B7).
3.5 Remove the folder check on purpose to see the tests for A1 and A2 fail.
3.6 Refactor and review.

## Feature 4: Live page in the app
Requirements: R-006, R-007, R-008, R-009
Depends on: 2, 3
Mode: sequential, because it joins the other features
Files: `lib/page/`, `lib/main.dart`, `assets/sample/`, `integration_test/`
Size: about 320 lines, of which 80 test tools + 200 lines of tests

4.1 Failing tests with a stand-in for Rust: cases B1, B3, B5 and B6.
4.2 Implement: compile outside the interface, one at a time, always the newest text. Draw only the visible pages.
4.3 Implement: the window with editor and page, the sample paper, a folder given in the terminal, the notice that nothing is saved, the error message, and the message after 10 seconds.
4.4 Failing test, then implement: in the real app, a typed sentence appears, an unclosed bracket keeps the page, and closing it updates the page.
4.5 Measure 100 single edits (95% within 300 ms) and 1 minute of typing (95% within 500 ms) on the M3 Mac. GitHub's computers only report their numbers.
4.6 **Stop:** you type in the 200-page paper and judge the result.
4.7 Refactor and review.

If a time limit fails: stop and decide together. No limit is loosened without your approval.

## Feature 5: Simpler editor
Requirements: R-004, R-005
Depends on: 4
Mode: sequential, because it changes files of features 2 and 4
Files: `lib/editor/`, `test/editor/`, `integration_test/`
Run alone: `flutter test integration_test` and `tool/test_macos.sh` one at a time, because they open a window. The speed measurement of 5.6 with nothing else running and nobody at the Mac.
Size: about 300 lines of app code less, and fewer tests

Asked by the programmer in the review of phase 1: use what `re_editor` already does, and override only what is needed. Undo is the exception (5.1). Tests of behaviour that the changed cases D4, D8, D12 and D13 no longer ask for are changed or removed. All other tests stay.

5.1 Failing tests, then implement: a small undo of our own without underlines: a list of steps, each with the text and the cursor before and after it (D8), and scrolling to the change (D15). An accent and its letter stay one step, and undo never gives the `ˆ` or `˜` of macOS back (D17, D18). The undo of `re_editor` was built first, but the review found that it could lose text and freeze the app. Decision of the programmer, 2026-12-29.
5.2 Failing tests, then implement: Backspace and Delete of `re_editor` (D12, D13). Backspace on a waiting accent still removes only that accent (D9).
5.3 Remove the overrides that only report what changed: `cut`, `deleteSelectionLines`, `moveSelectionLinesUp`, `moveSelectionLinesDown`, `transposeCharacters`, `applyIndent` and `applyOutdent`, with `Swapped` and the history of underlines. One simple comparison of the old and the new text moves the underlines (D4).
5.4 Failing test, then implement: `ˆ` and `˜` only become `^` and `~` on macOS (D17, D18).
5.5 Refactor: remove what nothing uses any more.
5.6 Measure R-003, R-007 and R-008 again.
5.7 Review. **Stop:** you try the editor and read the code.

## Biggest risks
- Building on Windows and Linux is unproven, so it comes first.
- Continuous typing is tight: 428 ms in the earlier trial, with a limit of 500 ms.
- Speed and accents on real Windows and Linux computers stay unknown until phase 11.
