# Requirements: Foundation

## Context

This phase proves the two choices that everything else is built on: the code editor `re_editor`, and the official Typst compiler through `flutter_rust_bridge`. The result is a window with Typst code on the left and the real page on the right.

A trial on 2026-12-28, on the M3 Mac with a 205-page paper without photos, showed:

| Question | Result |
|---|---|
| Time from one edit to the visible page, through the bridge | 95% of 100 edits within 200 ms, slowest 233 ms |
| Pages compared with the official Typst program | Pixel for pixel the same: 4 pages of the long paper, and a small paper at two resolutions |
| Accents in `re_editor` on a real keyboard | Work with the Dutch and the U.S. International – PC layout |
| Underlining in `re_editor` | Works, and stays on the word after typing in front of it |

An earlier trial with photos, but without this bridge, measured 428 ms during continuous typing.

Facts the builder needs:

- A plain `flutter test` builds the Rust library but does not find it. Tests that need Rust are `cargo test` or `integration_test`. Other Dart tests use a stand-in for Rust.
- `native_toolchain_rust` wants an exact version in `rust/rust-toolchain.toml`, not `stable`.
- The cursor of `re_editor` keeps a timer running after the editor is gone. A widget test has to wait for it before it ends.
- `typst-render` gives colours that are already multiplied by their transparency. A PNG file does not.

## In scope

| ID | Requirement | Details for this phase |
|---|---|---|
| R-001 | The full test suite runs on every pull request into `developer` and `main` | Red with a failing test, green without |
| R-002 | The test run covers macOS, Windows and Linux | Three separate checks |
| R-003 | A typed letter is visible within 50 ms in a 200-page paper | 95% of 1,000 letters, on the M3 Mac |
| R-004 | Accents typed with dead keys work | Dutch and U.S. International – PC layout, on a real Mac keyboard |
| R-005 | A part of the text can be underlined | Only the word itself, also after edits around it |
| R-006 | The page is updated while typing | Without a button |
| R-007 | The page follows a single edit within 300 ms | 95% of 100 edits, on the M3 Mac |
| R-008 | The page follows continuous typing within 500 ms | 95% of the updates in 1 minute, on the M3 Mac |
| R-009 | The last correct page stays visible during an error | Also when scrolling to a page that was not drawn before |
| R-010 | The page is identical to the output of the official Typst program | Pixel for pixel, with the same version, fonts and resolution |
| R-011 | The Typst compiler is not altered | No `[patch]`, and every `typst` crate comes from crates.io |
| R-012 | No web view | Checked in `pubspec.lock` and `Cargo.lock` |
| R-013 | A paper cannot read files outside its own folder | Also not through a link |

## Out of scope

- Opening, saving and exporting files, and crash recovery: phase 2.
- Material 3 Expressive design, dark mode and translated menus: phase 2. The window of this phase is plain and in English.
- Typst colours, underlined errors with their message at the right place, and Typst packages: phase 3.
- Clicking or typing in the page: phase 4.
- Warning about a missing font: phase 5.
- Limits on Windows and Linux computers: phase 11. GitHub's computers only report their numbers now.

## Decisions

| Decision | Why | Rejected alternative |
|---|---|---|
| Four features, starting with a tiny app through the bridge on all three platforms | The unproven part is tested first, and each review stays small | One feature for the whole live page |
| `flutter_rust_bridge` with native assets | No CocoaPods, and one short file instead of 35 generated ones | Cargokit, the default set-up |
| A link that points outside the paper's folder is refused | R-013. The official program follows it, so such a paper works there and gives an error here | Following links |
| The folder of a paper is the folder that contains its main file | Simple to explain. A paper that needs a higher folder gives an error | Letting the user choose a higher folder |
| A package gives an error, without a download | Packages come in phase 3, after the user agrees | Downloading automatically |
| The app starts with a built-in sample paper. A paper folder can be given in the terminal | Opening files comes in phase 2 | A temporary open button |
| Nothing is saved, and the window says so | Nobody loses text by mistake | Silence |
| A paper that never finishes: typing works, the page stays, and a message appears after 10 seconds. Only a restart stops it | Typst cannot be stopped, and students rarely write such loops | Typst as a separate program: clearly more work. Changing to it later means rebuilding the connection |
| A page larger than 8,192 pixels in width or height gives a message | Graphics cards have a maximum image size | Showing an empty page |
| Fonts in the same order as the official program: first those of the computer, then those of Typst | R-010 | Only the fonts of Typst |
| A photo that was added or replaced appears after the next edit | Enough for this phase | Watching the folder |
| Editor left and page right, each half, with a line in between that can be dragged. Light grey behind the pages. An A4 page fills the width of its side, with a small margin (2026-12-29) | A wider side makes the page larger, so zoom is not needed yet | Zoom buttons |
| The notice at the top always stays: "Nothing is saved. Copy your text before you close TypstWriter." (2026-12-29) | Nobody loses text by mistake | A notice that disappears |
| Errors appear in a bar below the page: the first one with its hints, and "and 2 more" (2026-12-29) | The page stays visible | All errors at once |
| An error appears only if there is no correct version for 1 second, and disappears at once when the text is correct (2026-12-29) | Otherwise the bar flashes at every half-typed word | Showing it immediately |
| Without `main.typ`, the only `.typ` file is opened. With none or several, a message names them. The path of a `.typ` file works too (2026-12-29) | Existing papers often have another name | Only `main.typ` |
| A wrong folder shows only the message, without an editor (2026-12-29) | Opening the sample paper instead would be confusing | The sample paper |
| The window opens at 1280 × 720 on every system (2026-12-29) | At 800 × 600 both sides are too narrow | 800 × 600 on macOS |
| The editor keeps the keyboard after dragging the line and after a click on the page or on a message (2026-12-29) | The user can type on at once. A click in the page has no function yet in this phase | Clicking in the text again |
| The message about a page that is too large stands on that page, always in the visible part (2026-12-29) | Otherwise the user can be looking at an empty page | Only at the top of the page |
| The message after 10 seconds leaves out "The page shows an older version." if there is no page yet (2026-12-29) | It would not be true | The same text every time |
| Memory while only resizing the window is released at later edits: up to about 2.3 GB in the 200-page paper (2026-12-29) | Releasing it sooner makes the next edit slower | Forgetting old photos at every new width |
| The first correct version after an error may use old results of Typst longer, if the memory has a limit (2026-12-29) | In the 200-page paper it takes about 0.6 instead of 1 second | Leaving it |
| Backspace and Delete with the rules of `re_editor` (2026-12-29) | Less code of our own to maintain | Our own rules, as first built |
| A small undo history of our own, without underlines (2026-12-29) | The undo of `re_editor` was tried: it could lose text that was typed over, freeze the app, and scroll away from the change | The undo of `re_editor` with exceptions around it. Our own history that also remembers underlines, as first built |
| Underlines follow edits with a simple estimate (2026-12-29) | From phase 3 on, Typst gives the places of errors again after every edit | Every command reports exactly what it changed, as first built |
| The underline grows only when typing inside the word | That is what users know from error underlining | Growing at the edges |
| The macOS sandbox is off | Otherwise the app may not read the photos next to a paper. It is only mandatory in the App Store | Sandbox on |
| The macOS tests run on the programmer's Mac, with a script that reports the `macOS` check on the pull request | GitHub's Macs often have long waiting times. The check only appears when someone runs the script | GitHub's Macs: too slow. Own Mac as a GitHub runner: unsafe for a public repo, because a stranger's pull request could run code on it |
| No trial on borrowed computers after this phase | The programmer has no Windows or Linux computer until later. The risk stays open until phase 11 | – |
