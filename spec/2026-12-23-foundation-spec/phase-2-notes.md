# Notes for phase 2: Typst pages

Worked out while phase 1 was specified, before the first phase was split. These notes are input for the spec of phase 2, which gets its own approval.

## Trial measurements

On the programmer's Mac (MacBook Air M3, 60 Hz screen), with a generated essay of 29 pages, outside the app:

| What | Measured | Target |
|------|----------|--------|
| Change until the new page image, Typst only | 95% within 29 ms | 100 ms |
| First typesetting of the essay | 0.45 s | - |
| Finding the fonts on the computer | 0.2 s | - |
| Memory of Typst after 60 changes, standard cache | 413 MB | 300 MB for the whole app |
| Memory of Typst after 400 changes, cache trimmed after each change | 140 MB | 300 MB for the whole app |
| Memory of an empty Flutter app | 35 MB | 300 MB for the whole app |

## Details per requirement

- R-008: page images are identical, pixel by pixel, to those of the official `typst` 0.15.1 command, using only the included fonts, at the same size, before inverting.
- R-009 and R-010: Libertinus Serif and New Computer Modern come with the app.
- R-011: 9 of 10 starts are ready for typing within 1 second. The time until the first page is measured and reported, without a target.
- R-013: 95% of the changes show on the visible page within 100 ms, with the 30-page essay.
- R-014: memory stays under 300 MB during 10 minutes of typing in the essay. We use the number that Activity Monitor shows under "Memory".
- R-015: the app as a zip file is smaller than 100 MB.
- R-012 and R-016 are measured again with Typst included.

## Choices the programmer made

- Ready means you can type; the page may follow.
- Dark paper by inverting the whole page image, photos included. The document, export and print never change. Photos with normal colours can be considered in phase 9.

## Proposed choices, to be confirmed in phase 2

- The pages are shown below each other, fitted to the width of the panel, with vertical scrolling.
- If the code has an error, the last good pages stay, with one line that shows Typst's own message. A warning does not stop the update.
- If typesetting takes longer than 2 seconds, a line says the app is still working. A document that never finishes cannot be stopped: Typst has no way to do that, and a separate program beside the app costs memory and speed.
- Typst's cache is trimmed after every change, keeping only what the last change used.
- Only the pages in view, plus one before and after, are kept as images. One page image takes about 8 MB.
- A page too large for a sharp image is shown less sharp.
- Transparent paper is shown on white, and inverted like other paper when the panel is dark.
- Packages and other files in a document give an error in this phase. The parts of Typst that can download are not built in.
- The compiler gets enough working memory (stack) for deeply nested documents, because that kind of crash cannot be caught.
- The reference images of phase 1 have an empty page panel, so the programmer approves new ones.

## Difficult cases

Found by a separate agent that did not know the plan. Status: proposed.

| Case | Input | Expected result | Source |
|------|-------|-----------------|--------|
| 1. Everything deleted | Select all, delete, undo | One empty white page, then the text and pages return | Tried |
| 2. Typing through an error | Type `Zie @jansen2019 voor` quickly, remove the `@`, keep typing | No character is lost, an old page never replaces a newer one, the message disappears | Follows from the requirements |
| 3. Email address on the title page | `y.jansen@student.ru.nl` | The last good page stays, with Typst's message; typing continues | Tried: Typst reads `@student.ru.nl` as a reference |
| 4. Long editing | 10 minutes of typing in the essay | Under 300 MB, updates within 100 ms | Tried with 400 changes in Typst alone: 140 MB |
| 5. Very many pages | `#for i in range(3000) { [a]; pagebreak() }` | Scrolling works, memory stays under 300 MB | Calculated: all pages as images would take 24 GB |
| 6. One endless page | `#set page(height: auto)` with `#lorem(12000)` | Right proportions, possibly less sharp | Tried: 24,671 pixels high; Flutter's limit is 16,384 |
| 7. Centimetres instead of millimetres | `#set page(width: 210cm, height: 297cm)` | No crash, memory stays under 300 MB | Tried: a full image would take 802 MB |
| 8. Code that runs very long | `#for i in range(100000) { [woord ] }` | A line says the app is still working and typing continues. Once Typst has finished, the page shows the newest text | Tried: still running after 15 seconds |
| 9. Deep nesting | A function that nests 65 blocks; 110 nested square roots | An error message or a page, never a closed app | Tried: crashes with too little working memory |
| 10. Unknown font | `#set text(font: "Times New Roman2")` | The page updates in Libertinus Serif | Tried: Typst gives a warning, not an error |
| 11. Today's date | `#datetime.today().display()` | Today's date | Tried: without a date the whole document fails |
| 12. Package or missing file | `#import "@preview/cetz:0.3.0"`; `#bibliography("bronnen.bib")`; `#image("../../../../../etc/hosts")` | A message each time, the last good page stays, no connection | Tried |
| 13. Emoji without an emoji font | `Hoi 😀 café €` with only the included fonts | The same page as the official command: boxes for the emoji, é and € correct | Tried |
| 14. Transparent paper | `#set page(fill: none)`; `#set page(fill: rgb("#ff000080"))` | The page image equals the official one. On screen it lies on white, and is inverted when dark | Tried |
| 15. Buttons and the system setting together | Click only the page button, break the code, switch the system to dark and back | The clicked panel keeps its choice, the other follows. No change in the text | Follows from the requirements |
| 16. Smallest window and another screen | Divider fully left and right in an 800 × 500 window; move to a screen with a lower resolution | Both buttons stay reachable, nothing is cut off, the page stays sharp | Follows from the requirements |
