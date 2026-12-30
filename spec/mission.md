# Mission

## Why we build this

- Students can write a correct paper without first learning Typst or VS Code.
- The style rules of a department are applied and checked by the app, so students do not have to think about spacing, layout and references.
- It is a fast, native and offline desktop app, without a browser, an account or a cloud.
- It is also a project to learn from.

## Audience

- Students who know Word but not Typst. They study at any department that has a style guide.
- People who already use Typst and expect the usual features of a Typst editor.

## In scope

- An editor on the left and the exact page on the right, on macOS, Windows and Linux.
- Typing and deleting your own text in the page, bold and italic, and inserting tables and photos. Every edit becomes ordinary Typst code. One undo history covers the page and the editor. Clicking generated text jumps to the source that makes it.
- Style guides that anyone can make, import and share as a folder. A style guide is one Typst file with its settings at the top. Word users change them in a small window, Typst users in the file. A new setting in the file appears in the window. The app has no built-in rules of one department. Chicago-anthropology is the first guide.
- Layout and citations are applied automatically, a violated rule is named with its place in the guide, without an explanation, and rules that need judgement appear as a checklist.
- A start screen with new, open and recent papers, style guides and settings.
- A source manager with a form, import from Zotero/BibTeX, and a button to insert a citation. The citation style comes from a list, or is imported as a CSL file.
- A word counter that counts like Microsoft Word, with adjustable parts, a limit and a count of the selection.
- Ordinary local files, recovery of unsaved text after a crash, plus saved versions with git and optional sync with a remote such as GitHub.
- The common features of Typst editors: colours, autocompletion, clear errors, hover, outline and PDF export.
- Light and dark mode for the window, the editor and the page. A dark page only changes the screen: photos, the PDF and the Typst code stay the same, and one button shows the real colours.
- Dutch and English, for the menus and for the language checks. Offline spelling check in both languages.

## Out of scope

- Real-time collaboration
- Word import and export (.docx)
- Our own cloud storage and user accounts
- AI writing help
- Phones, tablets and a web version
- Git branches, merging and resolving conflicts by hand, as in a full git client
- Changing the Typst compiler

## Definition of done

- [ ] **Portable:** every document made with TypstWriter, including papers with the Chicago-anthropology style guide, compiles with the official, unaltered Typst program without TypstWriter installed. With the same Typst version and fonts, the pages are identical. The app warns when a font used in the document is missing.
- [ ] **Easy for Word users:** someone who knows Word but not Typst can make a paper with the Chicago-anthropology style guide, with a title page, headings, a photo, a table, a citation and a bibliography, and export it to PDF. They do this within 45 minutes, without help and without typing Typst code.
- [ ] **Editing in the page:** in the output on the right, a user can type and delete their own text, make it bold or italic, and insert a table or photo. Each edit appears on the left as ordinary Typst code. One undo history covers both sides.
- [ ] **Style guide:** a new paper with the Chicago-anthropology style guide automatically meets all layout and citation rules in the guide. In a test paper with one violation of every checkable rule, the app names each violated rule and its place in the guide. A second style guide can be added as a folder without changing the app. Someone can change every rule of the Chicago-anthropology guide without typing Typst code, and the guide works in the official Typst program.
- [ ] **Word count:** for a fixed set of test texts, the app gives the same number as Microsoft Word. The user can include or exclude parts, set a limit and count a selection.
- [ ] **Saving:** documents are ordinary local files. After a crash, at most the last 5 seconds of typing are lost. The user can also save a version, view and restore older versions, and sync with a git remote such as GitHub.
- [ ] **Fast on every platform:** the app installs on macOS, Windows and Linux, with menus in Dutch and English. In a 200-page paper with photos and maths, typed text appears in the editor within 50 ms. After a single edit, it appears in the output within 300 ms on the M3 Mac and 500 ms on an ordinary laptop. During continuous typing, those limits are 500 ms and 1 second. All limits hold in at least 95% of cases.
