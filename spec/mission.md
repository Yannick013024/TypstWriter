# Mission

## Why we build this

Word is easy, but gives little control. Typst gives full control, but expects code. Existing editors serve one group or the other. TypstWriter solves three problems at once:

1. **It bridges two worlds.** Newcomers write without code and power users lose nothing, in the same document.
2. **It helps papers meet a style guide.** Layout, citations and checks come from a style guide the user loads.
3. **It is fast, light and local.** No account, no server, no waiting.

## Audience

- **First: the programmer, writing CAOS papers** (Cultural Anthropology and Development Studies, Radboud University). When needs conflict in version 1, this use wins.
- **Newcomers from Word**, who work on the page with a toolbar and never have to see code.
- **Typst power users**, who work in code and expect speed, shortcuts, autocomplete and clear errors.

## Principles

- **Typst is leading.** Everything that is possible in Typst is possible in TypstWriter, without exceptions. Code covers all functionality; the page with its buttons covers a part of it. The app never blocks, removes or rewrites Typst code it does not recognise, and a style guide may grey out buttons, but never limits what is possible in code.
- **One document.** The Typst source is the only truth. Both panels edit that same source.
- **Standard Typst first.** Style guides, including their check rules, are standard Typst code plus a standard CSL citation file. As little code of our own format as possible. An exception is allowed only if Typst cannot do it, the programmer approves it beforehand, and it is listed under "Exceptions to standard Typst" in `tech-stack.md`.
- **No special style guide.** CAOS is built in, but loads through the same path as every other guide. The app contains no CAOS-specific code. Working without a style guide is the default, and then plain Typst defaults apply.
- **Portable from day one.** Every feature is built to work on macOS, Windows and Linux. Code for one system only is kept in one separate place.
- **Same experience everywhere.** Interface elements look and behave the same on every system, following Material 3.
- **Fast and light is a requirement**, measured against the targets below.

## In scope

- Code editor on the left, editing on the real typeset page on the right
- On the page, without code: text, headings, bold, italic, lists, block quotes, tables, images, citations, footnotes and cross-references
- A toolbar and insert menu that follow the loaded style guide, with a standard set when there is no guide
- All other Typst code (such as loops, functions and equations): shown on the page and edited as code, in the left panel or in a small code field on the page
- Loading style guides that provide layout, citations and automatic checks
- The CAOS Quick Style Guide 2019-2020 as a built-in guide
- A builder in the app to make a style guide without code
- Projects that also compile in other Typst editors
- Every export format of the included Typst version: PDF, PNG, SVG, HTML and bundle
- A clear notice when a font that the style guide requires is missing, such as Times New Roman for CAOS
- Packages from Typst Universe, after the user confirms each new download
- Optional version history with git, per project: save versions, view and restore them, compare versions, and push to and pull from a server such as GitHub
- New GitHub repos for documents are private by default; the app explains this and links to the GitHub page where the user can change it
- Interface in English and Dutch
- A released macOS app; code that is built and tested on Windows and Linux as well

## Out of scope

Not in version 1:

- Online collaboration, accounts and cloud sync
- Opening or saving Word files
- Git branches and solving git conflicts in the app; another git tool can do this on the same project
- Released apps for Windows and Linux
- AI features, including turning a PDF into a style guide
- A visual equation editor; equations are fully supported as code
- Showing a guide's general writing advice, such as how to build an argument
- Grammar and style checks that need to understand language

## Speed and size targets

Measured on the programmer's Mac with a 30-page essay:

| What | Target |
|------|--------|
| Start until you can type | at most 1 second |
| Typed character ready to show in the panel where you type (the app's own work, without waiting for the screen) | at most 16 ms |
| Page updated after a change | at most 100 ms |
| Download size | under 100 MB |
| Memory use | under 300 MB |

## Definition of done

- [ ] The programmer wrote and handed in a complete CAOS essay using only TypstWriter, including title page, citations, a table and a figure
- [ ] Someone who only knows Word made a short CAOS essay using only the page and the toolbar, without help
- [ ] The same project compiles unchanged with the official Typst command-line tool and gives the same pages
- [ ] A set of sample projects covering the whole Typst reference opens, can be edited and gives the same output as the official Typst command-line tool
- [ ] A style guide other than CAOS, made with the builder in the app, loads and works the same way
- [ ] All speed and size targets are met
- [ ] The macOS app can be downloaded from GitHub Releases
