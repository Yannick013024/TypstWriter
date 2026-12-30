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
| D4 Edits around the underlined word | `een fout woord` with `fout` underlined. Type in front of it, press Enter in front of it, type inside it, type behind it, delete it, undo | The line stays on the word, grows only when typing inside it, and disappears with it. After undo, moving a line, Ctrl+T, Tab or an edit between equal letters it may be missing or slightly off, because from phase 3 on Typst gives the places again after every edit. It never causes a crash or changes the text | R-005 and decision, changed on 2026-12-29 |
| D5 Emoji in front of it | `x 👩‍🎓 café #fout y` with `fout` underlined | Only `fout` is underlined | Own judgement |
| D6 Accent made of two characters | Paste `cafe` + U+0301, press Backspace once | `caf`: the whole letter is removed | Own judgement |
| D7 Unusual line breaks | `een` U+000B `twee` U+2028 `drie` CR LF `vier` LF `#fout`, with `fout` underlined | Only `fout` is underlined | Own judgement |
| D8 Undo per pause | Type `een`, wait more than 1 second, type ` twee`, undo. Then move the cursor and redo | `een` after undo, `een twee` after redo. Moving the cursor alone does not lose redo. Letters typed, or deleted, without a pause are one step. Typing over a selection, typing at another place and every other edit start a new step, so undo can bring back every text that was replaced. Undo with nothing left to undo changes nothing, not even the cursor | Decision, 2026-12-28, made more precise on 2026-12-29 |
| D9 Key right after a waiting accent | U.S. International – PC: `"`+Enter, and `"`+Backspace | The quote and a new line. With Backspace the waiting quote disappears and nothing else | Decision, 2026-12-28 |
| D10 Whole words with accents | The cursor behind `één`, also with a loose accent: Option+Backspace, or Option+arrow. On Windows and Linux Ctrl instead of Option | The whole word is removed or jumped over | Decision, 2026-12-28 |
| D11 Font of the editor | `iiii` and `WWWW` | The same width. Menlo on macOS, Consolas on Windows, DejaVu Sans Mono on Linux | Decision, 2026-12-28 |
| D12 Backspace and Delete | Backspace directly after the opening symbol of `()`, `""`, `( )`, `(a)`, `[]`, `{}` and `''`, Backspace in an indent of 4 spaces, and Delete in front of 2 spaces | The rules of `re_editor`: both symbols disappear with `()`, `""`, `[]`, `{}`, `''` and ` `` `, if nothing is between them, not even a space. Backspace in the indent removes 2 spaces, and Delete removes 2 spaces if the number of spaces behind the cursor is even. In every other case one character | Decision, changed on 2026-12-29 |
| D13 Quotes of two texts | `"a""b"` with the cursor between the two middle quotes, Backspace | Both quotes disappear, as `re_editor` does. Accepted until phase 3 | Decision, changed on 2026-12-29 |
| D14 Apostrophe in a word | Option+Backspace or Option+arrow behind `foto's`. On Windows and Linux Ctrl | `foto's` is one word | Decision, 2026-12-29 |
| D15 Undo out of sight | Edit line 1 of a long text, scroll down or click far away, undo | The text scrolls to the change, and the cursor stands there. The same with redo | Decision, 2026-12-29 |
| D16 Click while an accent waits | U.S. International – PC: `"`, then click in another line and type `x` | The quote stays where it was typed, and `x` appears where the user clicked | Decision, 2026-12-29 |
| D17 A waiting `^` that gets no letter | U.S. International – PC: Shift+6 and then `2`, `(`, Enter or a click | `^2`, `^(` and so on, with the ordinary sign that Typst knows, not the look-alike `ˆ` that macOS sends. `ê` stays a letter. Pasted or opened text does not change. Only on macOS: other systems have not shown this look-alike | Found by the programmer in task 4.6. Decision, 2026-12-29 |
| D18 A waiting `~` that gets no letter | U.S. International – PC: Shift+\` and then `x` | `~x`, by the same rule as D17, and also only on macOS. `ñ` and `ã` stay letters | Decision, 2026-12-29 |

## Check it yourself

1. Look at the two test pull requests. The one with the failing test has a red check, the other has three green checks: macOS, Windows and Linux.
2. Start the app. You see the sample paper on the left, its page on the right, and a notice that nothing is saved.
3. Type `é`, `ë`, `à` and `ç` with the Dutch layout. Each appears as one letter.
4. Switch to the U.S. International – PC layout and type `'` `e` and `"` `e`. You see `é` and `ë`.
5. Type a sentence. It appears in the page without pressing a button.
6. Type `#text(red)[abc` without closing it. The page stays and an error message appears. Type `]`. The page is updated.
7. Start the app with the 200-page paper. Type for a while in the middle and scroll through the pages. Typing feels immediate and the page keeps up. Switch to another program and back a few times, and type again right away.
8. Type a few words, wait 2 seconds, and type a few more. Undo removes only the last ones, and redo brings them back.

## Security

- [x] Permissions: a paper reads only its own folder, and this is enforced in the Rust part, not in the window
- [x] Input from outside is checked: a folder that does not exist and a file that is not text give a message
- [x] No secrets in code, logs or git
- [x] The test run has read-only rights, and every action from others is pinned to an exact version
- [x] Personal data: the app stores and sends nothing, and shows no text from the paper in a log

## Ready to merge when

- [x] Every MUST and MUST NOT has a passing test
- [x] Every SHOULD and SHOULD NOT is met, or the deviation is explained
- [ ] The full test suite passes
- [ ] The automated test run on the pull request is green
- [x] The review has no blocking findings
- [x] The programmer reviewed each feature before it was merged into the spec branch
- [x] The programmer did the manual checks

## Results

Filled in by yannick-implementation

**Manual checks:** all 8 passed. Checked by the programmer on 2026-12-30 at `6763ad2` (release build on the Mac). The app code did not change after that commit.

**Merge into `developer`:** on 2026-12-30 as `5c24383`, approved by the programmer. On the last commit, `578a337`:

- Windows and Linux were green.
- macOS was red on one test, about the size of the window. The programmer had put the app in half of the screen, and macOS gives it that place again at the next start (855 x 1041). The test expects 1280 x 720. The app is right and the test is not, so the programmer approved the merge without another run. That is why two conditions above are not ticked.
- All other macOS tests passed, with the speed: 17.6 ms for R-003, 164 ms for R-007 and 168 ms for R-008.
- On `developer` after the merge: `cargo test` 65 passed, `flutter analyze` no issues, `flutter test` 561 passed.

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

### Feature 2: Code editor

Merged on 2026-12-29 as `045201a`, after 4 rounds with two independent reviewers. The programmer tried the demo and approved the code after the reading guide.

**Tests on the spec branch, on the Mac:** `cargo test` 65 passed, `flutter analyze` no issues, `flutter test` 301 passed, integration tests 3 passed. GitHub: `1c5588c` green on Windows and Linux (draft pull request #6, never merged).

**R-003, typing speed (task 2.4):** 95% of 1,000 letters within 17.7 ms on the merged code, median 10.8, slowest 34.0. An earlier run on the same app code gave 18.8 ms, which the programmer accepted as the official result. The Mac was in use both times, which differs from the plan. With a locked screen the test gives more than 200 ms, because macOS then draws less often: such a run does not count. GitHub, only for information: Windows 23.9 ms, Linux 52.1 ms (between 47 and 74 ms in earlier runs).

**R-004, accents (task 2.5):** the programmer typed them on a real keyboard with both layouts on `321b581`: they work.

**TDD:** 76 test commits, of which 55 failed first and 21 passed at once. Some of the 55 also hold tests that passed at once; those are in the table too. Three more test commits are upkeep: `bc53b0f`, `2919330` and `bc397ab`.

| Requirement | Test | Why it passed at once | How it was checked | Commit |
|---|---|---|---|---|
| R-004 | D1 (7 accents), D2, D3 (3 cases) | Automatic closing was already off | Closing on: all fail except `´` and `¨`. Waiting accent forgotten: all of D1 and D3 fail | `04c3b83` |
| R-005 | D4: Enter in front of and inside the word, Backspace joins lines, accents at the edges and inside, deleting the word | The general rule covers them | Line break not counted, edges included, never moves, deletions not shifted: each test failed on at least one | `9eb9040` |
| R-005 | Undo and redo of a partly deleted word, undo to before the underline | Each text remembered its underlines | No memory: the first fails. Underline gone when the text gets shorter: both fail | `432b8ee` |
| R-004, R-005 | D5, D6 Backspace, D7 (2 cases) | Offsets are in UTF-16 units, and `re_editor` deletes whole letters | Never moves, Backspace removes one unit, line break not counted | `dc9aa0c` |
| R-005 | The underline is on the screen (pixels) | Other tests already proved the drawing | Underline style removed | `1974f4b` |
| R-005 | Emoji in an earlier line | Same as D5 | Counting letters instead of units: only this test fails | `cf2f406` |
| R-003 | Same command, same paper | Fixed starting number | Random start | `d92e252` |
| R-003 | 1,000 letters | The editor was fast enough | Letter not drawn: fails. 45 ms extra per letter: fails with 51.6 ms | `f68f583` |
| – | Only `lib/editor` uses the editor package | Guards against a later mistake | Import added to `main.dart` | `0b62ddd` |
| D8 | Every other edit is one step; typing drops redo; redo puts the cursor behind the change | Came with the step list | 4 planted mistakes, all caught | `fb84e99` |
| D8 | A pause of 0.9 seconds does not split a step | Came with the step list | Pause of 0.5 seconds: caught | `dde2582` |
| D9 | 7 accents with Backspace and Enter; 10 other keys | The solution works for every key | Only quotes count, only Enter repeats: both caught | `d3dceae` |
| D10 | Across lines, past emoji, double click | Same rule; double click is `re_editor`'s own | 3 planted mistakes, all caught | `e831a4e` |
| D10 | Ctrl+Backspace and Ctrl+Delete | Already bound to words | Binding removed: caught | in `34ccb34` |
| D12 | `()`, `""`, `( )`, `(a)`, `" "`, `(` + line break | `re_editor` already did this | 5 planted mistakes, all caught | in `14b0db3` |
| R-005, D9, D10, D12 | Edges of lines, selections, overlapping underlines, Home/End, drag and Shift+click | Behaviour existed or came with `f2dc828` | 14 planted mistakes, all caught | `1eaf602` |
| R-005, D8 | Random keys | Written after the fix | 8 of the first 21 planted mistakes made it fail | `4a425cc` |
| R-005, D8 | Order of undo; swapping equal lines | Two planted mistakes were missed at first | Both are now caught | `1d91d86` |
| D14 | Ctrl on Windows and Linux | Same code as Option on the Mac | Planted mistake caught | in `1b2c17c` |
| D15 | No jump if the change is visible | There was no scrolling yet | Planted mistake caught | in `71a7010` |
| R-004, D14 | Other commands next to an emoji; double click on apostrophes | The general fix and Flutter already covered them | Emoji: planted mistakes caught; up/down one place off is repaired by the general fix, and caught once that repair is off. Double click: **no planted mistake**, it is Flutter's code | `761dc3c` |
| R-005 | Undo moves an underline in a line without a change | Written after the fix, to check the repainting | Planted mistakes caught | in `c0b37a9` |
| R-005, D13 | Every command; later underline after a moved line; Cmd+X on the last line; typing between swapped letters; random test with Ctrl+T; restored D13 case | Behaviour existed or came with `c0b37a9` | Planted mistakes caught. The restored D13 case: **no planted mistake** | `d8138ea` |
| R-005 | Two swapped lines stay one underline; pasting over the same word; underline added between undo and redo | Three planted mistakes were missed at first | All three are now caught | `870ad3f` |
| R-005 | Two different underlines that touch stay two | They were never joined; it guards the new joining | **No planted mistake** | in `b909c24` |
| R-005 | Random test: split and lost underlines | Written after the fix | 32 of 40 runs fail on the code before the fix | `55781a9` |
| R-005 | Equal lines: the model also deletes lines | The fix already covered it | Planted mistakes in the same code were caught | `f40d59e` |
| R-005, D8 | `é` typed over an underlined `é`, then undo | The fix already covered it | One planted mistake was missed at first, now caught | `7a81399` |
| R-005 | Undo one of two steps, move an equal line, redo | The code was right, the test was missing | `_steps.last` instead of `_steps[_done - 1]`: only this test fails | `245f6e3` |

**Review findings:**

- Round 1: 8 blocking. Cutting a line could split an emoji, the underline could disappear or move to another word (Tab, cutting a line, undo), a click was ignored while an accent waited, moving the cursor could lose redo, missing tests, and a waiting accent on Linux. The cause of most of them was that the editor compared two texts and guessed the change. Now every command reports what it changed.
- Round 2: 3 blocking, about underlines and Ctrl+T, one of them a missing test. The limit of D13 went to the programmer, who accepted it until phase 3.
- Round 3: 3 blocking, rare faults of the underline. The programmer chose to fix all three.
- Round 4: 1 blocking, a missing test. Added and checked.
- In all rounds together, the reviewers' own random tests found no fault in the text itself after round 1.

**Deviations:** 866 lines of app code, 474 of test tools and 2,032 of tests, instead of about 90 + 110 + 200. `re_editor` lost keys while an accent waited, could split letters and had other rules for undo, and D8 to D16 were added later. More files than the plan named. Several failing tests were sometimes committed before one shared fix.

**Decisions of the programmer:** D8 to D16. Enter copies the indent, Tab gives spaces up to the next multiple of 2, Cmd+C and Cmd+X without a selection take the whole line, Option+Up and Option+Down move a line. Undo takes three steps for a line, Enter and another line. Swapping two equal lines belongs to the undo step before it. The underline is a straight red line until phase 3.

**For yannick-replanning:** the programmer wants searching in the text (Cmd+F) as a wish. It is not in the roadmap.

**Not tested:** a real Windows or Linux computer, and holding a key on a Mac to choose an accent.

### Feature 3: Typst part in Rust

Merged on 2026-12-29 as `e7bbf4c`, after 3 rounds of independent review and two short checks. The programmer approved the code after the reading guide.

**Tests on the spec branch, on the Mac:** `cargo test` 65 passed, `flutter analyze` no issues, `flutter test` 4 passed, integration test 1 passed. GitHub: `194a0a3` green on Windows and Linux (draft pull request #5, never merged).

**R-010, identical pages:** the same pixels as the official program at 96 and 220 pixels per inch, on all three systems. On Windows this needs optimised packages in the tests, because an unoptimised build rounds differently when it resizes photos. The app is always optimised.

**TDD:** 49 test commits, of which 37 failed first and 12 passed at once. The table has every test that passed at once, and two that failed first only on Windows.

| Requirement | Test | Why it passed at once | How it was checked | Commit |
|---|---|---|---|---|
| R-013 | `a_missing_main_file_gives_a_message` | The main file is read through the existing guard | Planted: main file read without the guard | `0b0e04b` |
| R-013 | `a_main_file_that_is_a_link_to_outside_is_refused` | Same | Same planted mistake | `0b0e04b` |
| R-013 | `a_main_file_outside_the_folder_is_refused` | Same | Same planted mistake | `0b0e04b` |
| R-013 | `no_function_reads_a_path_to_outside` | Typst itself refuses `..` | Planted: the folder above the paper used as its folder | `ffd639d` |
| R-013 | `no_function_follows_a_link_to_a_folder_outside` | The guard already existed | Planted: no guard | `ffd639d` |
| R-013 | `a_link_that_leaves_the_folder_in_another_way_is_refused` | The guard already existed | Planted: no guard | `ffd639d` |
| R-013 | `an_svg_cannot_load_an_image_from_outside` | The guard already existed | Planted: no guard | `ffd639d` |
| R-013 | `unusual_names_and_links_in_the_own_folder_work` | The guard already allowed them | Planted: every link refused | `ffd639d` |
| R-013 | `windows_paths_are_refused` | Typst refuses these paths or finds no file | Planted, on the Mac only: a missing file read as an empty one | `ffd639d` |
| R-013 | `a_link_to_a_server_is_refused` (Windows only) | The guard already existed | **No mistake planted.** Green in its first run on Windows | `ffd639d` |
| R-010 | `a_missing_font_gives_the_same_fallback` | The same code already drew the other test papers | Planted: without the fonts of Typst | `f81da87` |
| R-010 | `a_transparent_page_has_the_same_colour` | Same | Planted: colours as in a PNG, not multiplied by their transparency | `f81da87` |
| R-010 | `pages_of_different_sizes_are_the_same` | Same | Planted: every page drawn as page 1 | `f81da87` |
| R-010 | `a_page_of_exactly_the_maximum_size_is_drawn` | The limit was already right | Planted: 8,192 pixels refused. After it was extended: rounded up, and rounded down | `f81da87`, extended in `74d2de5` |
| R-013 | `an_svg_does_not_show_a_file_from_outside` | The guard and the official crates already refuse it | Planted: no guard | `046068f` |
| R-013 | `an_xml_entity_does_not_read_a_file` | The official crates do not read it | Planted: a reader that fills in the entity | `046068f` |
| R-006, R-009 | `a_photo_added_later_appears_after_the_next_edit` | Follows from compiling again after every edit | Planted: files remembered from the first time; errors not reported | `9a83169` |
| R-006, R-009 | `an_error_at_the_start_gives_a_message` | Follows from keeping the last correct version | Planted: errors not reported | `9a83169` |
| R-006, R-009 | `an_empty_paper_is_one_blank_page` | Follows from compiling again after every edit | Planted: no result for an empty text | `9a83169` |
| R-006, R-009 | `drawing_does_not_wait_for_compiling` | Drawing already used its own reference to the last version | Planted: drawing waits for compiling | `9a83169` |
| R-006 | `the_internal_file_number_stays_the_same` | The number is made once, when the paper is opened | Planted: a new number per edit (105 instead of 5) | `1f08c50` |
| R-009 | `the_next_edit_works_after_a_crash_in_typst` | The crash is caught before the lock is released | Planted: the crash inside the lock, so every later edit fails | `114f276` |
| R-010 | `the_fonts_of_the_computer_come_before_those_of_typst` | The order was already right | Planted: order swapped. Comparing pages did not notice this on the Mac | `660a652` |
| R-010 | `the_date_in_another_time_zone_is_the_same` | The time zone was already passed on | Planted: time zone ignored | `74d2de5` |
| R-013 | `an_absolute_link_in_a_subfolder_works` | Already worked | Planted: the link starts at its own folder | `74d2de5` |
| R-013 | `a_link_to_a_link_to_a_link_works` | Guards the maximum of 40 links that already existed | Planted: a maximum of 10 | `74d2de5` |
| R-009 | `every_mistake_gives_a_message` | All errors were already reported | Planted: only the first error | `74d2de5` |
| R-013 | `a_link_with_slashes_to_outside_is_refused_on_windows` (Windows only) | The guard already split a target at `/` | **No mistake planted.** Its first run on Windows was red only through an error in the test: the folder `sub` did not exist | `262e25e`, corrected in `bc66b24` |
| R-009 | `endless_papers_do_not_block_another_paper` | Every call already had its own pool of threads | Planted: one shared pool, the test fails after 30 seconds | `cf1141c` |
| R-009 | `compiling_the_same_paper_twice_at_once_finishes` | Same | Planted: one shared pool, the test fails after 30 seconds | `cf1141c` |
| R-009 | `a_crash_in_the_parallel_work_of_typst_is_shown_too` | The crash was already caught | Planted: the crash not caught | `cf1141c` |
| R-009 | `an_old_deeply_nested_version_is_cleared_on_the_large_stack` | The fix existed since `46cd1f7`. This is a version of an earlier test without waiting | Planted: the document cleared on the small stack | `6ff28f5`, renamed in `194a0a3` |
| R-013 | `a_link_with_a_drive_after_a_folder_is_refused` (Windows only) | **Did not pass at once:** failed first, only visible on Windows | Red in GitHub run 52418540258, green in 52418556107. No mistake planted | `8ae9c8b` |
| R-013 | `an_absolute_link_with_the_real_name_of_the_folder_works` | Passed at once on the Mac. **Failed first on Windows**, where the real folder has another notation | Red in GitHub run 52424171766, green in 52424181767. Also planted on the Mac: the real name not accepted | `2082a10` |

- Closing a paper when the system cannot make another thread (`8cfc234`) has no test in the suite, because that needs thousands of threads. It was seen failing before the fix and working after it, in a separate copy.

**Review findings:**

- Round 1: 6 blocking. A link without read permission led outside the folder, links in a circle hung the app, a folder with a relative name could give the wrong file, deep nesting ended the app, three behaviours had no test, and 5 pixels differed on Windows.
- While solving the last one, the builder found another way out of the folder, only on Windows (a link such as `sub\D:x`). Proven on GitHub and closed.
- Round 2: 2 blocking. Closing a paper with very deep text ended the app, and a missing test.
- Round 3: none. The short checks after it found one test that had become weaker. The old test was put back.

**Deviations:** 387 lines of app code, 158 of test helpers and 1,080 of tests, instead of about 170 + 50 + 250. `rayon` 1.12.0 was added, with approval: Typst already uses this version, and the app needs it to give deep nesting enough memory.

**Decisions of the programmer:**

- Accepted: more than 65,535 file names in one paper (B9), hard links, a file that is swapped at the moment of reading, and text far deeper than the official program can handle.
- Warnings of Typst come in phase 3. A new font needs a restart of the app. A paper that never finishes keeps running until the app closes. "File not found" shows the full path. On Windows, a link written with `/` works in the app and not in the official program.
- No test that compares the versions in `Cargo.lock` with those of Typst: the tests for identical pages show a difference.

**Known:**

- `quick-xml` 0.38.3 has two reported problems that can make it slow or use much memory. The official program has the same version.
- `draw_can_be_the_last_one_that_uses_a_deeply_nested_version` waits 20 ms and could fail on a very slow computer without a fault in the app. If that happens: let the test check the width of the image and try again.

**For yannick-replanning:** a run on Windows takes about 26 minutes, mostly for building Typst. Proposal: let GitHub keep the built packages between runs.

**Not tested:** memory while scrolling through many photos, and very wide pages. Both belong to feature 4.

### Feature 4: Live page in the app

Merged on 2026-12-29 as `2db95d1`, after 3 rounds with two independent reviewers. The programmer tried the app and approved the code after the reading guide.

**Tests on the spec branch, on the Mac:** `cargo test` 65 passed, `flutter analyze` no issues, `flutter test` 535 passed, integration tests 10 passed. The speed limits held again in that run: 17.6, 175 and 175 ms. GitHub: `5fea0de` green on Windows and Linux (draft pull request #7, never merged).

**R-003, R-007 and R-008, speed (task 4.5):** measured on `5fea0de` in the 200-page paper with photos (205 pages), in a debug build with an unlocked screen. The Mac was used briefly at two moments.

| Requirement | Limit | 95% within | Median | Slowest | Afternoon run on `e6ec707`, nobody at the Mac |
|---|---|---|---|---|---|
| R-003, a letter in the editor | 50 ms | 18.0 ms | 11.0 | 39.9 | 17.6 ms |
| R-007, a single edit in the page | 300 ms | 179 ms | 153 | 183 | 181 ms |
| R-008, 1 minute of typing | 500 ms | 208 ms | 146 | 252 | 213 ms |

- Release builds are not measured: Flutter leaves out the names of keys there, so the simulated keyboard does not work.
- GitHub, only for information, 95% within: Windows 418 to 863 ms for R-007 and 938 to 1,301 ms for R-008, Linux 586 to 734 ms and 854 to 1,099 ms.
- Memory of the release app in this paper: about 0.5 GB after opening, at most 1.4 GB during typing and 1.5 GB while scrolling.

**Stop task 4.6:** the programmer typed in the 200-page paper: it works very well. They found one fault: Shift+6 gave a look-alike of `^` that Typst does not know. That led to D17 and D18, and to most of the review findings below.

**R-004 on a real keyboard,** U.S. International – PC, by the programmer on `5fea0de`: `x^"max"`, undo and redo after a pause, pasting right after Shift+6, and typing on after dragging the line are right. A temporary program with real key events gave 18 of 18 right for keys that give text, with the number pad and up to three accents in a row. Its Cmd and Ctrl keys did not arrive, so undo is checked by hand and in the simulation.

**TDD:** 49 test commits, of which 39 have a test that failed first. The exceptions:

| Requirement | Test | Why it passed at once | How it was checked | Commit |
|---|---|---|---|---|
| R-006, B6 | From page 3 of 3 to one page | Flutter's list corrects its place itself | Planted: the view never gets fewer pages | `32f56af` |
| R-006, R-009 | A page goes out of sight during its drawing | The code was already right | Planted: image not cleaned up | `37673ac` |
| R-006, R-009, B6 | Random series of events | Written after the code | 4 planted mistakes, all caught | `7bd3ee1` |
| R-006 | No signal if the text stays the same | There was no signal yet | A signal every time: fails | in `6f4ac5f` |
| R-009 | Results are forgotten after much work on wrong edits | The old code always forgot | Never forget: fails | in `9e2c0c4` |
| R-006, R-009 | Closing just after an error; several `.typ` files | The code was right, a planted mistake showed the missing test | Timer not cancelled, names not sorted: both fail | `a77c513` |
| R-007, R-008 | The two speed measurements | They measure existing code | 250 ms of extra waiting: R-007 fails. A page that is not drawn again: stops the test | `4a3e2b8` |
| R-004, R-005, D17, D18 | Selection, undo, underlines, random series | The general rule covers them | 10 planted mistakes, all caught | `0de06e6` |
| R-004, D17 | A quote after Shift+6, end to end | Solved by the commit before it | The unit test failed first in `7ca70b2` | `380b946` |
| R-006 | Folder from the terminal, unreadable main file | Missing tests, found in the review | Both planted mistakes fail | `352f842` |
| C7 | Message in sight if a page in front becomes shorter | The code was already right | Not redrawn: fails | `544dc36` |
| R-009, R-010 | Second error; pixel density | Missing tests, found in the review | Both planted mistakes fail | in `e98dfbd` |
| R-004, D17 | Stricter simulated keyboard | Closes a gap in the tests | 9 planted mistakes, all caught | `5fea0de` |

- The red run of the first end-to-end tests (`f776174`) proves little: the tests had two mistakes of their own, solved in `703bffe`.
- On GitHub, one end-to-end test failed because it counted pixels and depended on the screen. It now draws at a fixed size, with higher limits (`3a652a2`).

**Review findings:**

- Round 1: 5 blocking. Dragging the line took the keyboard away from the editor, the message about a page that is too large could be out of sight, a double row of pixels at 1 in 12,000 widths, and two missing tests. The programmer found a sixth on their keyboard: the second of two waiting accents was lost.
- Round 2: 2 blocking, both caused by the solution for that sixth one. A digit of the number pad was lost after `^`, and undo after a pause gave the look-alike back.
- Round 3: none.
- In all rounds the pages were the same as those of the official program, pixel for pixel, in hundreds of comparisons after random edits.

**Accepted or left as it is:**

- After about 20 to 40 wrong edits in a row in the 200-page paper, the first correct page takes about 1 second. Remembering more took over 4 GB.
- Text that comes without a key right after a waiting `^`, such as a symbol from the list of macOS or dictation, can leave the look-alike. Very unlikely, and not important to the programmer.
- A page with a negative size gives layout errors in a debug build.

**Deviations:** 829 lines of app code added and 114 removed, 160 of test tools and 2,495 of tests, instead of about 240 + 80 + 200. The reasons are cleaning up images, sharp letters on every screen, keeping the place in the paper, and D17 and D18, which were not in the plan. `lib/editor/`, `rust/src/api.rs` and `macos/Runner/` changed too, with approval.

**Decisions of the programmer:** the rows of 2026-12-29 under Decisions in `requirements.md`, D17 and D18. Kept: each side takes at least 20% of the window, a page becomes sharp 0.2 seconds after resizing, and later errors in a series appear at once.

**For yannick-replanning:**

- Phase 2: recognise files that end in `.TYP`, and decide what saving does with Windows line endings and a byte order mark.
- Phase 3: closing `$`, `(` and `"` automatically (W-024), and copying the text of an error message.
- Phase 11: a window of 0 x 0, which Windows may give when minimised, fails an assertion of `re_editor` in a debug build. About 8 lines solve it. Check AltGr too: `re_editor` has shortcuts on Ctrl+Alt+C and Ctrl+Alt+R.
- Speed on an ordinary Windows laptop: GitHub's computers are above the limits of the mission (500 ms and 1 second) in most runs, in a debug build. Measure a release build on a real laptop early.
- A requirement and a list for keyboard layouts, see `spec/notes/help-with-typst-code.md`.
- As a wish: the page scrolls along with the cursor in the editor. Zoom buttons are not needed yet.

**Not tested:** a real Windows or Linux computer by hand, a real small screen, and dictation.

### Feature 5: Simpler editor

Merged on 2026-12-30 as `2e8b347`, after 2 rounds with two independent reviewers. The programmer approved the merge after the reading guide, on the condition that the speed test passed.

**Tests on the spec branch, on the Mac:** `cargo test` 65 passed, `flutter analyze` no issues, `flutter test` 561 passed. The 10 integration tests passed on `6763ad2`, which has the same code. GitHub, `e8ddbe0` in pull request #8: red on Windows and Linux. The app does what D17 asks, but two tests in `integration_test/app_test.dart` ("R-004, D17") still expect `^` instead of `ˆ` on every system. The builder, both reviewers and the coordinator missed this. All other tests passed there. With approval of the programmer, these two tests now run only on macOS. `windows_linux_test.dart` checks that the signs stay unchanged on the other systems.

**R-003, R-007 and R-008, speed (task 5.6):** measured on `6763ad2` with `tool/test_macos.sh`, in a debug build, unlocked and on battery power.

| Requirement | Limit | 95% within | Median | Slowest | Before this feature, `77a6ae6` |
|---|---|---|---|---|---|
| R-003, a letter in the editor | 50 ms | 17.7 ms | 10.8 | 35.2 | 17.5 ms |
| R-007, a single edit in the page | 300 ms | 176 ms | 152 | 192 | 175 ms |
| R-008, 1 minute of typing | 500 ms | 188 ms | 134 | 215 | 169 ms |

- Two other runs were red and do not count as a measurement: one on `77a6ae6` while the programmer used the Mac (118 ms for R-003 and 1,039 ms for R-008), and one on `6763ad2` with a locked screen (219, 849 and 1,803 ms). All their other tests passed.

**TDD:** 9 test commits, of which 7 have a test that failed first. The failures in the message of `899b184` came from code that was not committed: its three new tests pass at that commit. The exceptions:

| Requirement | Test | Why it passed at once | How it was checked | Commit |
|---|---|---|---|---|
| R-004, D8 | Another line is a new step | The code already did this | **No planted mistake** | `aa8de2c` |
| R-004, D8 | Typing after redo; typing, pasting and typing; undo, click, undo | The code already did this | Planted mistakes, all caught | `899b184`, `a557474` |
| R-004, D9 | Backspace on a waiting `'` and `` ` `` | The rule for `"` covers them | Planted mistake, caught | `c9b8925` |
| R-005, D4 | Three tests of the new underline function | Written with the refactoring | Planted mistakes, all caught | `22c05db` |
| R-005, D4 | Typing the last letter of the word again | The code already did this | Planted mistake, caught | `a557474` |
| R-004, D8 | A short pause around an accent | The code already did this | Planted mistake, caught | `58e6578` |
| R-004, D8 | 28 of the 40 random series of undo | The other 12 failed first | Planted mistakes, all caught | `d5e3725` |

**Review findings:**

- Round 1: 4 blocking, all caused by the undo of `re_editor`. Text that was typed over could not be brought back, Cmd+X or Cmd+D after undo froze the app next to an emoji or a loose accent, redo scrolled away from the change, and undo with nothing left jumped to the top. The programmer chose a small undo of our own.
- Round 2: none. The reviewers planted 37 realistic mistakes and the tests caught 36. The missed one was a limit of 100 steps, which the code does not have.

**Accepted or left as it is:**

- Typing the same text over a selection gives a small oddity in undo. No text is lost.
- Older: a waiting `~` disappears right in front of a loose accent without a letter. Very unlikely.
- Older: memory grows in a very long session, to about 2.7 GB after 5,000 steps in 575,000 characters in a test build.

**Deviations:** 331 lines of app code less in total, as planned (about 300). The tests became 27 lines shorter. The undo of `re_editor` was built first and then replaced (5.1).

**Decisions of the programmer:** the rows of 2026-12-29 under Decisions in `requirements.md`, D4, D8, D12, D13, D17 and D18. Kept as built: undo after typing over text selects the old text again, typing and deleting are separate steps, Option+Backspace is always its own step, and the rule of Delete in D12.

**For yannick-replanning:**

- `tech-stack.md` still names the history of `re_editor` for undo.
- Phase 2: undo buttons need `canUndo` and `canRedo` of our own, because those of `re_editor` answer for its own history. Measure the memory of undo in a release build.
- `tool/test_macos.sh` measures the speed without a warning if the screen is locked or the Mac is in use.

**Not tested:** Delete in front of more than 2 spaces, and this feature by hand on Windows or Linux. What a real keyboard sends there for `^` and `~` is unknown: R-097 in phase 11 tests it.
