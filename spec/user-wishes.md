# User wishes

| ID | Wish, in the user's words | Who asked | Importance |
|----|---------------------------|-----------|------------|
| W-001 | "it is key that the application remains as portable as possible. So the typst files should also be compilable in other editors. The compiler must not be altered and output should be the same in different typst editor applications" | Yannick | high |
| W-002 | "A native fast, multi-platform typst editor"; "as native as possible and fast, so web views are discouraged" | Yannick | high |
| W-003 | "WYSIWYG output file on the right and the editor on the left"; typing in the output, "and also inserting tables, photos, editing bold, italic text etc" | Yannick | high |
| W-004 | "a styleguide implementation. Such that students automatically adhere to the style requirements of their department"; "you don't have to give an explanation, only which rule is violated" | Yannick | high |
| W-005 | "There should be a word counter"; "use the same way for counting words as document editors like word uses" | Yannick | high |
| W-006 | "I also want git integration for saving. But I also want local save files of course" | Yannick | high |
| W-007 | "a large paper of 200 pages with graphics (photos) and mathematical code" must stay fast | Yannick | high |
| W-008 | "Refering to sources takes a lot of time" | Students, passed on by Yannick | high |
| W-009 | "I do not want to think about spacing and document layout" | Students, passed on by Yannick | high |
| W-010 | "the features that are common in typst editors should be included" | Yannick, for Typst users | high |
| W-011 | Source manager: a form or a Zotero/BibTeX import, and a button to insert a citation (chosen from a list) | Yannick | high |
| W-012 | Help with Typst code: colours, autocompletion and clear errors (chosen from a list) | Yannick | high |
| W-013 | "also material 3 (expressive) design" | Yannick | high |
| W-014 | The code editor: "I want to build it early on in the project" | Yannick | high |
| W-015 | A warning when a font is missing | Yannick | high |
| W-016 | Document outline (chosen from a list) | Yannick | medium |
| W-017 | Spelling check in Dutch and English (chosen from a list) | Yannick | medium |
| W-018 | "I am missing a dark mode option. For both the editor and the output file (WYSIWYG) and the application as a whole. M3E should be adapted to it" | Yannick | medium |
| W-019 | Losing work (chosen from a list) | Students, passed on by Yannick | high |
| W-020 | Unclear style rules (chosen from a list) | Students, passed on by Yannick | high |
| W-021 | Not knowing which parts count towards the word limit (chosen from a list) | Students, passed on by Yannick | high |
| W-022 | Unsaved text is back after a crash | Suggested by Claude, accepted by Yannick | high |
| W-023 | "a shared undo": one undo history for the page and the editor | Suggested by Claude, accepted by Yannick | high |
| W-024 | Closing `$`, `(` and `"` automatically, with the cursor in the middle: "$ only prints $ and not $$ with the cursor in the middle, same goes for ( and "" | Yannick | medium |
| W-025 | Searching in the text with Cmd+F | Yannick | high |
| W-026 | The page scrolls along with the cursor in the editor; "There should also be an option to turn this off" | Yannick | medium |
| W-027 | "a menu screen [...] can be added in later phases of the project": a start screen with new, open and recent papers, style guides and settings (chosen from a list) | Yannick | medium |
| W-028 | "check whether the styleguides are portable" | Yannick | high |
| W-029 | "people who have little knowledge of typst should be able to specify their styleguide in some kind of menu"; "The main things (everything in [original name] style guide) has to be editable via a small window. The file that results from this can be edited in typst"; "The new options resulting from the styleguide are then visible in the edit styleguide window" | Yannick | high |
| W-030 | "The app should not be based around the [original name] styleguide in any way, it should be a component that is swapped out"; it "should be called Chicago-anthropology" | Yannick | high |
| W-031 | "the user can select chicago, APA etc for citation style" | Yannick | high |
| W-032 | "there must be no references of [original names] in the project" | Yannick | high |
| W-033 | Find and replace in the search bar (chosen from a list) | Yannick | medium |
| W-034 | The accent colour of the computer as the main colour of the app, "but there is an option to turn it off" | Yannick | medium |
| W-035 | Searching in the page too: "later on you also have to search in the output file if that one is selected" | Yannick | medium |

## What students do today

They write in Word and type their references and bibliography by hand.

## Decisions about wishes

- W-004 and W-020: a violated rule is shown with its name and its place in the guide, without an explanation.
- W-018: the page turns dark together with the app, and one button shows the real colours. Photos, the PDF and the Typst code do not change. "The only thing you have to do is invert colors on the page for text, background. For the code editor you follow the theme of the app" (2026-12-30). So text, lines, shapes and background follow one rule, on a black page. SVG and PDF pictures, such as logos, are inverted too.
- W-029: a style guide is one Typst file with its settings at the top, and the window is built from those settings. A new kind of automatic check still needs a change to the app. Until then, that rule can go on the checklist.
- W-031: the list has the styles built into Typst. Every other style is imported as a CSL file. The app cannot design a citation style.
- W-032: the names are removed from the current files. They stay in two old commits, because rewriting the history changes nearly all commit IDs.
