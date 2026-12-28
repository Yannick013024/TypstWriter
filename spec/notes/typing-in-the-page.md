# Notes for phase 4: Typing in the page

Found on 2026-12-28 in a trial with `re_editor` 0.10.0, while preparing phase 1.

- **R-041, one undo history:** possible with the history of `re_editor`. With 10 edits that alternated between both sides:
  - Without extra work, undo restored the text in 7 steps instead of 10, because typing on the same line is joined into one step.
  - With every edit inside `runRevocableOp`, it took exactly 10 undo steps and 10 redo steps, and both ends were right.
- **R-036, a letter within 50 ms:** the page itself follows an edit in about 0.2 s (95% of 100 edits in a 205-page paper without photos, on the M3 Mac). A temporary letter is therefore needed.
