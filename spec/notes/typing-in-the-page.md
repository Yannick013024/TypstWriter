# Notes for phase 5: Typing in the page

Found on 2026-12-28 in a trial with `re_editor` 0.10.0, while preparing phase 1.

- **R-041, one undo history:** since feature 5 of phase 1 the app has its own undo (`lib/editor/undo_steps.dart`). An edit in the page has to become a step there. Typing at another place already starts a new step.
- **R-036, a letter within 50 ms:** the page itself follows an edit within 176 ms (95% of 100 edits in the 205-page paper with photos, on the M3 Mac, measured in phase 1). A temporary letter is therefore needed.
