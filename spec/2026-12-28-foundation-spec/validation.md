# Validation: Foundation

## How to run the tests

Run these in the project folder. They can run at the same time, except the last one, which opens a window.

| Command | What it checks | Good result |
|---|---|---|
| `tool/test_macos.sh` | All four, on the Mac, and reports the result on the pull request | A green `macOS` check on the pull request |
| `cargo test --manifest-path rust/Cargo.toml` | The Typst part in Rust | Every block ends with `test result: ok` |
| `flutter analyze` | Mistakes in the Dart code that can be seen without running it | `No issues found!` |
| `flutter test` | The editor and page view, with a stand-in for Rust | `All tests passed!` |
| `flutter test integration_test -d macos` | The whole app | `All tests passed!` |

The official Typst program 0.15.1 must be installed, because the pages are compared with it. Without it, those tests fail with a message that says so.

The time limits count on the M3 Mac only. GitHub's computers print their numbers, but do not fail on them.

## Tests

| Requirement | Type | What the test does | If this breaks, the user sees |
|---|---|---|---|
| R-001 | check on purpose | Opens one pull request with a failing test and one without | Nothing directly. Mistakes reach the app unnoticed |
| R-002 | check on purpose | Looks for three separate checks on both pull requests | The app does not start on Windows or Linux |
| R-003 | performance | Types 1,000 letters in the 200-page paper and measures each one | Letters appear late |
| R-004 | unit, and by hand | Replays dead keys in the editor. You type them on a real keyboard | `'e` or `ë"` instead of `é` or `ë` |
| R-005 | unit | Underlines one word, then edits in front of, inside and behind it | The line is under the wrong word |
| R-006 | e2e | Types a sentence in the real app and waits for it in the page | The page does not change |
| R-006 | unit | Gives an old result after a newer one | The page jumps back to older text |
| R-007 | performance | Makes 100 single edits in the 200-page paper and measures until the page is visible | The page lags behind |
| R-008 | performance | Types for 1 minute in the 200-page paper and measures every update | The page stands still while typing |
| R-009 | e2e | Types an unclosed bracket, then closes it | The page disappears at every typing mistake |
| R-009 | unit | Asks for page 150 during an error, when it was not drawn before | An empty page |
| R-010 | approved example | Draws every test paper and compares each pixel with the official program | The PDF looks different from the page in the app |
| R-011 | unit | Reads `Cargo.toml` and `Cargo.lock` | Papers look different in other editors |
| R-012 | unit | Reads `pubspec.lock` and `Cargo.lock` | A slower app that is not native |
| R-013 | security | Lets a paper read a secret file outside its folder in every way of group A | A paper from someone else can show private files |

The checks for R-011, R-012 and R-013 are also broken on purpose once, to see that the tests really fail.

## Supported input

| Feature | Supported input | Where users get it | Example |
|---|---|---|---|
| Code editor | Typed text with accents | Keyboard with the Dutch or U.S. International – PC layout | `één café` |
| Code editor | Pasted text, without its formatting | Word, a website, a PDF | Curly quotes, emoji, Windows line endings |
| Live page | A paper folder, given at the start | An existing Typst project | `main.typ` with photos, `.bib` and other `.typ` files |

Other input:

- A folder that does not exist, or a file that is not readable text (UTF-8), gives a message.
- A Typst package gives an error, without a download.
- A paper that needs files from a higher folder gives an error.

## Difficult cases

"Checked" means that the official Typst program 0.15.1 gave this result on 2026-12-28.

### A. Folder boundary

| Case | Input | Expected result | Source |
|---|---|---|---|
| A1 Link to outside | `link.txt` → `../secret.txt` with `#read("link.txt")`, and a folder link `linkdir` → `..` with `#read("linkdir/secret.txt")` | Error, content not shown | R-013. The official program does read both (checked) |
| A2 Image that loads a file | An SVG with `<image href="linkdir/secret.png"/>`, `"../secret.png"` or `"file:///etc/passwd"` | None of the files is shown | R-013 |
| A3 Every function with a path | `"../secret.x"` in `read`, `csv`, `json`, `yaml`, `toml`, `xml`, `cbor`, `image`, `include`, `import`, `bibliography`, `raw(theme:)`, `pdf.attach` and `plugin` | Error: "would escape the project root" | Checked, except `yaml`, `toml`, `xml` and `cbor`. [Path](https://typst.app/docs/reference/foundations/path/) |
| A4 Looks dangerous, but is fine | `kap/een.typ` with `#image("../ok.png")`, `sub/../ok.png`, `/ok.png`, `foto..1.png`, `foto één (1) #2.png`, and a link to a photo in the same folder | All work | Checked |
| A5 Paper folder opened through a link | `viaLink` → `paper`, with `#image("ok.png")` | Works | Checked |
| A6 Windows paths | `C:/Windows/win.ini`, `C:secret.txt`, `//server/share/x.txt`, `sub\\..\\..\\secret.txt`, `NUL` | Error, no contact with a server, no hang | `typst-syntax` 0.15.1, `path.rs` |
| A7 Package | `#import "@preview/bestaat-niet:9.9.9": x` | Error, no download | R-035 |

### B. Page follows typing

| Case | Input | Expected result | Source |
|---|---|---|---|
| B1 Old result arrives late | A slow edit, then a fast one. Result 1 arrives after result 2 | Result 2 stays. An old error does not replace it either | R-006 |
| B2 Scroll during an error | 200 pages, `#text(red)[abc` without its bracket, then scroll to page 150 | The last correct page 150 | R-009 |
| B3 Never finishes | A compilation that does not return | Typing works, the page stays, message after 10 seconds | Decision |
| B4 Photo added later | `#image("weg.jpg")`, then add `weg.jpg` and type a letter | First an error with the old page, then the photo | R-009 |
| B5 Error or nothing at the start | A paper with only `#`, and an empty paper | A message without a crash, and one blank page | Checked |
| B6 Fewer pages | 3 pages, look at page 3, replace everything by `x` | One page, no crash | R-006 |
| B7 Hours of typing | 100 updates of one paper | The internal file number stays the same, because Typst has at most 65,535 | `typst-syntax` 0.15.1, `path.rs` |
| B8 Deep nesting | 900 fractions inside each other, in a paper with one page setting and in one with a separate title page. Then close the paper | The page or a message, no crash. Needs `rayon` 1.12.0, which Typst already uses | Decision, 2026-12-29 |
| B9 Too many file names | One paper with more than 65,535 different file names | Accepted: Typst works again only after a restart. The typed text stays | Decision, 2026-12-29 |

### C. Same pixels as the official program

| Case | Input | Expected result | Source |
|---|---|---|---|
| C1 Emoji and other scripts | `Hello 👩 漢字 العربية` | The same image on the same computer | Checked |
| C2 Missing font | A font name that does not exist | The page appears in the fallback font | Checked |
| C3 Transparent page | `#set page(width: 20pt, height: 20pt, fill: rgb(255,0,0,50%))` | The same colour as in the PNG: (255, 0, 0, 128) | Checked |
| C4 Uneven page size | 100.3 × 50.3 pt at 144 ppi | 201 × 101 pixels | Checked |
| C5 Different page sizes | One paper with a page of 100 pt wide, a landscape A4 and an A5 | Each page has its own size | Checked |
| C6 Date | `#datetime.today().display()`, with the app open past midnight | The new date after the next edit | `typst-kit` 0.15.1, `datetime.rs` |
| C7 Page too large | `#set page(height: auto)` with `#v(100000pt)` | A message, no crash | Decision |

### D. Editor

| Case | Input | Expected result | Source |
|---|---|---|---|
| D1 Accent with a quote key | U.S. International – PC: `'`+`e`, `"`+`e`, `'`+`c`, `` ` ``+`a` | `é`, `ë`, `ç`, `à`, without an extra quote | R-004 |
| D2 Ordinary apostrophe | `foto's`, `'s avonds`, `don't` | Exactly that | Own judgement |
| D3 Quote key without an accent | U.S. International – PC: `'`+`s`, `"`+space | `'s` and `"`. Nothing lost or doubled | Own judgement |
| D4 Edits around the underlined word | `een fout woord` with `fout` underlined. Type in front of it, press Enter in front of it, type inside it, type behind it, delete it, undo | The line stays on the word, grows only when typing inside it, disappears with it, and returns with undo | R-005 and decision |
| D5 Emoji in front of it | `x 👩‍🎓 café #fout y` with `fout` underlined | Only `fout` is underlined | Own judgement |
| D6 Accent made of two characters | Paste `cafe` + U+0301, press Backspace once | `caf`: the whole letter is removed | Own judgement |
| D7 Unusual line breaks | `een` U+000B `twee` U+2028 `drie` CR LF `vier` LF `#fout`, with `fout` underlined | Only `fout` is underlined | Own judgement |
| D8 Undo per pause | Type `een`, wait more than 1 second, type ` twee`, undo. Then move the cursor and redo | `een` after undo, `een twee` after redo. Moving the cursor alone does not lose redo | Decision, 2026-12-28 |
| D9 Key right after a waiting accent | U.S. International – PC: `"`+Enter, and `"`+Backspace | The quote and a new line. With Backspace the waiting quote disappears and nothing else | Decision, 2026-12-28 |
| D10 Whole words with accents | The cursor behind `één`, also with a loose accent: Option+Backspace, or Option+arrow. On Windows and Linux Ctrl instead of Option | The whole word is removed or jumped over | Decision, 2026-12-28 |
| D11 Font of the editor | `iiii` and `WWWW` | The same width. Menlo on macOS, Consolas on Windows, DejaVu Sans Mono on Linux | Decision, 2026-12-28 |
| D12 Backspace and Delete | Backspace directly after the opening symbol of `()`, `""`, `( )`, `(a)`, `[]`, `{}` and `''`, Backspace in an indent of 4 spaces, and Delete in front of 2 spaces | Both symbols disappear only with `()` and `""`, and only if nothing is between them, not even a space. In every other case one character | Decision, 2026-12-28 |
| D13 Quotes of two texts | `"a""b"` with the cursor between the two middle quotes, Backspace | Only the quote in front of the cursor disappears, because the two do not belong together. Accepted until phase 3: the quotes are counted per line, so a loose `"` earlier in the line, or a text that began on an earlier line, can give one quote too few or too many | Decision, 2026-12-29 |
| D14 Apostrophe in a word | Option+Backspace or Option+arrow behind `foto's`. On Windows and Linux Ctrl | `foto's` is one word | Decision, 2026-12-29 |
| D15 Undo out of sight | Edit line 1 of a long text, scroll down, undo | The text scrolls to the change. The same with redo | Decision, 2026-12-29 |
| D16 Click while an accent waits | U.S. International – PC: `"`, then click in another line and type `x` | The quote stays where it was typed, and `x` appears where the user clicked | Decision, 2026-12-29 |

## Check it yourself

1. Look at the two test pull requests. The one with the failing test has a red check, the other has three green checks: macOS, Windows and Linux.
2. Start the app. You see the sample paper on the left, its page on the right, and a notice that nothing is saved.
3. Type `é`, `ë`, `à` and `ç` with the Dutch layout. Each appears as one letter.
4. Switch to the U.S. International – PC layout and type `'` `e` and `"` `e`. You see `é` and `ë`.
5. Type a sentence. It appears in the page without pressing a button.
6. Type `#text(red)[abc` without closing it. The page stays and an error message appears. Type `]`. The page is updated.
7. Start the app with the 200-page paper. Type for a while in the middle and scroll through the pages. Typing feels immediate and the page keeps up.

## Security

- [ ] Permissions: a paper reads only its own folder, and this is enforced in the Rust part, not in the window
- [ ] Input from outside is checked: a folder that does not exist and a file that is not text give a message
- [ ] No secrets in code, logs or git
- [ ] The test run has read-only rights, and every action from others is pinned to an exact version
- [ ] Personal data: the app stores and sends nothing, and shows no text from the paper in a log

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

### Feature 1: automated test run with a tiny app

Merged on 2026-12-28 as `246428f`, after 4 rounds of independent review. The programmer approved the merge after the reading guide.

**Tests on the spec branch, on the Mac:** `cargo test` 2 passed, `flutter analyze` no issues, `flutter test` 4 passed, integration test 1 passed.

**Trial on GitHub (task 1.5).** All pull requests are closed without merging. The programmer looked at #1 and #2.

| Pull request | Commit | macOS (script) | Windows | Linux |
|---|---|---|---|---|
| #1, no mistakes | `252c0c0` | green | green | green |
| #2, one failing integration test | `5756445` | red | red | red |
| #3, target branch changed to `developer` afterwards | `f1df17d` | green | green | green |
| #4, program file named `TypstWriter` | `7699914` (`17aa608` plus a trial step) | green on `17aa608` | green | green |

**TDD:** 6 test commits, of which 4 failed first. The workflow, the platform folders and `tool/test_macos.sh` are approved exceptions. These tests passed at once, because they guard against a later mistake:

| Requirement | Test | Why it passed at once | How it was checked | Commit |
|-------------|------|---------------------|-------------|-------------|
| R-011 | `no Cargo file replaces a crate` | Guards against a later mistake | Failed on every form of `[patch]`, `[replace]` and `paths` | `167720b` |
| R-011 | `every typst crate comes from crates.io` | Same | Failed on a local path, git, only `typst-kit` from git, and a real patch | `167720b` |
| R-012 | `no web view package in pubspec.lock` | Same | Failed on five real web view packages | `167720b` |
| R-012 | `no web view crate in Cargo.lock` | Same | Failed on `wry`, `tauri` and `cef` | `167720b` |
| R-011 | `no Cargo file replaces a crate`, extended with `source` | Same | Failed on both forms of `[source.crates-io]` | `f1df17d` |

**Review findings:** 5 blocking, all solved and checked by the same reviewer.

- The Mac script could report green for a failing commit after switching branches. It now tests a separate copy.
- The Mac script could delete ignored files in the project if `GIT_WORK_TREE` was set. It now removes such variables, and checks the folder before it deletes.
- The `macOS` check could stay on "pending" when the output went through a pipe (found twice, in two forms).
- A pull request whose target branch changed to `developer` got no run.

Accepted and left as it is:

- A link in the place of `index` inside the `.git` of the script's copy still changes the index of another project. Someone has to put it there by hand.
- Sleep counts towards the 60 minutes of the Mac script.
- The Mac tests the branch itself, GitHub tests it merged with the target branch.

**Deviations:** 117 lines of app code, 156 of configuration, about 225 for the Mac script and 114 of tests, instead of about 170 + 80. `typst-kit`, an official Typst crate, was added for the fonts of Typst. The Mac script has no automated tests.

**Decisions of the programmer:** the program file is called `TypstWriter` on every system. The app information names the Apache License 2.0.

**For yannick-replanning:**

- Set a rule on GitHub that blocks a merge into `developer` without green `macOS`, `Windows` and `Linux` checks. Approved by the programmer. Every change to `developer` then needs a pull request.
- Flutter 3.50 marks its built-in Material library as deprecated, in favour of `material_ui`. `material_3_expressive` already uses that package. Propose it for the tech stack in phase 2.
- The Windows file properties still name `io.github.yannick013024` as the company. Proposal: `Yannick013024`.
- The icon is still Flutter's own.

**Not tested:** the app by hand on Windows or Linux, and release builds there.
