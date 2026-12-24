# Plan: foundation
Status: approved on 2026-12-24

## Worktree setup

Install: `flutter pub get`. Rust 1.100.1 is installed by `rustup` from `rust/rust-toolchain.toml`.
Configuration: none. No secrets and no `.env` file. For builds on macOS, `scripts/test.sh` sets `FLUTTER_MACOS_ARM64_ONLY=true`.
Separate per worktree: nothing. There is no database, port or container, and all build files stay inside the worktree. Run one speed test at a time, because two at once disturb each other.
Check: `scripts/test.sh`

## Order

| Unproven choice | The least that must exist to measure it | Measured in |
|-----------------|------------------------------------------|-------------|
| Free test runs on GitHub | One small test | Feature 1 |
| Rust core inside the app on three systems | An empty app that starts | Feature 1 |
| Start, memory and size | An empty app | Feature 1 as a baseline; full test in phase 2 |
| `re_editor` with a 30-page essay | The editor alone | Feature 2, repeated with the core in feature 3 |
| The same image on three systems | The main window | Feature 4 |

All features are sequential: each builds on the one before, and they share `pubspec.yaml` and `lib/main.dart`.

## Feature 1: Automated test run on an empty app
Requirements: R-001, R-002, R-016
Depends on: none
Mode: sequential, because it creates the shared configuration
Files: `pubspec.yaml`, `lib/main.dart`, `hook/`, `rust/`, `macos/`, `windows/`, `linux/`, `scripts/`, `.github/workflows/test.yml`, `test/`
Size: about 60 lines of production code. Scripts and generated project files do not count

1.1 Create the project with `flutter_rust_bridge_codegen create --integration-backend native-assets` for macOS, Windows and Linux. Set Rust to 1.100.1 with only the desktop targets, and macOS 14 as the minimum. Write a failing Dart test that asks the Rust core for its version, then make it pass.
1.2 Write `scripts/test.sh`: formatting, code quality and tests for Dart and Rust. Independent parts run at the same time. It stops with an error if any part fails.
1.3 Write the failing start check, then implement: build the release app, start it, wait at most 30 seconds for its first frame, stop it. Check on purpose that it fails when the Rust library is missing from the app.
1.4 Write the failing network check, then implement. On Linux, record every connection the app attempts; on macOS and Windows, watch the app's connections while it runs. On macOS, also check that the released app has no network permission. Check on purpose that a test app that does connect is found.
1.5 Write the GitHub workflow for the three systems, with read-only access and only GitHub's own actions, each fixed to an exact version.
1.6 Prove R-001 with a draft pull request into `developer` that contains a failing test: the check must be red. Remove that test: the check must be green. Close this pull request without merging.
1.7 Write down the baseline for start, memory and size under "Results" in `validation.md`.
1.8 Refactor and review.

If a system does not work with native assets: stop, and discuss it with the programmer before feature 2.

## Feature 2: Code editor with a speed test
Requirements: R-012
Depends on: 1
Mode: sequential, because it adds dependencies. Riskiest part
Files: `lib/editor/`, `tool/speed_test/`, `test/editor/`, `scripts/speed.sh`, `pubspec.yaml`
Size: about 330 lines, all in one component

2.1 Write the generator for the made-up essay: about 12,500 words, with accents, other scripts and one paragraph of 20,000 characters. The same input always gives the same essay.
2.2 Write the failing speed test for the editor alone, then build the smallest editor panel that passes: our own interface, with `re_editor` behind it, automatic closing and folding off. It types 300 characters in a normal paragraph and 300 in the very long one, in a release build.
2.3 **Stop:** show the results to the programmer. If more than 5% of the characters take longer than 16 ms, the programmer decides about the target or the package before we continue.
2.4 Write the failing tests for difficult cases 1, 2, 12, 13, 14, 15 and 17, one at a time, and correct each in our own code. If 17 cannot be corrected there, stop and propose the adapted copy.
2.5 Write the failing tests for reporting edits: difficult cases 4, 7, 8, 9, 10, 11 and 16. Then implement: compare the text before and after, and report one edit, never halfway through a character.
2.6 Refactor and review.

## Feature 3: Link between editor and core
Requirements: R-012
Depends on: 2
Mode: sequential, because it changes the bridge that later features use
Files: `rust/src/document.rs`, `rust/src/api/`, `lib/document/`, `lib/main.dart`, `test/document/`
Size: about 160 lines

3.1 Write the failing Rust tests for the document: apply an edit at a position counted in UTF-16, refuse a position outside the text or halfway through a character, and leave all other text exactly as it was. Then implement.
3.2 Write the failing tests for the link: difficult cases 3 to 11 and 16, now with the real core. Then implement: each edit is one direct call, and the core answers with its new length.
3.3 Write the failing test for a difference between the two, caused on purpose. Then implement: the core takes over the editor's text and the log says so, without document text.
3.4 Write the generated-input test: 2,000 random series of edits, with undo and redo. After each edit, both texts must be the same. A failure prints the number that repeats it.
3.5 Run the speed test again, now including the core. The limit stays 16 ms.
3.6 Refactor and review.

## Feature 4: The app window
Requirements: R-003, R-004, R-005, R-006, R-007, R-131
Depends on: 3
Mode: sequential, because it changes `lib/main.dart` and shared configuration
Files: `lib/window/`, `lib/l10n/`, `lib/main.dart`, `assets/fonts/`, `test/window/`, `integration_test/`
Size: about 320 lines, all in one component

4.1 **Stop:** show the programmer two designs of the main window as images, each in light and dark: main colour, code font (Roboto Mono or DejaVu Sans Mono), divider, and place of the two buttons. Both use Material 3 and Roboto. Continue with the approved design.
4.2 Write the failing tests for the panels and the divider, then implement.
4.3 Write the failing tests for light and dark, including difficult cases 5 and 19, then implement: follow the system, and one button per panel.
4.4 Write the failing tests for the languages, including difficult case 18, then implement. All text is in the language files.
4.5 Write the end-to-end test in the real app: start, type a sentence, drag the divider, press both buttons. The text in the core is still exactly what was typed.
4.6 Write the image comparison with one reference image, made on macOS after approval of the design. At most 1% of the pixels may differ clearly, meaning by more than 32 of the 255 steps in a colour. Check on purpose that a changed button colour is found.
4.7 **Stop:** only if a system does not meet 4.6. Show the images next to each other; the programmer decides about the tolerance.
4.8 Run the speed test again in the complete window.
4.9 Refactor and review.
