# Validation: Window

## How to run the tests

Run these in the project folder, one at a time.

| Command | What it checks | Good result |
|---|---|---|
| `tool/test_macos.sh` | All four below, on the Mac, and reports the result on the pull request | A green `macOS` check on the pull request |
| `cargo test --manifest-path rust/Cargo.toml` | The Typst part in Rust, with the dark page | Every block ends with `test result: ok` |
| `flutter analyze` | Mistakes in the Dart code that can be seen without running it, such as a missing translation | `No issues found!` |
| `flutter test` | The window, search and editor, with a stand-in for Rust | `All tests passed!` |
| `flutter test integration_test -d macos` | The whole app. Opens a window | `All tests passed!` |

An "approved image" is a picture of a part of the window that you approved. The test makes the same picture again and fails when it looks different.

## Tests

| Requirement | Type | What the test does | If this breaks, the user sees |
|---|---|---|---|
| R-014 | approved example | Compares the toolbar, a menu and a dialog with the approved images on all three platforms | A broken or missing button |
| R-015 | unit | Builds the window in Dutch and looks for English text, also in tooltips and names for screen readers | English words in a Dutch app |
| R-015 | unit | Gives every message code from the Rust part and expects a Dutch and an English text | An English message, or none |
| R-016 | approved example | Compares the window, a menu, a dialog and the editor with the approved dark images | White parts in dark mode |
| R-017 | accessibility | Measures the contrast of every text in both modes, for our own colour and every accent colour of macOS | Text that is hard to read |
| R-018 | unit | Starts with a computer in dark mode, then chooses light and changes the computer again | The app ignores the computer, or the user's choice |
| R-019 | unit | Draws the dark test paper and measures the contrast of text, formulas and cells | Dark text on a dark page |
| R-020 | integration | Clicks the button, scrolls and types, and compares every page with the light page | A mix of dark and light pages, or wrong colours |
| R-021 | unit | Compares the pixels inside each photo on the dark and the light page | Photos that look like a negative |
| R-120 | unit | Finds a word that occurs 5 times and presses Enter 6 times | The wrong number, or a skipped place |
| R-125 | unit | Replaces one and all, then undoes and redoes | Damaged text, or work that cannot be brought back |
| R-120, R-125 | performance | Types with 72,000 matches in the 200-page paper | Letters appear late while searching |
| R-126 | unit | Presses Page Down and Page Up in the long paper | Nothing happens |
| R-127 | unit | Clicks both buttons, checks when they are grey, and presses Ctrl+Y as on Windows | A button that does nothing |
| R-128 | unit | Gives a green accent colour, then turns the switch off | The wrong colour, or a switch that does nothing |
| R-003, R-007, R-008 | performance | Repeats the speed measurements of phase 1 with the new window | A slower app than before |

The test for R-021 is also broken on purpose once, to see that it really fails.

## Supported input

| Feature | Supported input | Where users get it | Example |
|---|---|---|---|
| Window | macOS, Windows and Linux, in light or dark mode, with or without an accent colour | The settings of the computer | Dark mode with a green accent |
| Window | A window from 400 x 300, and texts from 100% to 200% | Dragging the window, the settings of the computer | Texts at 150% |
| Window | Mouse, keyboard and screen reader | The user | Cmd+, then the arrow keys and Enter |
| Dark page | Every paper that Typst can compile | Their own papers | Text, formulas, tables, drawings, highlights |
| Dark page | Photos: PNG, JPG, GIF and WebP. Never changed | Phone, camera, website, screenshot | `photo.jpg` |
| Dark page | Logos: PNG, GIF and WebP that are at least two thirds transparent. Inverted | The website of a university | The Radboud logo |
| Dark page | PNG, GIF and WebP with less transparency. Original colours on a white background | A cut-out photo, a compact logo, a screenshot of a window with its shadow | `faded.png` |
| Dark page | Pictures made of pixel values in Typst code. Same rule as a PNG | Typst code | `image(bytes, format: (encoding: "rgba8", …))` |
| Dark page | Drawings: SVG and PDF without a photo inside. Inverted | A logo, or a graph from R, Python or Excel | `logo.svg` |
| Dark page | Drawings: SVG and PDF with a photo inside. Original colours on a white background | A poster, or a heat map from Python | A graph with a photo |
| Search bar | Typed or pasted text, on one line | Keyboard, or copied from the paper | `$x^2$`, `foto's`, `café` |

Other input:

- Texts above 200%, and typing Chinese or Japanese, are not supported.
- An SVG or PDF with a photo inside keeps its colours, also its lines and text, on a white background.
- A logo or graph saved as PNG or JPG with its own white background keeps its colours.
- A cut-out photo with a lot of empty space around it, at least two thirds of the picture, becomes a negative.
- A PNG, GIF or WebP that is less than two thirds transparent gets a white box on a coloured block too. A white logo is then not visible.
- A photo in a few rare files is not noticed, and becomes a negative: an SVG with a name prefix (`<ns0:image`), a compressed SVG (`.svgz`) and a PDF with an inline image.
- Pattern fills and emoji keep their own colours.
- In all these cases, the button shows the real colours.
- A line break in pasted search text becomes a space. A phrase that runs over two lines in the source is not found.
- An accent stored as a separate character, sometimes in text copied from a PDF, is not found when searching for the ordinary letter.

## Difficult cases

"Checked" means that a small trial on 2026-12-30 showed the problem in Typst 0.15.1 or `re_editor` 0.10.0. "Calculated" means calculated with the contrast formula of WCAG 2.2.

### A. Dark page

| Case | Input | Expected result | Source |
|---|---|---|---|
| A1 Ordinary text and formulas | Black text, a fraction and a root | White, also the lines of the fraction and the root | R-019 |
| A2 Coloured text | A link in `blue`, code, `maroon`, `purple` | The same hue, with at least 4.5:1 where the light page has that too | Calculated |
| A3 Faint text | `gray` text and a light "DRAFT" watermark | As faint as on the light page, not brighter | Calculated |
| A4 Cells and highlights | Black text on `#dde8ff` and in `#highlight`, white text on `navy` and `black` | The cell and its text are inverted together, and stay at least 4.5:1 | Calculated |
| A5 Page with its own colour | `#set page(fill: rgb("#fffbe6"))`, and `fill: none` | A dark page without light edges | `typst-render` 0.15.1, `lib.rs` |
| A6 Drawing made in Typst | Black arrowheads and dots, dashed lines, a gradient | All visible, and the gradient is inverted | R-019 |
| A7 Photo that is rotated or has rounded corners | `landscape.png` at 12°, `photo.jpg` with `radius: 8pt` | The same pixels inside the photo. The edge pixels mix with the page and are not compared | Checked |
| A8 Half-transparent photo | `faded.png` | The picture looks the same as on the light page, on a white background | Checked |
| A9 Logo as SVG or PDF | Black lines on a transparent background | Light lines on the dark page | Example of the programmer |
| A10 Real colours, then go on | Click the button, scroll to a page that was not drawn before, type a letter | Every page shows the real colours | R-020 |

### B. Search and replace

| Case | Input | Expected result | Source |
|---|---|---|---|
| B1 Going round | 5 times `fiets`, press Enter 6 times | 1 of 5 to 5 of 5, then 1 of 5. The search field keeps the focus, and no line break enters the paper | R-120 |
| B2 First match | Cursor on line 10, `fiets` on lines 3 and 12, typed letter by letter | Line 12: the first match after the cursor | Checked |
| B3 Esc and Cmd+F | Esc in the search field, Cmd+F while the bar is open | The bar closes and the editor gets the focus. The search word is selected | Checked |
| B4 Undo after "Replace all" | "Replace all", then Cmd+Z | The paper is as before. The editor gets the focus after "Replace all" | Checked |
| B5 Click elsewhere, then "Replace" | Click on line 4 while the match on line 1 is current | The first match from the click onwards is replaced | Checked |
| B6 New text contains the search word | `fiets` by `stadsfiets`, and by `fietsen`, "Replace" 4 times with 3 matches | Every place changes once. The fourth click does nothing | Checked |
| B7 Signs with a special meaning | Search `x^2`, `(` and `$x^2$`, and replace by `$1 #x` | Everything is ordinary text | Checked |
| B8 Upper and lower case | `Fiets fiets FIETS`, with the button on and off | 1 and 3 matches | Checked |
| B9 Quotes and spaces | `foto's` and `foto’s`, `10 km` with an ordinary and a fixed space | Both are found | Checked |
| B10 Accents | Search `cafe` in a text with `café` | No match, and no loose accent after replacing | Checked |
| B11 Quick clicks | "Replace" twice without a pause, or a new word and at once "Replace all" | Both count, with the new word | Checked |
| B12 Nothing left | Replace the only word in the paper by nothing, then undo | An empty paper, no crash, and the word comes back | Checked |
| B13 Dead key on a Mac | `^` as a dead key, then `2`, in both fields | `^2`, not `ˆ2` | Checked |
| B14 Very many matches | Search `e` in the 200-page paper, then type in the editor | A letter within 50 ms | R-003 |
| B15 File names and labels | `fiets` in `image("fiets.jpg")` and `@fiets2020`, "Replace all" | These change too, and the bar shows the number of changes | Decision |

## Check it yourself

1. Start the app on a computer in dark mode. The window, the editor and the page are dark.
2. Choose light in the menu, then dark, then "Follow system settings". Everything changes together.
3. Switch the language. The toolbar, menus, tooltips and the Mac menu bar change.
4. Turn the accent colour off and on. The buttons change colour.
5. Look at the test paper on the dark page. You can read all text, the photos are normal, and the logo is light.
6. Click the button for the real colours, scroll and type. The page stays as on paper.
7. Press Cmd+F, search a word, press Enter a few times, replace one and then all. Press Cmd+Z once: everything from "Replace all" is back.
8. Type `é`, `ë` and `x^2` in the editor and in the search field.
9. Press Page Down and Page Up in the 200-page paper.

## Security

- [ ] Permissions: a paper still cannot read files outside its folder. The tests of R-013 pass unchanged
- [ ] Input: search text is never used as a pattern, and a broken SVG or PDF gives a message, not a crash
- [ ] No secrets in code, logs or git
- [ ] Personal data: search words are not stored or logged. The example images of the programmer, with a name and student number, are not in the repo
- [ ] New packages come from pub.dev with a free licence, and none of them uses a web view

## Ready to merge when

- [ ] Every MUST and MUST NOT has a passing test
- [ ] Every SHOULD and SHOULD NOT is met, or the deviation is explained
- [ ] The full test suite passes
- [ ] The automated test run on the pull request is green
- [ ] The review has no blocking findings
- [ ] The programmer reviewed each feature before it was merged into the spec branch
- [ ] The programmer did the manual checks

## Results

Filled in by yannick-implementation

Feature 1: see pull request #13

Feature 2: see pull request #14. Reviewed by the programmer and merged in `b0bd63c` on 2027-01-02. After the merge, on the Mac: 116 Rust tests and 753 Flutter tests passed, `flutter analyze` without issues.

- **Review:** after round 3, the programmer chose a simpler rule for logos: only the transparency counts, not the colours. Round 4 found one blocking case, a compact white logo on a coloured block. The programmer accepted it, see "Other input".
- **Decisions of the programmer:** the sun and moon button works only with the mouse, without a shortcut. The highlight is nearly invisible on the black page, because every contrast stays the same; that is accepted.
- **Older fault, accepted by the programmer:** a photo that is enlarged to about 12,000pt needs about 2.8 GB, also on the light page.
- **Tests that passed at once:** how each was checked is in its commit message.
- **Not tested yet:** Windows and Linux, `tool/test_macos.sh`, and the tests in a real window after the last change of the button (`3c8b0a0` and `40cb0ab`). They run at the end of the phase.
