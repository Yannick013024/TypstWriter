# Notes for phase 3: Help with Typst code

Found while building phase 1.

- **R-029, Typst colours, and Backspace between two quotes:** the editor counts the quotes per line to see whether two belong together (case D13 of phase 1). In `27" en ""` Backspace removes one quote too few, and in `5" "a""b"` one too many. Once the editor recognises Typst code for the colours, it knows which quotes belong together. The programmer accepted the limit until then (2026-12-29).
