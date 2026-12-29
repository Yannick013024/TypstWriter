# Notes for phase 3: Help with Typst code

Found while building phase 1.

- **R-029, Typst colours, and Backspace between two quotes:** the editor counts the quotes per line to see whether two belong together (case D13 of phase 1). In `27" en ""` Backspace removes one quote too few, and in `5" "a""b"` one too many. Once the editor recognises Typst code for the colours, it knows which quotes belong together. The programmer accepted the limit until then (2026-12-29).
- **R-030 and R-031, errors:** Typst also gives warnings, for example about a missing font. Phase 1 leaves them out. The programmer wants them in this phase, together with the underlined errors (2026-12-29).
- **R-030, look of the underline:** a straight red line in phase 1. Choose the final look here.
- **R-029, Typst colours, and `^` in formulas:** with the U.S. International – PC layout, `x`, Shift+6, `a` gives `xâ` instead of `x^a`, and the same goes for `e`, `i`, `o` and `u`. Once the editor knows what is a formula, it can give `^a` there. Until then, the user presses space after Shift+6 (decision of the programmer, 2026-12-29).
