# Notes for phase 4: Type on the page

Found while preparing phase 1, on 2026-12-24.

## Undo

- Phase 1 uses the undo of `re_editor`. In this phase, undo moves to the core, so both panels share one history (R-032).
- In `re_editor`, typing on one line is one undo step, so one undo can remove a whole paragraph. Decide the size of a step with the programmer.
- In `re_editor`, clicking somewhere after an undo removes the option to redo. In the core, redo must stay possible until the next edit.
