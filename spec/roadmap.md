# Roadmap

Statuses: todo, in progress, in review, done

## Phase 1: Foundation
Status: todo
Goal: you type Typst code on the left and see the real page on the right.

Features:
1. Automated test run: GitHub Actions on macOS, Windows and Linux, on every pull request into `developer` and `main`
2. Code editor with `re_editor` behind our own layer: 200-page paper, accents, underlining (depends on: 1)
3. Live page through the official Typst compiler and `flutter_rust_bridge` (depends on: 1)

Requirements:
Added by yannick-take-user-wishes

## Phase 2: Complete editor
Status: todo
Goal: you can use TypstWriter as an ordinary Typst editor for a real document.

Features:
1. Typst colours and underlined errors with a clear message
2. Autocompletion and explanation on hover
3. Material 3 Expressive window with open, save, PDF export, and menus in Dutch and English

Requirements:
Added by yannick-take-user-wishes

## Phase 3: Typing in the page
Status: todo
Goal: you edit your own text directly in the page on the right.

Features:
1. Click in the page and see a typed letter immediately
2. Type, delete, and make text bold or italic in the page (depends on: 1)
3. Safe behaviour at references, maths, quotation marks and generated text (depends on: 1)

Requirements:
Added by yannick-take-user-wishes

## Phase 4: Inserting
Status: todo
Goal: you build a paper with photos, tables and headings without typing Typst code.

Features:
1. Insert photos and tables
2. Buttons for headings, lists and footnotes
3. Warning when a font in the document is missing

Requirements:
Added by yannick-take-user-wishes

## Phase 5: Sources
Status: todo
Goal: you add a source once and cite it with a button, in the right format.

Features:
1. CAOS citation style, tested against every example in the guide
2. Source manager with a form, and import from Zotero/BibTeX
3. Insert a citation with page numbers, and the bibliography, with a button (depends on: 1, 2)

Requirements:
Added by yannick-take-user-wishes

## Phase 6: CAOS paper
Status: todo
Goal: you start a new paper that has the right layout from the first letter.

Features:
1. Word counter that counts like Word, with adjustable parts, a limit and the selection
2. Style guide folder with the CAOS template and fallback font, copied into the paper's folder
3. New paper with a title page: title, name, student number and word count (depends on: 1, 2)

Requirements:
Added by yannick-take-user-wishes

## Phase 7: Style checks
Status: todo
Goal: you see which rules of the style guide your paper violates.

Features:
1. Checks for layout, quotations, figures and references
2. Language checks for Dutch and English
3. Checklist for rules that need judgement, and import of another style guide folder

Requirements:
Added by yannick-take-user-wishes

## Phase 8: Versions
Status: todo
Goal: you go back to an earlier version and keep your paper in sync with GitHub.

Features:
1. Save, view and restore versions
2. GitHub login and sync, without losing work (depends on: 1)

Requirements:
Added by yannick-take-user-wishes

## Phase 9: Convenience
Status: todo
Goal: you find your way in a long paper and see spelling mistakes.

Features:
1. Spelling check in Dutch and English
2. Outline with headings to jump to

Requirements:
Added by yannick-take-user-wishes

## Phase 10: Release
Status: todo
Goal: others can install TypstWriter and make a CAOS paper with it.

Features:
1. Installers for macOS, Windows and Linux, with an update check
2. Speed and display test on a borrowed Windows laptop and Linux computer (depends on: 1)
3. Installation instructions and a trial with someone who only knows Word (depends on: 1)

Requirements:
Added by yannick-take-user-wishes
