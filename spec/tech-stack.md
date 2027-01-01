# Tech stack

Versions checked on 2026-12-28.

| Topic | Choice | Version | Why | Rejected alternative |
|-------|--------|---------|-----|----------------------|
| Languages the programmer reads | JavaScript/TypeScript, Python, Java | – | Dart and Rust are explained by comparing them with these | – |
| App language and framework | Flutter with Dart | 3.50, 3.14 | Compiled to machine code, no web view, Material 3, and Dart resembles Java and TypeScript | GPUI: all Rust, which the programmer does not read, and very young packages. Tauri and Electron: web view. Qt: C++, and very young Expressive packages. Compose: Java runtime, and small code editor packages |
| Compiler part | Rust with the official `typst` crates, never patched | Rust 1.100, typst 0.15.1 | The only way to use the official compiler directly. Kept as small as possible | `typst.ts` and Tinymist: both replace Typst with a modified version |
| Connection Dart–Rust | `flutter_rust_bridge` with native assets | 2.13.0 | Widely used, supports all three platforms | Its default set-up, Cargokit: needs CocoaPods, which Flutter is phasing out. Plain C functions, as in the first trial: more work by hand |
| Code editor | `re_editor`, behind our own layer, with automatic closing of symbols off | 0.10.0 | Fast at 200 pages, smooth scrolling, tested code | `code_forge` 12.4.1 is the fallback: more built in, but slower scrolling, hardly any tests and 12 major versions in a year |
| Design | `material_3_expressive` with `material_ui`, behind our own layer. `dynamic_color` reads the accent colour of the computer | 1.2.5, 1.14.0, 2.1.0 | Has the Expressive components on all three platforms, and already uses the other two | `material_ui` alone, which is the fallback. The Material library inside Flutter: deprecated |
| Page display | The Rust part renders pages to images with `typst-render` | 0.15.1 | Exactly the output of Typst | PDF viewer: slower and no link to the source |
| Dark page | The Rust part inverts text, lines, shapes and background in the compiled page before rendering, on a black page. SVG and PDF pictures, and logos (PNG, GIF and WebP that are at least two thirds transparent), are inverted too. An SVG or PDF with a photo inside, and another picture with transparency, keeps its colours, on a white background. Photos (all other pixel images) are left alone | – | Typst keeps photos separate from text and shapes, so the compiler stays unaltered | Inverting the whole image: also inverts photos. Changing colours in the paper: alters the PDF |
| Undo | Our own small undo history, also for edits made in the page | – | Every edit in the page is an edit of the source | The history of `re_editor`: loses typed-over text and can freeze the app. A history per side: undoes in the wrong order |
| Crash recovery | A recovery file per open paper, in the app's own data folder | – | Stays out of the paper's folder and git | Saving over the paper automatically: overwrites without asking |
| Backend and API | Not needed | – | Everything runs on the user's computer | – |
| Database and migrations | Not needed | – | Papers are `.typ` files, sources are `.bib` files, settings are a local file | SQLite: makes papers less portable |
| Login and permissions | No accounts in TypstWriter | – | Only GitHub sync asks for a login, at GitHub | – |
| Sources and citations | `.bib` files, with a citation style built into Typst (about 90) or an imported CSL file | CSL | Works in the unaltered Typst and other editors. The official CSL collection has 2,874 full styles, checked on 2026-12-30 | Our own list of styles: never complete |
| Chicago-anthropology citation style | An adapted copy of the official Chicago 17 author-date style file | CSL, CC BY-SA 3.0 | Keep the licence and the names of its makers | Typst's built-in Chicago style: leaves out the place of publication and the "———" |
| Style guide format | A folder with one Typst file, plus a citation style file and a font if needed. The settings are at the top of the Typst file, and the window is built from them with the official `typst-syntax` | own format | Anyone can make one without changing the app, in the window or in any Typst editor | Rules inside the app. A separate rules file: two places to edit, and other Typst editors cannot use it |
| Portability of papers | The style guide file, citation style and fallback font are copied into the paper's folder | – | Other editors can compile that folder on its own | A private Typst package: not available elsewhere |
| Chicago-anthropology font | Times New Roman if installed, otherwise Liberation Serif, with a warning | 2.1.5, OFL 1.1 | Free to distribute, and made to match the letter widths of Times New Roman | Shipping Times New Roman: not allowed |
| Spelling | `spellbook` with `dictionary-nl` and `dictionary-en` | 0.4.2, 2.0.0, 4.0.0 | Offline and free. MPL 2.0 for `spellbook` fits, as long as changes to its own files stay public | Online service: sends student text away |
| Git | `git2` in the Rust part | 0.22.0 | Works without git installed | Calling the git program: missing on many computers |
| External integrations | GitHub or another git remote, Typst packages, update check. All only when the user asks or agrees | – | The app works fully offline without them | – |
| Hosting and deployment | GitHub Releases, unsigned for now, with installation instructions | – | Costs nothing. Decide on paid signing before the first public release | App stores and signing: cost money |
| Secrets and configuration | GitHub device login, which needs no secret in the app. Tokens in the system's password store with `flutter_secure_storage` | 11.2.0 | No secret in the code or in a file | Token in the settings file |
| Personal data (GDPR) | Everything stays local, no telemetry. The user decides what is synced | – | Papers can contain student numbers and interviews | Crash reports to a service |
| Tests | `cargo test` (Rust), `flutter test` (unit and screens), `integration_test` (whole tasks). Expected pages are compared with the official Typst program | comes with Rust and Flutter | Standard tools of both languages | `patrol`: no Windows or Linux |
| Automated test run | GitHub Actions on Windows and Linux, and `tool/test_macos.sh` on the programmer's Mac: `cargo test`, `flutter analyze`, `flutter test`, `flutter test integration_test`. No services needed | – | Free for a public repo | GitHub's Macs: long waiting times. Own Mac as a GitHub runner: unsafe for a public repo |
| Logging and errors | A local log file without text from the paper. Clear messages in the app | – | Fits the privacy choice | Sentry or similar |
| Load and budget | One user per app, papers up to 200 pages, €0 a year | – | No servers | – |
| Licence | Apache 2.0 | – | Same as Typst. No GPL code may be copied, such as from Katvan | GPL 3.0 |

The original guide (PDF) is not ours to distribute and stays out of the repo.

## Components

```mermaid
flowchart LR
  user([User])
  subgraph app[TypstWriter on the user's computer]
    subgraph dart[Flutter app - Dart]
      ui[Window: Material 3 Expressive layer]
      editor[Editor layer: re_editor]
      page[Page view: click and type]
      checks[Style checks and word counter]
      sources[Source manager]
    end
    bridge{{flutter_rust_bridge}}
    subgraph rust[Rust part]
      typst[Official Typst: compile, render, positions, autocompletion]
      spell[Spelling: spellbook]
      git[Versions: git2]
    end
  end
  subgraph disk[Files on disk]
    paper[Paper folder: .typ, .bib, photos, style guide copy, font]
    guides[Style guide folders]
    store[(System password store)]
  end
  github[(GitHub or other git remote)]
  packages[(Typst packages)]

  user --> ui
  ui --> editor & page & sources
  editor -- text change --> bridge
  page -- click or letter --> bridge
  bridge --> typst & spell & git
  typst -- page image, errors, positions --> bridge
  bridge --> page & editor & checks
  sources --> paper
  guides -- copied into --> paper
  paper <--> typst
  git <--> paper
  git <-- only when the user syncs --> github
  store --> git
  typst <-- only when a paper uses one --> packages
```

## Feasibility

All checks were done on 2026-12-28. "Trial" means a throwaway test on an M3 Mac with a paper of 203 pages, 64,800 words, 160 equations, 640 footnotes and 40 photo figures.

| Critical capability | Chosen solution | Verdict | Source, checked on | Rejected candidates and their verdict |
|---------------------|-----------------|---------|--------------------|---------------------------------------|
| Native, no web view | Flutter | built in | [Flutter platforms](https://docs.flutter.dev/reference/supported-platforms), 2026-12-28 | Tauri, Electron: not possible without a web view |
| Material 3 Expressive | `material_3_expressive` | package: 1.2.5, 2026-12-14, MIT, all three platforms. Young | [pub.dev](https://pub.dev/packages/material_3_expressive) and trial, 2026-12-28 | Compose: built in. GPUI: package, "pre-release". Qt: package, 0 to 3 stars |
| Official compiler | `typst` crates with `flutter_rust_bridge` | package: 0.15.1, 2026-07-17, Apache 2.0; bridge 2.13.0, 2026-08-23, MIT | [crates.io](https://crates.io/crates/typst), [bridge](https://github.com/fzyzcjy/flutter_rust_bridge), 2026-12-28 | `typst.ts`, Tinymist: modified Typst |
| Code editor with autocompletion | `re_editor` with suggestions from `typst-ide` | package: 0.10.0, 2026-07-01, MIT. Build ourselves: Typst colours, underlining, hover (medium) | [re_editor](https://github.com/reqable/re-editor) and trial, 2026-12-28 | `code_forge`: package, fallback. GPUI: package |
| Typing in the page | Our own code on `jump_from_click` and `jump_from_cursor` from `typst-ide` | build ourselves: large | [jump.rs](https://github.com/typst/typst/blob/v0.15.1/crates/typst-ide/src/jump.rs) and trial, 2026-12-28 | No editor with this was found. Same verdict for every candidate |
| Speed at 200 pages | Compile and render outside the interface | Mac: met in the trial. Other laptops: unknown | Trial, 2026-12-28. 95% of cases: editor 18 ms, page 214 ms, page during continuous typing 428 ms | GPUI: also met in the trial |
| Chicago-anthropology citations | Adapted Chicago 17 style file | build ourselves: small ("ibid." and Dutch abbreviations) | [Style file](https://github.com/citation-style-language/styles/blob/master/chicago-author-date-17th-edition.csl), tested with Typst 0.15.1, 2026-12-28 | Built-in Chicago style: does not match the guide |
| Style checks | Our own checks, switched on by the settings in the style guide file | build ourselves: medium | No package found that does this for Typst | – |
| Word count like Word | Our own counter on the text of the compiled paper | build ourselves: small to medium | Must be compared with Word itself | – |
| Git versions and sync | `git2` | package: 0.22.0, 2026-12-20, MIT or Apache 2.0, all three platforms | [crates.io](https://crates.io/crates/git2), 2026-12-28 | `libgit2dart`: last release 2023 |
| macOS, Windows, Linux | Flutter | built in. Our combination passes the automated tests on all three. Not yet tried by hand on Windows or Linux | [Flutter platforms](https://docs.flutter.dev/reference/supported-platforms), 2026-12-28 | – |

## To be proven

| Choice | What could fail | How we measure it | If it fails | Proven in |
|--------|-----------------|-------------------|-------------|-----------|
| `re_editor` | Slow at 200 pages, wrong accents, no underlining possible, or unmaintained | Generated 200-page paper: 95% of letters within 50 ms. `é`, `ë`, `à` and `ç` through dead keys on a real keyboard with the Dutch layout, and also as `'`+`e` and `"`+`e` with the U.S. International – PC layout. Underline one word | Switch to `code_forge` behind the same layer | Phase 1, feature 2. Proven on 2026-12-30 |
| `flutter_rust_bridge` with the official Typst | Does not build or is too slow on one of the platforms. Works on the Mac in a trial with the bridge, 2026-12-28 | Builds and compiles a paper on Windows and Linux in GitHub Actions, and on the programmer's Mac. On the M3 Mac, the page follows within 300 ms, and within 500 ms during continuous typing | Plain C functions, as in the first trial | Phase 1, feature 1 (building) and feature 4 (speed). Proven on 2026-12-30 |
| `material_3_expressive` | Missing or broken components, or no longer maintained | The window with toolbar, menus, dialogs and dark theme works with it on all three platforms | `material_ui` alone, behind the same layer | Phase 2, feature 1 |
| Dark page | Coloured cells, maths or drawings become unreadable | Test paper with coloured cells, maths, drawings and photos: text has a contrast of at least 4.5:1 and photos are unchanged | The page stays light in dark mode | Phase 2, feature 2 |
| Typing in the page: showing the letter immediately | The temporary letter jumps or stands in the wrong place when Typst's result arrives | Letter visible within 50 ms. 100 varied places without a visible wrong position. Judged by the programmer | Stop and decide: accept the delay, or only toolbar edits in the page | Phase 5, feature 1 |
| Typing in the page: special places | A letter breaks a reference or formula. In the trial, 5 of 26 places after a reference and 4 of 12 in maths went right | 100 clicks on references, maths, quotation marks and generated text: never a broken paper | Clicking there only jumps to the editor on the left | Phase 5, feature 3 |
| Style guide window built from the settings in a Typst file | The window cannot read a setting, or damages the file when it changes one | Two test guides: every setting is visible, and a change in the window changes only that value in the file | The window only shows the settings, and you edit them in the file | Phase 8, feature 2 |
| Adapted Chicago 17 style file | "Ibid." or Dutch terms cannot be expressed in the way the guide wants | Every example in the Chicago-anthropology guide gives the same reference and bibliography entry | Stop and decide per rule: checklist instead of automatic | Phase 9, feature 2 |
| Counting like Word | Word treats hyphens, numbers, footnotes or formulas differently | Fixed set of texts, counted once in Microsoft Word by the programmer | Stop and decide: document the differences | Phase 9, feature 1 |
| Style checks for language | Too many wrong warnings, for example on the passive voice | Test texts with and without violations, in Dutch and English | Move the rule to the checklist | Phase 10, features 1 and 2 |
| GitHub login and sync without git knowledge | Two computers change the same paper | Sync from two folders with conflicting changes: nothing is lost | Keep both versions as separate files and let the user choose | Phase 11, feature 2 |
| Windows, Linux and an ordinary laptop | Slow, or display and typing problems. The programmer only has a Mac | All limits of the definition of done on a borrowed Windows laptop and Linux computer. From phase 1 on, GitHub's computers report the speed as an indication | Stop and decide: solve it, or change the limit or platform with approval | Phase 13, feature 2 |
| Unsigned installation | Word users stop at the security warning | Someone installs the app with only the instructions | Pay for signing | Phase 13, feature 3 |
