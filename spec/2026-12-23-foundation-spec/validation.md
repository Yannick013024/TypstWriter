# Validation: Foundation

## How to run the tests

In Terminal, in the project folder:

| Command | What it does | Good result |
|---------|--------------|-------------|
| `scripts/test.sh` | Checks the code and runs all tests | The last line says that everything passed. Otherwise it names the test that failed |
| `scripts/speed.sh` | Measures the typing speed. Do not use the Mac meanwhile | A table with the target, the measured value, and "met" or "missed" |

On GitHub, a pull request shows a green check for Linux, Windows and macOS when everything passed, and a red cross when something failed.

## Tests

| Requirement | Type | What the test does | If this breaks, the user sees |
|-------------|------|--------------------|-------------------------------|
| R-001 | check on purpose | A pull request with a failing test must turn red, one with passing tests green | Nothing directly, but errors reach the app unnoticed |
| R-002 | e2e | Builds the app on three systems, starts it and looks for the main window | An app that does not start on that system |
| R-003 | e2e | Starts the app and checks that the code panel is left of the page panel | A missing or swapped panel |
| R-004 | integration | Drags the divider, uses the arrow keys and double-click, and tries to go past the limits | A divider that is stuck, or a panel that disappears |
| R-005 | approved example | Compares the window on three systems with the image the programmer approved, and the position of every element | Buttons or text that look different on another system |
| R-006 | integration | Changes the system setting while the app is open | An app that stays light at night until a restart |
| R-007 | unit | Dutch, Belgian Dutch, German, and French with Dutch second; also checks that no text is missing in either language | Mixed languages or empty buttons |
| R-012 | performance | Types 300 characters at the start, middle and end of the 30-page essay; 95% within 16 ms. Measured in feature 2, and again in feature 3 with the core connected | Letters that lag behind the keys |
| R-016 | security | Runs the released app on Linux while every connection attempt is recorded; none may appear. Checks on macOS that the app has no network permission | An app that contacts the internet unasked |
| R-131 | integration | Clicks each button; only that panel changes, and the code stays identical | The wrong panel changes, or the text changes |
| R-003, R-012 | generated input | Thousands of made-up edits with emoji, accents and line breaks; the text in the editor and the core must stay equal | Later, a page that shows something other than what was typed |
| R-127 (prepares) | accessibility | Buttons and divider have a name and work with the keyboard | People with a screen reader get stuck |

Checks that break the code on purpose, once each, to prove that the test notices: a network connection (R-016), a missing Dutch text (R-007), a button moved by a few pixels (R-005), and a character position that is one off (generated edits).

## Difficult cases

Found by a separate agent that did not know the plan. Status: approved on 2026-12-24.

"Tried" means that the agent ran it on Typst 0.15.1 or on the editor package. The files of these trials are not kept in the project.

| Case | Input | Expected result | Source |
|------|-------|-----------------|--------|
| 1. Dutch apostrophes and quotes | Type `foto's`, `'s avonds`, `zij zei "ja" en` | Exactly the typed text | Tried: the package's default adds extra quotes. `code_editor.dart:376` |
| 2. Emoji replaced by a similar one | `Top 👍 dus` → `Top 😍 dus`; `aÜb` → `a“b` | The core has the new character, no crash | Tried: Typst's own comparison fails on both. `lines.rs:193`, `source.rs:95` |
| 3. Typing after a combined emoji | `a👩‍🌾b`, type `x` before the `b`; replace `😀` by `😃` | The `x` is in the right place; never a `�` | Tried. `lines.rs:97` |
| 4. Windows line endings | Paste `een\r\ntwee\r\n`, then type on line 2 | Editor and core hold the same text | Tried: the editor changes the line endings |
| 5. Soft line breaks in pasted text | Paste `een` U+2028 `twee` U+000B `drie`, Enter, type `#x` | The characters are kept, later typing lands in the right place | Tried: Typst counts 4 lines, the editor 2. `lexer.rs:1144` |
| 6. é with a dead key | `caf`, then `'` and `e` on the US-International layout | `café` | Tried with simulated keys; a real keyboard is in the checks below |
| 7. Undo and redo | Type three sentences, undo, redo | The core follows both steps | Tried. `_code_line.dart:2014` |
| 8. Everything deleted | Select all, delete, undo | The core is empty, then holds the full text again | Tried |
| 9. Buttons and the system setting together | Click only the button of the page panel, then switch the system to dark and back | The clicked panel keeps its choice, the other follows. No change in the text | Follows from the requirements |
| 10. Dutch as second language | System languages French then Dutch; Belgian Dutch; German | English; Dutch; English | R-007. Flutter's default would give Dutch for the first. `app.dart:181` |
| 11. Smallest window | Divider fully left and right in an 800 × 500 window | Both buttons stay reachable and nothing is cut off | Follows from the requirements |

## Check it yourself

1. Start the app. You should see code on the left and an empty page panel on the right, and be able to type.
2. Type quickly in the code. The letters should keep up with you.
3. Type `café`, `coördinatie`, `foto's` and an emoji with your own keyboard. You should see exactly that, without extra quotes.
4. Paste a piece of text, undo it with Cmd+Z and redo it. The text should follow each step.
5. Drag the divider, and double-click it. The panels should become wider and narrower, and return to equal width.
6. Click the light/dark button of each panel. Only that panel should change.
7. Restart the app and change your Mac to dark in System Settings. Both panels should change along.
8. Change the system language to Dutch or English and restart the app. The interface should follow.
9. Open the pull request on GitHub. There should be a green check for Linux, Windows and macOS.

## Security

- [ ] Permissions: the released macOS app has no network permission and cannot open files of the user
- [ ] Input is validated: strange or pasted text cannot crash the app or make the editor and the core differ
- [ ] No secrets in code, logs or git
- [ ] Personal data: the essay for the speed test is made up, and nothing from `reference/` is in git
- [ ] GitHub Actions has a read-only token and uses only GitHub's own actions, pinned to an exact version

## Ready to merge when

- [ ] Every MUST and MUST NOT has a passing test
- [ ] Every SHOULD and SHOULD NOT is met, or the deviation is explained
- [ ] If the typing target is missed, the programmer decided what to do
- [ ] The full test suite passes
- [ ] The automated test run on the pull request is green
- [ ] The review has no blocking findings
- [ ] The programmer reviewed each feature before it was merged into the spec branch
- [ ] The programmer did the manual checks

## Results

Filled in by yannick-implementation
