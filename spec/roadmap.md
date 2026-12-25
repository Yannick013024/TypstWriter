# Roadmap

Statuses: todo, in progress, in review, done

## Phase 1: Foundation
Status: in progress
Goal: the app opens with two panels, and we know whether typing is fast enough

Features:
1. Automated test run, on an empty Flutter and Rust project
2. Code editor in the left panel, replaceable, with a typing speed test on a 30-page essay. Riskiest part (depends on: 1)
3. Link between the editor and the document in the core, so both always hold the same text (depends on: 2)
4. App window with two resizable panels, Material 3 in light and dark, English and Dutch (depends on: 2)

Requirements:
If a speed or size target cannot be met, the programmer decides about the target before the next phase starts.
- R-001 (technical): The project MUST run the full test suite on every pull request into developer and main.
  Accepted when: a pull request with a failing test gets a red check, and one with only passing tests gets a green check.
- R-002 (W-008): The app MUST build on macOS, Windows and Linux.
  Accepted when: the test run produces an app on each of the three systems that starts and shows the main window.
- R-003 (W-001): The app MUST show the code panel on the left of the page panel in one window.
  Accepted when: both panels are visible after the first start.
- R-004 (W-001): The user SHOULD be able to resize the panels.
  Accepted when: dragging the divider makes one panel wider and the other narrower.
- R-005 (W-009): The interface MUST look the same on all three systems.
  Accepted when: screenshots of the main window on the three systems match one shared reference image within the tolerance set in the test.
- R-006 (W-009): The app SHOULD follow the system's light or dark setting.
  Accepted when: changing the system setting changes the app without a restart.
- R-007 (technical): The interface MUST be available in Dutch and English.
  Accepted when: a system set to Dutch shows Dutch texts, and any other language shows English texts.
- R-012 (W-002): A typed character MUST be ready to show within 16 ms in the panel where it is typed.
  Accepted when: in the speed test with a 30-page essay, 95% of the typed characters stay within 16 ms.
- R-016 (technical): The app MUST NOT use the internet in this phase.
  Accepted when: a test that records network traffic sees no connection.
- R-131 (W-020): The user MUST be able to switch each panel between light and dark with a button.
  Accepted when: the button in one panel changes only that panel, and the document's code stays identical.

## Phase 2: Typst pages
Status: todo
Notes: spec/notes/typst-pages.md
Goal: the page follows your typing, and we know whether everything together is fast enough

Features:
1. Typst compiler in the core, with pages identical to the official tool
2. Live pages in the right panel (depends on: 1)
3. Full speed test: start, typing, page, memory and size (depends on: 2)

Requirements:
If a speed or size target cannot be met, the programmer decides about the target before the next phase starts.
- R-008 (W-011): The app MUST make pages with the official Typst compiler.
  Accepted when: the sample document gives the same page images as the official Typst tool of the same version.
- R-009 (W-014): Documents without a font setting MUST use Libertinus Serif.
  Accepted when: a plain document shows Libertinus Serif on a computer where that font is not installed.
- R-010 (W-014): New Computer Modern MUST be available without installing it.
  Accepted when: a document that uses this font compiles without a font warning on a computer where it is not installed.
- R-011 (W-002): The app MUST be ready for typing within 1 second after starting.
  Accepted when: in the speed test on the programmer's Mac, 9 of 10 starts stay within 1 second.
- R-013 (W-002): The page MUST be updated within 100 ms after a change.
  Accepted when: in the speed test with a 30-page essay, 95% of the updates stay within 100 ms.
- R-014 (W-002): The app MUST use less than 300 MB of memory.
  Accepted when: memory stays under 300 MB during 10 minutes of editing a 30-page essay.
- R-015 (W-002): The download MUST be smaller than 100 MB.
  Accepted when: the packed macOS app is smaller than 100 MB.
- R-132 (W-020): The page MUST show dark paper with light text when the page panel is dark.
  Accepted when: the sample document is dark on screen, while its exported pages are identical to those in light.

## Phase 3: Write code, see pages
Status: todo
Notes: spec/notes/write-code-see-pages.md
Goal: you can open a project, write Typst on the left, see the pages update on the right, and export a PDF

Features:
1. Code editor with Typst colours and line numbers
2. Live pages with scrolling and zoom; the last good page stays visible on an error (depends on: 1)
3. Open, save and automatic saving with recovery after a crash
4. PDF export

Requirements:
- R-017 (W-003): The app MUST open a project folder.
  Accepted when: choosing a folder shows its main Typst file in both panels.
- R-018 (W-003): The app MUST open a single .typ file.
  Accepted when: double-clicking a .typ file in Finder opens it in the app.
- R-019 (W-011): Opening a project MUST NOT change any file.
  Accepted when: all files are identical before and after opening and closing a project made in another Typst editor.
- R-020 (W-001): The page panel MUST follow changes in the code panel.
  Accepted when: typing a word in the code shows it on the page without pressing a button.
- R-021 (W-001): The last good page MUST stay visible when the code contains an error.
  Accepted when: deleting a closing bracket shows an error message while the page stays visible.
- R-022 (W-003): The code panel MUST colour Typst code by meaning.
  Accepted when: headings, functions, strings and comments each have their own colour in the sample document.
- R-023 (W-001): The user MUST be able to zoom the page.
  Accepted when: the page can be shown at 50%, 100% and 200%.
- R-024 (technical): The app MUST save changes automatically.
  Accepted when: after a forced stop, at most the last 5 seconds of typing are missing.
- R-025 (technical): The app MUST NOT overwrite a file that another program changed without asking.
  Accepted when: changing an open file in another program leads to a question before the app saves.
- R-026 (W-011): The app MUST export a PDF that matches the official Typst tool.
  Accepted when: each page of both PDFs gives the same image.

## Phase 4: Type on the page
Status: todo
Notes: spec/notes/type-on-the-page.md
Goal: you can click on the page and type there, and the code changes along

Features:
1. Linking each place on the page to its place in the code. Riskiest part
2. Cursor and selection on the page, and jumping between page and code (depends on: 1)
3. Typing and deleting on the page (depends on: 2)
4. One undo history for both panels (depends on: 3)

Requirements:
- R-027 (W-001): Clicking text on the page MUST place the cursor there.
  Accepted when: in the sample documents, the cursor appears at the clicked letter in 100% of the test clicks on plain text.
- R-028 (W-001): Typing on the page MUST change the Typst code.
  Accepted when: a word typed on the page appears at the matching place in the code.
- R-029 (W-001): Selecting text on the page MUST select the matching code.
  Accepted when: a sentence selected on the page is also marked in the code panel.
- R-030 (W-003): The user MUST be able to jump from the code to the matching place on the page.
  Accepted when: the jump action scrolls the page to the text at the code cursor.
- R-031 (W-011): An edit on the page MUST NOT change code outside the edited part.
  Accepted when: comparing the file before and after an edit shows changes only in the edited part.
- R-032 (W-001): Undo MUST work across both panels in one order.
  Accepted when: after an edit on the page and one in the code, undoing twice restores the original file.
- R-033 (W-001): The app MUST NOT lose typed characters while the page is being updated.
  Accepted when: 200 characters typed at 15 per second all appear in the right order.
- R-034 (technical): Accented letters MUST work on the page.
  Accepted when: typing é, ë and ï with the keyboard's accent keys gives one correct letter each.
- R-035 (W-011): Text that is produced by code MUST NOT be changed by typing on it.
  Accepted when: typing on an automatic page number changes nothing and shows an explanation.

## Phase 5: Format on the page
Status: todo
Goal: a newcomer can write a simple structured text without seeing code

Features:
1. Toolbar and insert menu, with a standard set of elements: headings, bold and italic
2. Paragraphs, lists and block quotes on the page
3. Parts without buttons: clearly marked, with a small code field on the page and a jump to the code
4. Views: page only, code only, or both

Requirements:
- R-036 (W-003): The toolbar MUST offer a standard set of elements when there is no style guide.
  Accepted when: headings, bold, italic, underline, lists and block quotes can be applied from the toolbar.
- R-037 (W-003): Formatting from the toolbar MUST become standard Typst code.
  Accepted when: bold text from the toolbar compiles in the official Typst tool without extra files.
- R-038 (W-003): Special characters typed on the page MUST appear as typed.
  Accepted when: typing #, *, _, $ and @ on the page shows those characters without an error.
- R-039 (W-003): Pressing Enter on the page MUST start a new paragraph.
  Accepted when: the new text appears as a separate paragraph in the page and the code.
- R-040 (W-011): Elements without a button MUST be editable as code from the page.
  Accepted when: clicking an equation opens a small field with its code, and a change there appears on the page.
- R-041 (W-001): The user MUST be able to choose between page only, code only or both.
  Accepted when: each of the three views can be chosen and is remembered after a restart.
- R-042 (W-003): The page-only view MUST NOT require the user to see code for elements in the standard set.
  Accepted when: the test document with all standard elements is made in this view without opening a code field.

## Phase 6: Style guides
Status: todo
Goal: you can start a document with or without a style guide, change it later, and get the CAOS layout

Features:
1. Choosing a style guide or none, copying it into the project, and a notice when a required font is missing
2. CAOS guide: text layout (depends on: 1)
3. Adding, changing or removing the guide of an existing document (depends on: 1)
4. Automatic tests: sample projects covering the whole Typst reference give the same output as the official tool, and no guide gets special treatment (depends on: 2)

Requirements:
- R-043 (W-004): The user MUST be able to choose a style guide for a new document.
  Accepted when: the new document has the chosen guide's layout.
- R-044 (W-012): The user MUST be able to work without a style guide.
  Accepted when: a new document without a guide gives the same pages as plain Typst.
- R-045 (W-004): The app MUST load a style guide from a folder on the computer.
  Accepted when: a guide that is not built in can be chosen and gives its own layout.
- R-046 (W-006): The app MUST copy the chosen guide into the project.
  Accepted when: the project compiles in the official Typst tool on a computer without TypstWriter.
- R-047 (W-006): A style guide MUST NOT contain files that only TypstWriter can read, unless listed as an approved exception.
  Accepted when: a test finds only Typst, CSL, font, image and text files in each built-in guide.
- R-048 (W-005): CAOS MUST load through the same path as every other guide.
  Accepted when: removing CAOS from the app and loading it from a folder gives the same document.
- R-049 (W-005): The app MUST NOT choose CAOS by itself.
  Accepted when: a new document starts with no guide selected.
- R-050 (W-013): The app MUST tell the user when a font required by the guide is missing.
  Accepted when: opening a CAOS document without Times New Roman shows a notice that names the font and says the guide's requirements cannot be met.
- R-051 (W-005): The CAOS guide MUST apply the CAOS text layout.
  Accepted when: the test document has 12-point Times New Roman, 1.5 line spacing, page numbers, bold 12-point section headings and indented paragraphs except the first.
- R-052 (W-019): The user MUST be able to add, change or remove a guide at any time.
  Accepted when: each action works on an existing document and changes margins and fonts to those of the new situation.
- R-053 (W-019): Changing the guide MUST NOT change the user's own text or formatting.
  Accepted when: words that the user made bold are still bold, and the text is identical.
- R-054 (W-019): The app MUST point out elements that only the old guide offers before changing the guide.
  Accepted when: a document with such an element shows a list before the change, with the option to cancel.
- R-055 (W-011): Sample projects covering the whole Typst reference MUST give the same output as the official Typst tool.
  Accepted when: the comparison passes for every sample project in the test run.

## Phase 7: A toolbar that follows the guide
Status: todo
Goal: the toolbar adapts to the loaded guide, and you can make a CAOS title page without code

Features:
1. Guides can grey out buttons, change their default and add their own elements. Riskiest part
2. CAOS guide: title page with word count, and toolbar settings (depends on: 1)

Requirements:
- R-056 (W-005): The CAOS guide MUST offer a title page.
  Accepted when: it shows a title, optional subtitle, author, student number and word count.
- R-057 (W-005): The word count MUST be calculated by the guide in Typst.
  Accepted when: adding ten words raises the number by ten, also in the official Typst tool.
- R-058 (W-017): A guide MUST be able to grey out toolbar buttons.
  Accepted when: a guide that does not allow bold shows a grey bold button with the reason.
- R-059 (W-017): A guide MUST be able to change what a button does by default.
  Accepted when: with a guide that allows only double quotes, the quote button inserts double quotes.
- R-060 (W-017): A guide MUST be able to add its own elements to the toolbar.
  Accepted when: the CAOS title page can be inserted with the CAOS guide and is absent without it.
- R-061 (W-011): A greyed-out button MUST NOT prevent the same result in code.
  Accepted when: bold text written in code still appears bold on the page.
- R-062 (W-017): The standard toolbar MUST return when the guide is removed.
  Accepted when: after removing the guide, all standard buttons work.
- R-129 (W-017): The CAOS guide MUST grey out the buttons for bold and underline.
  Accepted when: both buttons are grey in a CAOS document, while headings are still bold.
- R-130 (W-017): The quote button MUST insert single quotes by default with the CAOS guide.
  Accepted when: a quote inserted in a CAOS document stands between single quotes.

## Phase 8: Citations
Status: todo
Goal: you can cite sources on the page and get a correct CAOS bibliography

Features:
1. Source list: load, add and edit sources
2. CAOS citation style, based on Chicago 17 author-date. Riskiest part
3. Insert and edit citations with page numbers on the page (depends on: 1)

Requirements:
- R-063 (W-005): The app MUST read BibTeX and Hayagriva source files.
  Accepted when: sources from a sample file of each type appear in the source list.
- R-064 (W-007): The user MUST be able to add a source with a form.
  Accepted when: a book entered in the form can be cited and is saved in the project's source file.
- R-065 (W-007): The user MUST be able to insert a citation on the page.
  Accepted when: choosing a source with page 35 shows a citation with that page number.
- R-066 (W-005): Citations with the CAOS guide MUST follow the guide's in-text rules.
  Accepted when: the citation examples on pages 8 to 12 of the guide give the same text, or are listed as an approved deviation.
- R-067 (W-005): The bibliography with the CAOS guide MUST follow the guide's examples.
  Accepted when: the bibliography examples on pages 9 to 12 of the guide give the same text, or are listed as an approved deviation.
- R-068 (W-005): The bibliography MUST NOT contain sources that are not cited.
  Accepted when: a source without a citation is absent from the bibliography.
- R-069 (W-011): Editing one source MUST NOT change other sources in the file.
  Accepted when: comparing the file before and after shows changes only in the edited source.

## Phase 9: Tables and images
Status: todo
Goal: you can insert tables and images as in Word, with captions that follow the style guide

Features:
1. Insert and resize images with a caption
2. Insert tables with a caption
3. Edit cells, rows and columns on the page. Riskiest part (depends on: 2)
4. CAOS rules for captions, numbering and source lines (depends on: 1, 2)

Requirements:
- R-070 (W-007): The user MUST be able to insert an image on the page.
  Accepted when: dragging an image to the page shows it there and copies the file into the project.
- R-071 (W-007): The user MUST be able to resize an image on the page.
  Accepted when: dragging a corner changes the size and keeps the proportions.
- R-072 (W-007): The user MUST be able to insert a table on the page.
  Accepted when: choosing 3 rows and 4 columns gives a table of that size.
- R-073 (W-007): The user MUST be able to edit table cells on the page.
  Accepted when: text typed in a cell appears in that cell in the code.
- R-074 (W-007): The user MUST be able to add or remove rows and columns on the page.
  Accepted when: each of the four actions gives the expected table and keeps the text in the other cells.
- R-075 (W-011): Tables made by code MUST NOT be rewritten by the table editor.
  Accepted when: a table filled by a loop opens as code and its code stays the same.
- R-076 (W-005): Captions with the CAOS guide MUST follow the guide.
  Accepted when: captions stand above tables and below other figures, with separate numbering and a source line under each.

## Phase 10: Footnotes, references and checks
Status: todo
Goal: you can write a complete CAOS essay on the page, and the app points out broken style rules

Features:
1. Insert and edit footnotes on the page
2. Insert cross-references, such as "see Figure 2"
3. CAOS check rules, written in Typst, with an optional report page for other editors
4. Checks panel that jumps to each finding, and a reminder when exporting (depends on: 3)

Requirements:
- R-077 (W-007): The user MUST be able to insert a footnote on the page.
  Accepted when: the footnote number and the text at the bottom of the page appear, and the text can be edited there.
- R-078 (W-007): The user MUST be able to insert a cross-reference on the page.
  Accepted when: a reference to Figure 2 changes to Figure 3 after a figure is added before it.
- R-079 (W-004): Checks MUST be part of the style guide, written in Typst.
  Accepted when: the CAOS checks also give their findings in the official Typst tool.
- R-080 (W-005): The CAOS guide MUST find quotes of 40 or more words that are not block quotes.
  Accepted when: a quote of 40 words gives a finding and one of 39 words does not.
- R-081 (W-005): The CAOS guide MUST find figures and tables that are never referred to.
  Accepted when: removing the last reference to a figure gives a finding.
- R-082 (W-004): The app MUST show the findings in a list with a jump to the place.
  Accepted when: clicking a finding shows the matching place on the page.
- R-083 (W-018): The app MUST remind the user of open findings when exporting.
  Accepted when: exporting a document with a finding shows it, with the option to continue.
- R-084 (W-018): The user MUST be able to turn this reminder off.
  Accepted when: after "Don't remind me again", exporting the same project shows no reminder, and the project files are unchanged.
- R-085 (W-004): Findings MUST NOT block exporting.
  Accepted when: a document with findings can be exported.
- R-086 (W-006): A guide SHOULD be able to print its findings as a page in other Typst editors.
  Accepted when: turning on the report in the document adds a page with findings in the official Typst tool.

## Phase 11: Power-user tools
Status: todo
Goal: an experienced Typst user can work quickly in the code panel

Features:
1. Autocomplete and explanations while typing
2. Error messages in the code, with a jump to the cause
3. Search and replace, and keyboard shortcuts for all actions

Requirements:
- R-087 (W-003): The code panel MUST suggest Typst functions while typing.
  Accepted when: typing "#ima" suggests "image".
- R-088 (W-003): The code panel MUST explain functions.
  Accepted when: pointing at a function shows its description and parameters.
- R-089 (W-003): Errors MUST be marked at their place in the code.
  Accepted when: an unknown function is underlined, and its message can be read there.
- R-090 (W-003): The user MUST be able to search and replace text.
  Accepted when: replacing a word everywhere changes each occurrence and can be undone in one step.
- R-091 (W-003): Every action MUST be reachable with the keyboard.
  Accepted when: a list in the app shows each action, and each can be run without a mouse.
- R-092 (W-002): Suggestions MUST NOT slow down typing.
  Accepted when: the 16 ms target for typed characters is met while suggestions are being loaded.

## Phase 12: All of Typst
Status: todo
Goal: you can work on projects with several files and online packages, and use every export format Typst has

Features:
1. File list and projects with several Typst files
2. Typst Universe packages, with a question before each new download
3. Export to PNG, SVG, HTML and bundle, with Typst's export options

Requirements:
- R-093 (W-011): The app MUST support projects with several Typst files.
  Accepted when: a document that includes a chapter file shows it, and editing that chapter on the page changes the chapter file.
- R-094 (W-011): The app MUST support packages from Typst Universe.
  Accepted when: a document that uses an online package compiles after the user confirms the download.
- R-095 (technical): The app MUST NOT download a package without confirmation.
  Accepted when: refusing the question results in no download and an explanation in the document's messages.
- R-096 (W-011): Downloaded packages MUST work offline.
  Accepted when: the document compiles again without internet.
- R-097 (W-011): The app MUST export to every format of the included Typst version.
  Accepted when: PNG, SVG, HTML and bundle exports match those of the official tool.
- R-098 (W-011): Export formats that Typst calls experimental SHOULD be marked as such.
  Accepted when: the export window shows the mark for each of these formats.
- R-099 (technical): The app MUST NOT send document text when downloading packages.
  Accepted when: recorded network traffic contains only the package request.

## Phase 13: Version history with git
Status: todo
Goal: you can save versions of a project, go back to an older one, see what changed, and sync with a server such as GitHub

Features:
1. Turning on version history per project and saving versions, in plain words with the git terms beside them
2. View the history and restore a version (depends on: 1)
3. Compare versions in the code, including unsaved changes (depends on: 1)
4. Push and pull with the computer's own git, and linking a new GitHub repo that is private by default. Riskiest part (depends on: 1)

Requirements:
- R-100 (W-015): Version history MUST be off until the user turns it on for a project.
  Accepted when: a new project has no git folder.
- R-101 (W-015): The user MUST be able to save a version with a description.
  Accepted when: the version appears in the history and in another git tool.
- R-102 (W-015): The app MUST recognise a project that already uses git.
  Accepted when: opening such a project shows its existing history.
- R-103 (W-015): The user MUST be able to restore an older version.
  Accepted when: the project files match that version afterwards.
- R-104 (W-015): Restoring MUST NOT lose the current state.
  Accepted when: the state just before restoring is in the history.
- R-105 (W-015): The user MUST be able to compare two versions.
  Accepted when: added and removed text is marked in the code, also for changes not yet saved as a version.
- R-106 (W-015): The user MUST be able to push to and pull from a git server.
  Accepted when: a version pushed from one computer appears on another after pulling.
- R-107 (W-015): A pull that would cause a conflict MUST NOT change the user's files.
  Accepted when: the files are identical before and after, and the app explains what to do.
- R-108 (W-015): The app MUST NOT push or pull by itself.
  Accepted when: recorded network traffic shows a connection only after the user's action.
- R-109 (technical): The app MUST NOT ask for or store git passwords.
  Accepted when: the app has no password field, and its files contain no login data after a push.
- R-110 (W-016): New GitHub repos MUST be private by default.
  Accepted when: the GitHub page opens with private selected.
- R-111 (W-016): The app MUST explain how to change the visibility.
  Accepted when: after linking, the app says the repo is private by default and has a button to its settings page on GitHub.
- R-112 (technical): The app MUST warn before the first push that the document leaves the computer.
  Accepted when: the warning names the server and the author's name and email address, and cancelling sends nothing.

## Phase 14: Style guide builder
Status: todo
Goal: you can make and share your own style guide without code

Features:
1. Form for font, spacing, headings and title page, with a live example
2. Choose a citation style and ready-made checks (depends on: 1)
3. Save a guide as standard Typst files and share it (depends on: 1)

Requirements:
- R-113 (W-010): The user MUST be able to make a style guide without code.
  Accepted when: a guide with its own font, spacing, headings and title page is made using only the form.
- R-114 (W-010): The builder MUST show a live example.
  Accepted when: changing the font changes the example page.
- R-115 (W-010): The user MUST be able to choose a citation style in the builder.
  Accepted when: a document with the new guide shows citations in that style.
- R-116 (W-010): The user MUST be able to choose ready-made checks in the builder.
  Accepted when: a document that breaks a chosen rule gives a finding.
- R-117 (W-017): The user SHOULD be able to set the toolbar in the builder.
  Accepted when: a button turned off in the builder is grey in a document with that guide.
- R-118 (W-006): The builder MUST save guides as standard Typst files.
  Accepted when: a document with the new guide compiles in the official Typst tool.
- R-119 (W-011): The builder MUST NOT rewrite guide code it does not recognise.
  Accepted when: a guide with handwritten code keeps that code after it is changed in the builder.

## Phase 15: Version 1 release
Status: todo
Goal: anyone with a supported Mac can download the app and start without help

Features:
1. Start screen with recent projects and a short introduction, for newcomers and for power users
2. Local error log and a way to report a problem
3. macOS download on GitHub Releases
4. Final check of speed, size, keyboard use and screen reader support

Requirements:
- R-120 (W-003): The app MUST show a start screen with recent projects.
  Accepted when: the last opened project can be opened with one click.
- R-121 (W-003): The introduction MUST have a version for newcomers and one for power users.
  Accepted when: the user can choose either one or skip it.
- R-122 (W-003): A newcomer MUST be able to make a short CAOS essay without help.
  Accepted when: someone who only knows Word does this using only the page and the toolbar.
- R-123 (W-005): The programmer MUST be able to make a complete CAOS essay using only the app.
  Accepted when: the programmer handed in such an essay with a title page, citations, a table and a figure.
- R-124 (technical): The app MUST keep a local error log.
  Accepted when: a simulated error appears in the log, and the log never grows beyond 10 MB.
- R-125 (technical): The log MUST NOT contain document text.
  Accepted when: a test that triggers errors in a document with a unique word does not find that word in the log.
- R-126 (technical): The macOS app MUST be available on GitHub Releases.
  Accepted when: the downloaded app opens on another supported Mac by following the instructions on the page.
- R-127 (technical): The app MUST work with a screen reader.
  Accepted when: VoiceOver reads the name of every button and the text of the document.
- R-128 (W-002): The released app MUST meet all speed and size targets.
  Accepted when: the speed test of phase 2 passes with the released app.
