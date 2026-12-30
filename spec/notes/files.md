# Notes for phase 3: Files

Found while preparing and building phase 1, and while preparing phase 2 (2026-12-30).

- **Order and size:** open and save (about 350 lines), then recovery and log file (about 250), then PDF export (about 120). Estimates, without tests.
- **R-023, saving without changing a byte:** `re_editor` turns Windows line endings (CR LF) into LF. A text with both kinds also changes. Tabs and a final line break stay the same. Our own layer has to remember the line endings of a file and restore them when saving.
- **Opening a file on macOS:** the sandbox is switched off in phase 1, so the app can read the photos next to a `.typ` file.
- **Opening files:** recognise names that end in `.TYP`, and decide what saving does with a byte order mark.
- **R-026, closing the window:** Flutter's `AppLifecycleListener.onExitRequested` can cancel closing. In its source, Linux sends the close button of the window through it, and macOS sends Quit through it. Expected but not tried: on macOS, the red button closes the window before the question, which needs about 10 lines of Swift (`windowShouldClose`).
- **R-024, PDF export:** `typst-pdf` 0.15.1 is official, but not yet in `Cargo.lock`. Take the versions of its dependencies from Typst's own lock file. `typst compile --creation-timestamp` exists, so the exported file can probably be compared with the official one byte for byte. Not tried.
- **R-022, dark mode does not change the paper:** the dark page is made from a copy of the compiled page, only for the screen. Export must use the original.
- **Packages looked at:** `file_selector` 1.1.0 and `path_provider` 2.1.7, both official. `window_manager` 0.7.2 is probably not needed.
- **Notice "Nothing is saved":** the window shows it until saving works. Remove it in this phase.
