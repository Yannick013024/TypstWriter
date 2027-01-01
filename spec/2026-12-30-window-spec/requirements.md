# Requirements: Window

## Context

Phase 1 proved the editor and the live page, in a plain English window with fixed colours. This phase turns it into a real window: a toolbar and menus in Dutch and English, light and dark mode, a dark page, and a search bar. Opening, saving and exporting come in phase 3, so the window keeps its notice that nothing is saved.

Facts the builder needs:

- `material_3_expressive` 1.2.5 has fixed English texts, such as "More options" in the overflow menu of its toolbar, and "Close", "Cancel" and "OK" in dialogs. Pass our own texts everywhere, and do not use that overflow menu.
- `Page`, `Frame` and `FrameItem` of Typst keep text, shapes and pictures apart. A copy of the compiled page can be changed before `typst-render` draws it.
- A pattern fill (`tiling`) in Typst cannot be changed from outside.
- The search of `re_editor` 0.10.0 makes mistakes: replacing `fiets` by `stadsfiets` three times gives `stadsstadsstadsfiets`, quick clicks are lost, and the cursor moves back while typing the search word. It also has a hidden shortcut for patterns (Cmd+Alt+R).
- `canUndo` and `canRedo` of `re_editor` answer for its own history, which the app does not use.
- Page Up and Page Down do nothing in `re_editor`.
- macOS can send `ˆ` instead of `^` for a dead key. The correction works only in the editor, not in a search field.

## In scope

| ID | Requirement | Details for this phase |
|---|---|---|
| R-014 | Material 3 Expressive components on all three platforms | Toolbar, menu and dialog |
| R-015 | All own text in Dutch and English | Also tooltips, names for screen readers, the Mac menu bar and our own messages from the Rust part. The app starts in the language of the computer: Dutch, or else English. Typst's own error messages stay in English |
| R-016 | Dark mode for the window and the editor | The editor follows the theme of the app |
| R-017 | Text is readable in light and dark mode | At least 4.5:1, also with every accent colour that macOS offers |
| R-018 | Follows the light or dark setting of the computer until the user chooses | Choices in the menu: light, dark, as the computer |
| R-019 | The page turns dark together with the app | Text, lines, shapes and background are inverted by one rule |
| R-020 | One button shows the real colours of the page | Only visible in dark mode. Stays on until the next click, for every page |
| R-021 | The dark page does not change photos | PNG, JPG, GIF and WebP, and an SVG or PDF with a photo inside. Inverted are only an SVG or PDF without a photo, and a PNG, GIF or WebP that is at least two thirds transparent, such as a logo |
| R-120 | Find text with Cmd+F, or Ctrl+F on Windows and Linux | "2 of 5", a button for upper and lower case, Enter and Shift+Enter, Esc |
| R-125 | Replace found text, one at a time or all at once | One undo brings back everything after "Replace all" |
| R-126 | Page Up and Page Down | Moves the cursor and the view by one screen |
| R-127 | Undo and redo as buttons, and Ctrl+Y on Windows | Grey when there is nothing to undo or redo |
| R-128 | The accent colour of the computer as the main colour | A switch in the menu turns it off. The app then uses its own colour |

## Out of scope

- Opening, saving, recovery and PDF export: phase 3. So is R-022: dark mode does not change the file or the PDF.
- Colours for Typst code, and underlined errors: phase 4.
- Keeping the chosen language, mode and accent colour after a restart (R-119), and a settings page: phase 12.
- Searching with patterns (regular expressions), and searching in the page on the right.

## Decisions

| Decision | Why | Rejected alternative |
|---|---|---|
| "Window and files" is split in two phases | Together they had about 1,500 lines and more than 4 features | One large phase |
| One rule for the dark page: everything is inverted, and each colour keeps its contrast with the page | Decision of the programmer. Readable text stays readable, and a cell and its text change together | Exceptions for light cells and for text on photos: complicated |
| The page is black (`#000000`) and black becomes white (`#ffffff`), so the contrast between any two colours stays identical | Decision of the programmer in task 2.5 (2026-12-31): one-to-one, also for colours from packages | A dark grey page: every contrast becomes smaller. Brighter strong colours: the differences change |
| The hue stays the same | A red line stays reddish | Plain inversion: red becomes cyan |
| Drawings and logos are inverted, photos never. An SVG or PDF with a photo inside keeps its colours, on a white background. A PNG, GIF or WebP is a logo if at least two thirds of its pixels are less than 10% visible. With less transparency, it keeps its colours on a white background | Decision of the programmer (2027-01-01). The Radboud logo is a PNG, and its black lines would disappear on a dark page. In a trial, no cut-out photo was more than 60% transparent, and 38 of 40 logos gave the same answer as PNG and as WebP. A compact logo gets a white box, which is readable | Counting colours: a logo as WebP was often missed. A limit of half: 3 of 7 cut-out photos became a negative |
| Our own search in Dart, behind the editor layer | The search of `re_editor` makes mistakes when replacing | Using the search of `re_editor` |
| The search treats every sign as ordinary text | `$x^2$` and `(` are common in Typst | Patterns: unknown to Word users |
| Toolbar and menu in the window on all platforms, with a short Mac menu bar: TypstWriter, Edit and Window | The same app everywhere, without every command in two places | A full Mac menu bar |
| The texts are a Dart class per language with the same members, like two Java classes that implement one interface | The compiler reports a text that is missing in one language | Translation files with a generator |
| Approved images are made on the Mac, and stay exact there. On Windows and Linux, the average colour of a block of 20 x 20 pixels may differ by at most 24 of 255 | Letters are drawn differently per platform: at most 16 on GitHub. A missing gear button or menu line gives 29 or more | At most 0.5% different pixels: letters already give 0.6 to 1.5%, and a missing button only 0.2%. Three sets of images to approve |
| The app's own colour is teal (`#00687a`) | Calm, and different from the red errors and the yellow notice | Blue, violet, green, terracotta |
| The content of the window is at least 400 x 300 | In a narrower window, the button for the menu falls off the right side | No minimum |
| On the Mac, the title bar follows the chosen light or dark mode | A dark title bar on a light window looks broken | On Windows and Linux too: later |
| The menu grows with the text size of the computer, up to 200%. In a window narrower than about 584, long lines may still be cut off | From about 130%, lines were cut off, also in a wide window | A fixed size. Long lines on two lines: extra code for a rare case |
| Cmd+, or Ctrl+, opens the menu, and Enter closes the About dialog | Tab is indent in the editor, so the menu could not be reached with the keyboard | Only the mouse |
| The Mac menu bar has "Settings…" under TypstWriter, which opens the same menu | Mac users look for it there | Only the gear and Cmd+, |
| A held Enter that closes the menu or the dialog types empty lines in the paper | Undo removes them | Ignoring the key until it is released: built, but on Linux it could swallow a typed letter |
| The About dialog ignores the repeats of a held key | Otherwise a held Enter on "About" closes the dialog at once | Leaving it as it is |
| The menu closes after every choice | As menus usually work | A menu that stays open |
| A computer in another language than Dutch or English starts the app in English | There are only two languages | Asking at the first start |
| "Settings…" does nothing if a paper cannot be opened | That screen has no gear. Look at it again with the start screen | A menu on that screen |
| If the app starts without focus, a change of the accent colour before the first focus is only seen at the next return | Rare, and the app asks only once at the start | Asking twice |
| On Linux, the question for the accent colour may block the app if the system does not answer: about 25 seconds, read in the source code | Rare, and the app asks only once at the start. To check on a real Linux computer | No accent colour on Linux, or our own C++ code |
| A screen reader says which menu line is chosen, but reads each name twice | The double names come from the package. Solving that moves the check marks | Solving both, or neither |
| The app opens the path of a `.typ` file, and no longer a folder. The five tests of the folder search were removed for that reason | In phase 3 the user chooses a file, so searching a folder for `main.typ` is not needed | Searching the folder for `main.typ`, as in phase 1 |
| `material_3_expressive` stays behind our own layer in `lib/window/` | If it fails, `material_ui` replaces it in one place | Using it directly everywhere |
