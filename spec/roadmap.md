# Roadmap

Statuses: todo, in progress, in review, done

## Phase 1: Foundation
Status: todo
Goal: the app opens with two panels and shows a real Typst page, and we know whether it is fast enough

Features:
1. Automated test run, on an empty Flutter and Rust project
2. App window with two resizable panels, Material 3 in light and dark, English and Dutch (depends on: 1)
3. Typst compiler inside the app, showing a sample document as pages (depends on: 1)
4. Speed test with a 30-page essay, including the code editor package. Riskiest part (depends on: 2, 3)

Requirements:
Added by yannick-take-user-wishes

## Phase 2: Write code, see pages
Status: todo
Goal: you can open a project, write Typst on the left, see the pages update on the right, and export a PDF

Features:
1. Code editor with Typst colours and line numbers
2. Live pages with scrolling and zoom; the last good page stays visible on an error (depends on: 1)
3. Open, save and automatic saving with recovery after a crash
4. PDF export

Requirements:
Added by yannick-take-user-wishes

## Phase 3: Type on the page
Status: todo
Goal: you can click on the page and type there, and the code changes along

Features:
1. Linking each place on the page to its place in the code. Riskiest part
2. Cursor and selection on the page, and jumping between page and code (depends on: 1)
3. Typing and deleting on the page (depends on: 2)
4. One undo history for both panels (depends on: 3)

Requirements:
Added by yannick-take-user-wishes

## Phase 4: Format on the page
Status: todo
Goal: a newcomer can write a simple structured text without seeing code

Features:
1. Toolbar and insert menu, with a standard set of elements: headings, bold and italic
2. Paragraphs, lists and block quotes on the page
3. Parts without buttons: clearly marked, with a small code field on the page and a jump to the code
4. Views: page only, code only, or both

Requirements:
Added by yannick-take-user-wishes

## Phase 5: Style guides
Status: todo
Goal: you can start a document with a style guide, and it gets the CAOS layout

Features:
1. Choosing a style guide or none, copying it into the project, and a notice when a required font is missing
2. CAOS guide: layout and title page with word count (depends on: 1)
3. Toolbar and insert menu follow the guide, with the standard set when there is no guide (depends on: 1)
4. Automatic tests: sample projects covering the whole Typst reference give the same output as the official tool, and no guide gets special treatment (depends on: 2)

Requirements:
Added by yannick-take-user-wishes

## Phase 6: Citations
Status: todo
Goal: you can cite sources on the page and get a correct CAOS bibliography

Features:
1. Source list: load, add and edit sources
2. CAOS citation style, based on Chicago 17 author-date. Riskiest part
3. Insert and edit citations with page numbers on the page (depends on: 1)

Requirements:
Added by yannick-take-user-wishes

## Phase 7: Tables and images
Status: todo
Goal: you can insert tables and images as in Word, with captions that follow the style guide

Features:
1. Insert and resize images with a caption
2. Insert tables with a caption
3. Edit cells, rows and columns on the page. Riskiest part (depends on: 2)
4. CAOS rules for captions, numbering and source lines (depends on: 1, 2)

Requirements:
Added by yannick-take-user-wishes

## Phase 8: Footnotes, references and checks
Status: todo
Goal: you can write a complete CAOS essay on the page, and the app points out broken style rules

Features:
1. Insert and edit footnotes on the page
2. Insert cross-references, such as "see Figure 2"
3. CAOS check rules, written in Typst, with an optional report page for other editors
4. Checks panel that jumps to each finding (depends on: 3)

Requirements:
Added by yannick-take-user-wishes

## Phase 9: Power-user tools
Status: todo
Goal: an experienced Typst user can work quickly in the code panel

Features:
1. Autocomplete and explanations while typing
2. Error messages in the code, with a jump to the cause
3. Search and replace, and keyboard shortcuts for all actions

Requirements:
Added by yannick-take-user-wishes

## Phase 10: All of Typst
Status: todo
Goal: you can work on projects with several files and online packages, and use every export format Typst has

Features:
1. File list and projects with several Typst files
2. Typst Universe packages, with a question before each new download
3. Export to PNG, SVG, HTML and bundle, with Typst's export options

Requirements:
Added by yannick-take-user-wishes

## Phase 11: Version history with git
Status: todo
Goal: you can save versions of a project, go back to an older one, see what changed, and sync with a server such as GitHub

Features:
1. Turning on version history per project and saving versions, in plain words with the git terms beside them
2. View the history and restore a version (depends on: 1)
3. Compare versions in the code, including unsaved changes (depends on: 1)
4. Push and pull with the computer's own git, and linking a new GitHub repo that is private by default. Riskiest part (depends on: 1)

Requirements:
Added by yannick-take-user-wishes

## Phase 12: Style guide builder
Status: todo
Goal: you can make and share your own style guide without code

Features:
1. Form for font, spacing, headings and title page, with a live example
2. Choose a citation style and ready-made checks (depends on: 1)
3. Save a guide as standard Typst files and share it (depends on: 1)

Requirements:
Added by yannick-take-user-wishes

## Phase 13: Version 1 release
Status: todo
Goal: anyone with a supported Mac can download the app and start without help

Features:
1. Start screen with recent projects and a short introduction, for newcomers and for power users
2. Local error log and a way to report a problem
3. macOS download on GitHub Releases
4. Final check of speed, size, keyboard use and screen reader support

Requirements:
Added by yannick-take-user-wishes
