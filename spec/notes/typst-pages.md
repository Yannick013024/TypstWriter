# Notes for phase 2: Typst pages

Found while preparing phase 1, on 2026-12-24. Measured on the programmer's Mac (M3, macOS 27.2) with throwaway code.

## Measurements

| What | Result | What it does not tell yet |
|------|--------|---------------------------|
| Typst 0.15.1 (`typst watch`, PDF) after a small change in a 31-page essay | 24 to 29 ms, first time 165 ms | Turning a page into an image and showing it in the app is not included |
| Memory of an empty app and of one with the editor and a 30-page essay | about 150 MB each, in macOS's own `footprint` measure | Typst, its fonts and the page images come on top. The limit is 300 MB |
| App size with editor and a small Rust core, Apple silicon only | 21 MB, not packed | Typst and its fonts come on top |
| Time until the first frame, counted inside the app | 82 ms | The time macOS needs before the app's own code runs |

## Decisions

- Dark page (R-132): the paper becomes dark with light text, on screen only. Still to decide: how photos and coloured text look.
- The core keeps text as UTF-8, and the editor counts in UTF-16. `typst-syntax` can convert between them, so check whether it can replace our own conversion from phase 1.
- Compile in the background. Edits stay direct calls, because those are fast enough.

## Difficult cases

- Typst counts more characters as a line break than the editor does, such as U+000B, U+000C, U+0085 and U+2028. Never use line numbers to link the two; use positions in the whole text.
