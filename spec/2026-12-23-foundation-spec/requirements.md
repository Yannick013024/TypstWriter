# Requirements: Foundation

## Context

Phase 1 proves the first technical choices before the rest is built on them. At the end the app opens with a working code panel, and we know whether typing is fast enough. The right panel is still empty: the pages follow in phase 2.

Not measured yet, and the biggest unknown: the typing speed of `re_editor` with a 30-page essay.

What we already know about phase 2 is in `phase-2-notes.md`.

## In scope

The full text of each requirement is in `spec/roadmap.md`. Details for this phase:

**Test run**
- R-001: `scripts/test.sh` runs on Linux, Windows and macOS for every pull request into `developer` and `main`.
- R-002: the test run builds the app on all three systems, starts it, and checks that the main window appears.
- R-016: no internet use. On macOS the released app also has no network permission.

**Code panel**
- R-003: code panel on the left, page panel on the right. The code panel is a plain editor with a sample document.
- R-012: 95% of the typed characters are ready within 16 ms, measured from receiving the key until the new image is ready, with the 30-page essay.
- The document in the core always holds exactly the text of the editor.

**Window**
- R-004: drag the divider, or select it and use the arrow keys. Double-click puts it back in the middle. The window starts at 1280 × 800 and cannot be smaller than 800 × 500; a panel cannot be narrower than 280.
- R-005: everything inside the window frame is the same on the three systems. The frame itself belongs to the system.
- R-006 and R-131: both panels follow the system's light or dark setting. A button in each panel overrides this for that panel until the app closes. The shared parts of the window always follow the system.
- R-007: Dutch on a Dutch system, English otherwise. All interface text is in the language files.
- The empty page panel shows one line: "The pages will appear here."

## Out of scope

- Typst pages, error messages, and the other speed and size targets (phase 2)
- Opening, saving and exporting files; colours and line numbers in the code; zoom (phase 3)
- Clicking and typing on the page (phase 4)
- Remembering the panel widths and the light or dark choice after closing

## Decisions

| Decision | Why | Rejected alternative |
|----------|-----|----------------------|
| The original first phase is split into phase 1 and phase 2 | Smaller features are easier to review, and the typing speed is known sooner | One phase with two very large features |
| The editor package is tested directly after the empty project | It is the biggest unknown, and typing speed can be measured without Typst | Testing it last, in the complete app |
| `re_editor` is used in one folder, behind a small boundary: show this text, and report which part changed | The package can be replaced without touching the rest | Using the package throughout the app |
| If `re_editor` misses the target: tune it within feature 2, then stop and show the measurements with the alternatives | The programmer decides before more is built on it | Starting our own editor right away; accepting slower typing |
| Typing speed is the app's own work | On a 60 Hz screen, waiting for the next redraw alone can take 16.7 ms | Measuring until the screen redraws, with a target of 34 ms |
| The Rust core is built in with Flutter's own build hooks (`native-assets`) | Tried on the programmer's Mac: works without extra programs. Windows and Linux are proven in feature 1 | Cargokit: needs CocoaPods on the Mac. This is the fallback if the hooks fail on Windows or Linux |
| The editor does not add closing quotes or brackets by itself | By default the package turns `foto's` into `foto's'` and disturbs typing é with a dead key | The package's default. Closing only brackets can be considered in phase 3 |
| Undo stays in the editor package for now; one undo removes all typing on that line | The shared undo history in the core is feature 4 of phase 4 | Building the shared history now |
| Changes are passed to the core as exact positions. If the two texts ever differ, the core takes over the editor's full text | Typst's own comparison can keep an old emoji or crash | Typst's `Source::replace` |
| All text uses the line endings of macOS and Linux inside the app | The editor converts Windows line endings, so positions would shift. Keeping a file's own line endings is part of opening files in phase 3 | Keeping both kinds in the open document |
| The system's own window frame | Buttons are where users of each system expect them | Drawing our own frame |
| The main colour is chosen from three examples in the real window | A colour is hard to judge from a description | Choosing now |
| One light/dark button per panel | Dark code beside white paper is possible | One button for both |
| The speed test has its own start file, outside the app | No hidden test switch in the released app | A test mode in the app |
| Only Apple silicon is built, set in the project itself | Matches the supported systems, halves the size | Changing Flutter's settings for the whole computer |
| `re_editor` gets its colours from us directly | It still uses the old Material copy inside Flutter and does not see our theme | Changing the package |
| GitHub's rules for the branches stay as they are | A required check would block the agreed macOS fallback | Making the checks required |
