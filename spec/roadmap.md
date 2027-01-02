# Roadmap

Statuses: todo, in progress, in review, done

Phase numbers changed twice on 2026-12-30. The spec of phase 1 still uses the old ones: Files was a part of 2, Help with Typst code was 3, Typing in the page 4, Inserting 5, Sources 6, Style guides 7, Style checks 8, Versions 9, Convenience 10 and Release 11.

## Phase 1: Foundation
Status: done
Goal: you type Typst code on the left and see the real page on the right.

Features:
1. Automated test run: GitHub Actions on Windows and Linux and a script on the programmer's Mac, on every pull request into `developer` and `main`, with a tiny app that sends one line of text through `flutter_rust_bridge` to the official Typst compiler
2. Code editor with `re_editor` behind our own layer: 200-page paper, accents, underlining (depends on: 1)
3. Typst part in Rust: compile, draw pages, report errors, guard the paper's folder (depends on: 1)
4. Live page in the app (depends on: 2, 3)
5. Simpler editor: the rules of `re_editor` where possible, and a small undo of our own (depends on: 4)

Requirements:
- R-001 (technical): The project MUST run the full test suite on every pull request into developer and main.
  Accepted when: a pull request with a failing test gets a red check, and one with only passing tests gets a green check.
- R-002 (W-002): The test run MUST cover macOS, Windows and Linux.
  Accepted when: a pull request shows a separate check for each of the three.
- R-003 (W-007, W-014): The editor MUST show a typed letter within 50 ms in a 200-page paper.
  Accepted when: in the generated 200-page paper on the M3 Mac, 95% of 1,000 typed letters meet the limit.
- R-004 (W-014): The editor MUST accept accents typed with dead keys.
  Accepted when: `é`, `ë`, `à` and `ç` each appear as one letter on a real Mac keyboard with the Dutch layout, and also when typed as `'`+`e` and `"`+`e` with the U.S. International – PC layout.
- R-005 (W-012, W-014): The editor MUST be able to underline a part of the text.
  Accepted when: a test underlines one word, and only that word is underlined after typing in front of it.
- R-006 (W-003): The program MUST update the page while the user types.
  Accepted when: a typed sentence appears in the page without pressing a button.
- R-007 (W-007): The page MUST follow a single edit within 300 ms on the M3 Mac.
  Accepted when: 95% of 100 single edits in the generated 200-page paper meet the limit.
- R-008 (W-007): The page MUST follow continuous typing within 500 ms on the M3 Mac.
  Accepted when: 95% of the updates during 1 minute of typing in the generated 200-page paper meet the limit.
- R-009 (W-003): The program MUST keep showing the last correct page while the code contains an error.
  Accepted when: after typing an unclosed bracket the page stays visible, and it updates again once the bracket is closed.
- R-010 (W-001): The page MUST be identical to the output of the official Typst program.
  Accepted when: for every test paper, both give the same image pixel for pixel, with the same Typst version, fonts and resolution.
- R-011 (W-001): The project MUST NOT alter the Typst compiler.
  Accepted when: a test fails if `Cargo.toml` has a `[patch]` section or a `typst` crate does not come from crates.io.
- R-012 (W-002): The program MUST NOT use a web view.
  Accepted when: a test fails if a web view package is in `pubspec.lock` or `Cargo.lock`.
- R-013 (technical): A paper MUST NOT be able to read files outside its own folder.
  Accepted when: a paper that reads `../secret.txt` gives an error and does not show the content, also when it reads that file through a link in its own folder.

## Phase 2: Window
Status: in progress
Goal: you write in a real window with menus, in light or dark mode, and search your paper.

Features:
1. Material 3 Expressive window in light and dark mode, with menus in Dutch and English
2. Dark page with a button for the real colours (depends on: 1)
3. Search bar (depends on: 1)
4. Replace in the search bar (depends on: 3)
5. Undo and redo buttons, and Page Up and Page Down (depends on: 1)

Requirements:
- R-014 (W-013): The window MUST use Material 3 Expressive components on all three platforms.
  Accepted when: the screen tests of the toolbar, a menu and a dialog pass on macOS, Windows and Linux.
- R-015 (technical): The program MUST offer all its own text in Dutch and English.
  Accepted when: a test finds no text that is missing in one of the two languages.
- R-016 (W-018): The program MUST have a dark mode for the window and the editor.
  Accepted when: after switching, the screen tests of the window, a menu, a dialog and the editor match the approved dark images.
- R-017 (W-018): Text MUST be readable in light and dark mode.
  Accepted when: a test measures a contrast of at least 4.5:1 for every text colour in the window and the editor, in both modes.
- R-018 (W-018): The program SHOULD follow the light or dark setting of the computer until the user chooses one.
  Accepted when: at the first start on a computer in dark mode, the app is dark.
- R-019 (W-018): The page MUST turn dark together with the app.
  Accepted when: in dark mode, a test paper has a dark background and text with a contrast of at least 4.5:1.
- R-020 (W-018): The program MUST show the real colours of the page with one button.
  Accepted when: after one click in dark mode, the page is identical to the page in light mode.
- R-021 (W-018): The dark page MUST NOT change the colours of photos.
  Accepted when: a photo has the same pixels in the dark and the light page.
- R-120 (W-025): The program MUST find text in the paper with Cmd+F, or Ctrl+F on Windows and Linux.
  Accepted when: for a word that occurs 5 times, the search bar shows 5, and Enter jumps to each one in turn.
- R-125 (W-033): The program MUST replace found text, one at a time or all at once.
  Accepted when: "Replace all" changes a word that occurs 5 times, and one undo brings all 5 back.
- R-126 (W-010): The editor MUST move one screen with Page Up and Page Down.
  Accepted when: in the 200-page paper, Page Down shows the next screen of text, and Page Up goes back.
- R-127 (W-023): The program MUST offer undo and redo as buttons, and redo with Ctrl+Y on Windows.
  Accepted when: both buttons work, and are grey when there is nothing to undo or redo. Ctrl+Y brings back an undone edit.
- R-128 (W-034): The app MUST use the accent colour of the computer until the user turns that off.
  Accepted when: with a green test accent the buttons are green, and after turning it off they have the app's own colour.

## Phase 3: Files
Status: todo
Notes: spec/notes/files.md
Goal: you open, save and export a real document.

Features:
1. Open and save, with questions before closing or overwriting
2. Recovery after a crash, and a log file (depends on: 1)
3. PDF export (depends on: 1)

Requirements:
- R-022 (W-001, W-018): Dark mode MUST NOT change the paper.
  Accepted when: the `.typ` file and the pages of the exported PDF are the same in both modes.
- R-023 (W-006): The program MUST save a paper as an ordinary local `.typ` file.
  Accepted when: the saved file contains exactly the text in the editor, and opening and saving without an edit changes no byte.
- R-024 (W-010): The program MUST export a paper to PDF.
  Accepted when: the pages of the PDF are identical to those of the official Typst program.
- R-025 (W-019, W-022): The program MUST offer unsaved text again after a crash.
  Accepted when: the app is killed during typing, and after a restart at most the last 5 seconds are missing.
- R-026 (W-019): The program MUST NOT close a paper with unsaved changes without asking.
  Accepted when: closing the window after an edit gives a choice to save, discard or cancel.
- R-027 (W-019): The program MUST NOT overwrite a file that another program changed without asking.
  Accepted when: after changing the open file elsewhere, saving asks first, and cancel keeps both texts.
- R-028 (technical): The log file MUST NOT contain text from a paper.
  Accepted when: a test opens, edits, saves and breaks a paper with a unique word, and the log does not contain that word.

## Phase 4: Help with Typst code
Status: todo
Notes: spec/notes/help-with-typst-code.md
Goal: you can use TypstWriter as an ordinary Typst editor.

Features:
1. Typst colours and underlined errors with a clear message
2. Autocompletion, closing symbols and explanation on hover (depends on: 1)
3. Typst packages, downloaded only after the user agrees

Requirements:
- R-029 (W-012): The editor MUST colour Typst code.
  Accepted when: in a sample, headings, maths, comments, strings and functions each have their own colour, in light and dark mode.
- R-030 (W-012): The editor MUST underline an error where it occurs.
  Accepted when: for 10 faulty papers, the underlined place is the one the official Typst program names.
- R-031 (W-012): The program MUST show the message of an error.
  Accepted when: for the same 10 papers, Typst's message, hint and line number are visible in the app.
- R-032 (W-012): The editor MUST offer autocompletion.
  Accepted when: after typing `#ima`, the list contains `image`, and Enter inserts it.
- R-033 (W-010): The editor MUST show an explanation on hover.
  Accepted when: hovering over `image` shows its description from Typst.
- R-121 (W-024): The editor SHOULD close `$`, `(` and `"` automatically.
  Accepted when: typing each one gives the pair with the cursor in the middle, and typing the closing symbol moves past it.
- R-122 (W-024): The editor MUST NOT add a closing symbol where it does not belong.
  Accepted when: `27"`, the second `$` of a formula, and `ë` typed as `"`+`e` get nothing extra.
- R-034 (W-010): The program MUST download a Typst package that a paper uses after the user agrees.
  Accepted when: a paper with a package from Typst Universe shows its page after agreeing, and works offline afterwards.
- R-035 (technical): The program MUST NOT connect to the internet unless the user asks for it or agrees.
  Accepted when: a test refuses the download, and the test server receives 0 requests.

## Phase 5: Typing in the page
Status: todo
Notes: spec/notes/typing-in-the-page.md
Goal: you edit your own text directly in the page on the right.

Features:
1. Click in the page and see a typed letter immediately, and let the page scroll along with the cursor in the editor
2. Type, delete, and make text bold or italic in the page, with one undo history for both sides (depends on: 1)
3. Safe behaviour at references, maths, quotation marks and generated text (depends on: 1)
4. Search in the page (depends on: 1)

Requirements:
- R-036 (W-003): A letter typed in the page MUST be visible within 50 ms.
  Accepted when: at 100 varied places, 95% meet the limit and the programmer sees no letter in a wrong position.
- R-037 (W-003): The program MUST turn typing in the page into ordinary Typst code.
  Accepted when: after typing at 100 places in the user's own text, the source is exactly the expected text.
- R-038 (W-003): The program MUST turn deleting in the page into ordinary Typst code.
  Accepted when: after deleting at 100 places in the user's own text, the source is exactly the expected text.
- R-039 (W-003): The program MUST make selected text in the page bold with a button.
  Accepted when: a selected word becomes `*word*` in the source, and a second click removes the stars.
- R-040 (W-003): The program MUST make selected text in the page italic with a button.
  Accepted when: a selected word becomes `_word_` in the source, and a second click removes the underscores.
- R-041 (W-023): The program MUST keep one undo history for the page and the editor.
  Accepted when: after 10 edits that alternate between both sides, 10 times undo restores the original text and 10 times redo brings all edits back.
- R-042 (W-003): A click on generated text MUST jump to the source that makes it.
  Accepted when: a click on a page number and on a table of contents entry puts the cursor at the code that makes it.
- R-043 (W-001, W-019): An edit in the page MUST NOT break the paper.
  Accepted when: after typing at 100 places on references, maths, quotation marks and generated text, the paper still compiles every time.
- R-123 (W-026): The page SHOULD scroll along with the cursor in the editor.
  Accepted when: after placing the cursor in a paragraph on page 50 of the 200-page paper, that paragraph is visible in the page.
- R-124 (W-026): The user MUST be able to turn scrolling along off.
  Accepted when: after turning it off, the page stays in place when the cursor moves, also after a restart.
- R-129 (W-035): The search bar MUST search the page if the user last clicked in the page.
  Accepted when: after a click in the page, a word that occurs 5 times there gives 5, and Enter shows each one in turn.

## Phase 6: Inserting
Status: todo
Goal: you build a paper with photos, tables and headings without typing Typst code.

Features:
1. Insert photos and tables, and type in table cells
2. Buttons for headings, lists and footnotes
3. Warning when a font in the document is missing

Requirements:
- R-044 (W-003): The program MUST insert a photo with a button.
  Accepted when: a chosen photo appears in the page, and in the source as ordinary Typst code.
- R-045 (W-001): The program MUST copy an inserted photo into the paper's folder.
  Accepted when: after moving the folder to another place, the official Typst program still shows the photo.
- R-046 (W-003): The program MUST insert a table with a button.
  Accepted when: choosing 3 columns and 4 rows gives a table with 12 cells, and ordinary Typst code in the source.
- R-047 (W-003): The user MUST be able to type in a table cell in the page.
  Accepted when: text typed in an empty cell appears in that cell, in the page and in the source.
- R-048 (W-009): The program MUST make a heading with a button.
  Accepted when: levels 1, 2 and 3 give `=`, `==` and `===` in the source.
- R-049 (W-009): The program MUST make a list with a button.
  Accepted when: a bulleted and a numbered list with 3 items appear in the page and as Typst lists in the source.
- R-050 (W-009): The program MUST insert a footnote with a button.
  Accepted when: the number appears in the text and the typed note at the bottom of the page.
- R-051 (W-015): The program MUST warn when a font in the paper is missing.
  Accepted when: a paper with a font that does not exist gives a warning with the name of that font.
- R-052 (W-019): Inserting a photo MUST NOT overwrite a file in the paper's folder.
  Accepted when: inserting two different photos with the same file name keeps both.

## Phase 7: Sources
Status: todo
Goal: you add a source once and cite it with a button, in the right format.

Features:
1. Choose a citation style from a list, or import one
2. Source manager with a form, and import from Zotero/BibTeX
3. Insert a citation with page numbers, and the bibliography, with a button (depends on: 1, 2)

Requirements:
- R-102 (W-031): The user MUST be able to choose a citation style from a list.
  Accepted when: the list has every style built into Typst, and choosing APA changes the references in the test paper.
- R-103 (W-031): The program MUST import a citation style from a CSL file.
  Accepted when: a style that is not built in gives the same pages as in the official Typst program.
- R-104 (W-031): The program MUST NOT accept a citation style that Typst cannot use.
  Accepted when: importing an alias file names the style it points to, and the paper is unchanged.
- R-055 (W-001): The citations MUST work in the official Typst program.
  Accepted when: a test paper with books, articles and websites in APA, MLA and Chicago gives identical pages there.
- R-056 (W-011): The user MUST be able to add a source with a form.
  Accepted when: a filled-in form for a book, an article and a website gives three entries in the `.bib` file that Typst accepts.
- R-057 (W-008): The form SHOULD name the fields that the citation style needs and that are still empty.
  Accepted when: a book without a year gives a message that names the year.
- R-058 (W-011): The program MUST import sources from a BibTeX file, such as a Zotero export.
  Accepted when: a Zotero export with 20 sources of different types gives 20 sources with the same data.
- R-059 (W-011): The program MUST insert a citation with a button.
  Accepted when: choosing a source and page 12 gives the reference with page number in the form of the chosen citation style.
- R-060 (W-008): The program MUST insert the bibliography with a button.
  Accepted when: the bibliography contains every cited source and no source that is not cited.
- R-061 (W-019): An import MUST NOT overwrite an existing source.
  Accepted when: importing a different source with the same key keeps both.

## Phase 8: Style guides
Status: todo
Goal: you pick a style guide, change it in a small window or in its file, and start a paper that has the right layout from the first letter.

Features:
1. Style guide as one Typst file with its settings at the top: import a guide folder, and copy it into the paper's folder
2. Window that is built from the settings in the file (depends on: 1)
3. New paper with the title page of the chosen guide (depends on: 1)

Requirements:
- R-076 (W-004, W-028): The user MUST be able to import another style guide as a folder.
  Accepted when: a second test guide can be chosen for a new paper without changing the app, and a guide folder copied from another computer gives identical pages.
- R-078 (technical): A style guide folder MUST NOT be able to write outside the paper's folder.
  Accepted when: importing a folder that refers to `../` is refused with a message.
- R-105 (W-030): The app MUST NOT contain a rule of a specific style guide.
  Accepted when: two test guides with different settings each give their own layout and title page, without a change to the app.
- R-106 (W-029): The window MUST show every setting in the style guide file.
  Accepted when: for two test guides, every setting is visible with its label and value.
- R-107 (W-029): The window MUST show a setting that someone added in the file.
  Accepted when: after adding a switch in the file, it is in the window without a change to the app.
- R-108 (W-029): The window MUST save a change as ordinary Typst code.
  Accepted when: after changing the margin, only that value in the file is different, and the page follows.
- R-109 (W-029): The window MUST NOT change a setting that it cannot show.
  Accepted when: a calculated value is shown as "edit in the file", and stays the same byte for byte.
- R-110 (W-029): The user MUST be able to start from a copy of a style guide.
  Accepted when: changing the copy leaves the original unchanged.
- R-111 (W-028): Changing or removing a style guide MUST NOT change existing papers.
  Accepted when: after both actions, an existing paper gives identical pages.
- R-112 (W-028): An import MUST NOT overwrite another style guide.
  Accepted when: importing a different guide with the same name keeps both.
- R-068 (W-009): The program MUST make a title page from a form.
  Accepted when: the form asks for the fields that the style guide names, and they appear on the title page.
- R-069 (W-001): A new paper MUST contain everything it needs in its own folder.
  Accepted when: the official Typst program compiles the folder to identical pages on a computer without TypstWriter.
- R-070 (W-015): The program MUST use the fallback font of the style guide, with a warning, when its font is missing.
  Accepted when: a paper with a test guide compiles in the fallback font, and the warning names both fonts.

## Phase 9: Chicago-anthropology
Status: todo
Goal: the first real style guide works, as a folder that can be swapped.

Features:
1. Word counter that counts like Word, with adjustable parts, a limit and the selection
2. Citation style, tested against every example in the guide
3. Layout and title page, with Liberation Serif as fallback font (depends on: 1)

Requirements:
- R-053 (W-008): The program MUST format references the way the Chicago-anthropology guide does.
  Accepted when: every example in the guide gives the same reference in the text.
- R-054 (W-008): The program MUST format the bibliography the way the Chicago-anthropology guide does.
  Accepted when: every example in the guide gives the same entry.
- R-062 (W-005): The word counter MUST give the same number as Microsoft Word.
  Accepted when: for every text in the fixed test set, the number equals the one counted in Word.
- R-063 (W-021): The word counter MUST show which parts count.
  Accepted when: each part, such as footnotes and the bibliography, is listed with its own number and whether it is included.
- R-064 (W-005, W-021): The user MUST be able to include or exclude a part.
  Accepted when: excluding the footnotes lowers the total by exactly the number of words in the footnotes.
- R-065 (W-005, W-021): The program MUST show when a paper is over its word limit.
  Accepted when: with a limit of 100, a paper of 103 words shows that it is 3 words over.
- R-066 (W-005): The program MUST count the words in a selection.
  Accepted when: selecting a sentence of 8 words shows 8, in the editor and in the page.
- R-067 (W-004, W-009): A new Chicago-anthropology paper MUST meet every layout rule in the guide that the app can check.
  Accepted when: each of those rules has a test that passes on a new paper.
- R-071 (technical): The project MUST NOT distribute the original guide (PDF) or Times New Roman.
  Accepted when: a test fails if the repo or an installer contains a file with that font name or a PDF in a style guide folder.
- R-113 (W-029): Every rule in the Chicago-anthropology guide MUST be editable in the window.
  Accepted when: each rule in a list of the guide's rules has a setting or a checklist item there.
- R-114 (W-030): The program MUST work without the Chicago-anthropology folder.
  Accepted when: after removing it, the app makes a paper with a test guide.
- R-115 (W-032): The project MUST NOT name the department or university behind the guide.
  Accepted when: the programmer's search for those names in all current files gives 0 results.

## Phase 10: Style checks
Status: todo
Goal: you see which rules of the style guide your paper violates.

Features:
1. Checks for layout, quotations, figures and references
2. Language checks for Dutch and English
3. Checklist for rules that need judgement

Requirements:
- R-072 (W-004): The program MUST name every violated rule that it can check.
  Accepted when: in a test paper with one violation of each of those rules, every rule is named.
- R-073 (W-020): A violated rule MUST be shown with its place in the guide.
  Accepted when: every message for the test paper contains the section of the Chicago-anthropology guide.
- R-074 (W-004): The language checks MUST work for Dutch and English papers.
  Accepted when: the Dutch and the English test text each give exactly the expected violations.
- R-075 (W-020): The program MUST show rules that need judgement as a checklist.
  Accepted when: every rule in the Chicago-anthropology guide is either checked by the app or on the checklist.
- R-077 (W-004): The checks MUST NOT report a rule that is not violated.
  Accepted when: a test paper that follows the guide gives 0 messages.
- R-116 (W-030): The style guide MUST decide which checks run.
  Accepted when: a guide with only the line spacing check gives only that message in a paper with several violations.

## Phase 11: Versions
Status: todo
Goal: you go back to an earlier version and keep your paper in sync with GitHub.

Features:
1. Save, view and restore versions
2. GitHub login and sync, without losing work (depends on: 1)

Requirements:
- R-079 (W-006): The user MUST be able to save a version.
  Accepted when: a saved version is in the list with its date, also on a computer without git installed.
- R-080 (W-006): The user MUST be able to view an older version.
  Accepted when: opening a version shows its text and page, and the current paper is unchanged.
- R-081 (W-006): The user MUST be able to restore an older version.
  Accepted when: after restoring, the files in the paper's folder are the same as when that version was saved.
- R-082 (W-019): Restoring a version MUST NOT lose the current text.
  Accepted when: after restoring, the text from just before it is in the list of versions.
- R-083 (W-006): The program MUST sync a paper with a git remote, such as GitHub.
  Accepted when: a version synced from one folder appears in a second folder after syncing there.
- R-084 (W-019): Sync MUST NOT lose work when two computers changed the same paper.
  Accepted when: after conflicting changes in two folders, both texts still exist and the user is told where.
- R-085 (technical): The program MUST NOT send a paper anywhere unless the user starts a sync.
  Accepted when: after saving 5 versions, the test remote has received 0 requests.
- R-086 (technical): The program MUST NOT sync to a public repository without a warning.
  Accepted when: syncing to a public test repository first asks for confirmation.
- R-087 (technical): The program MUST NOT store a login token in a file.
  Accepted when: after login with a test token, the token is not in the settings, the log or the paper's folder.

## Phase 12: Convenience
Status: todo
Goal: you find your way in the app and in a long paper, and see spelling mistakes.

Features:
1. Spelling check in Dutch and English
2. Outline with headings to jump to
3. Start screen with settings

Requirements:
- R-088 (W-017): The program MUST underline spelling mistakes in Dutch and English.
  Accepted when: in a test text per language with 20 mistakes, all 20 are underlined.
- R-089 (W-017): The program SHOULD suggest a correct word.
  Accepted when: for at least 15 of the 20 mistakes per language, the right word is in the list.
- R-090 (W-017): The spelling check MUST NOT mark Typst code as a mistake.
  Accepted when: a sample with functions, labels and maths but no spelling mistakes gives 0 underlined words.
- R-091 (W-016): The program MUST show an outline with the headings of the paper.
  Accepted when: the outline has the same headings, order and levels as the paper, also after adding one.
- R-092 (W-016): A click in the outline MUST jump to that heading.
  Accepted when: the heading is visible in the editor and in the page after the click.
- R-117 (W-027): The program MUST show a start screen when it opens without a paper.
  Accepted when: it offers a new paper, open, recent papers, style guides and settings.
- R-118 (W-027): The start screen MUST list recent papers.
  Accepted when: after opening 3 papers and restarting, all 3 are listed, the latest first.
- R-119 (W-027, W-034): The settings MUST keep the chosen language, light or dark mode, and the choice for the accent colour.
  Accepted when: all three are still active after a restart.

## Phase 13: Release
Status: todo
Goal: others can install TypstWriter and make a paper with the Chicago-anthropology style guide.

Features:
1. Installers for macOS, Windows and Linux, with an update check
2. Speed and display test on a borrowed Windows laptop and Linux computer (depends on: 1)
3. Installation instructions and a trial with someone who only knows Word (depends on: 1)

Requirements:
- R-093 (W-002): The program MUST have an installer for macOS, Windows and Linux.
  Accepted when: on a computer of each type without developer tools, the app installs and opens a paper.
- R-094 (W-002, W-007): The editor MUST show a typed letter within 50 ms on an ordinary laptop.
  Accepted when: 95% of 1,000 letters in the 200-page paper meet the limit on the borrowed Windows laptop and Linux computer.
- R-095 (W-002, W-007): The page MUST follow a single edit within 500 ms on an ordinary laptop.
  Accepted when: 95% of 100 single edits in the 200-page paper meet the limit on both computers.
- R-096 (W-002, W-007): The page MUST follow continuous typing within 1 second on an ordinary laptop.
  Accepted when: 95% of the updates during 1 minute of typing in the 200-page paper meet the limit on both computers.
- R-097 (W-002, W-014): The editor MUST accept accents, `^` and `~` typed with dead keys on Windows and Linux.
  Accepted when: `é`, `ë`, `à` and `ç` each appear as one letter on a real keyboard on both computers, and `x^2` and `~x` contain the ordinary signs that Typst knows.
- R-098 (W-008, W-009): Someone who knows Word but not Typst MUST be able to make a paper with the Chicago-anthropology style guide.
  Accepted when: a tester makes the paper from the definition of done and exports it to PDF within 45 minutes, without help and without typing Typst code.
- R-099 (technical): A user MUST be able to install the app with only the written instructions.
  Accepted when: a tester gets past the security warning without help.
- R-100 (technical): The program MUST show the licences of the parts it contains.
  Accepted when: a test compares the list in the app with the packages, dictionaries, style file and font in the installer.
- R-101 (technical): The update check MUST NOT run unless the user agrees.
  Accepted when: after refusing, the test server receives 0 requests.
