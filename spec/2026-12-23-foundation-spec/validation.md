# Validation: foundation

## How to run the tests

| Command | What it does | Good result |
|---------|--------------|-------------|
| `scripts/test.sh` | Everything except the speed test. The app opens by itself for a moment | The last line says that all parts passed |
| `scripts/speed.sh` | The speed test, only on the programmer's Mac. Takes about a minute. Close heavy programs and leave the window visible | A table in which every row says "within the limit" |

On GitHub, a pull request shows a green check for each of the three systems. A red cross means that something failed.

## Tests

| Requirement | Type | What the test does | If this breaks, the user sees |
|-------------|------|--------------------|-------------------------------|
| R-001 | check on purpose | A pull request with a failing test, once | Mistakes reach the app unnoticed |
| R-002 | e2e | Builds the release app on each system, starts it and waits for the first frame | An app that does not open |
| R-002 | check on purpose | Removes the Rust library from the app; the start check must fail | The same, while the test run stays green |
| R-003 | integration | Starts the window and checks that both panels are visible, with code on the left | A missing panel |
| R-004 | integration | Moves the divider with the mouse and with the arrow keys, also past the limit | A panel that cannot be resized or disappears |
| R-005 | approved example | Compares the main window on each system with one approved image | A different app on Windows or Linux |
| R-006 | integration | Changes the system setting while the app runs | A bright window in a dark system |
| R-007 | unit | Gives the app several language lists and checks the language it chooses | The wrong language |
| R-007 | unit | Checks that every text exists in both languages | An English text in the Dutch app |
| R-012 | performance | Types in a 30-page essay and in a paragraph of 20,000 characters. 95% within 16 ms | Letters that lag behind |
| R-012 | integration | Difficult cases 1 to 17 | Lost or wrong letters |
| R-012 | generated input | 2,000 random series of edits; editor and core must be the same after each one | A page that differs from the code, only in rare cases |
| R-016 | security | Records the connections of the running app | An app that contacts the internet unasked |
| R-016 | check on purpose | An app that does connect must be found | The same, while the test run stays green |
| R-131 | integration | Presses each button; only that panel changes, and the document stays identical | The wrong panel changes, or the code does |
| R-003, R-004, R-012, R-131 | e2e | One complete round in the real app: type, resize, switch both panels | Parts that work alone, but not together |

## Difficult cases

"Report" is the list of cases made by a separate agent on 2026-12-24 and approved by the programmer that day. It ran the package's code to find these mistakes.

| # | Case | Input | Expected result | Source |
|---|------|-------|-----------------|--------|
| 1 | Dutch apostrophe | Type `foto's` | `foto's` | Report: with automatic closing on, it gives `foto's'` |
| 2 | Accent key | Type `Belgi`, the accent key `"`, then `e` | `België` | Report: with automatic closing on, it gives `België"` |
| 3 | Position after special characters | `één café 😀 田野 محمد`; type `x` at the end, then after `café` | `x` is in exactly those places in both | Rust documentation: UTF-8 and UTF-16 count differently |
| 4 | Two similar emoji | Replace 😀 with 😁 | A whole 😁 in both | Rust documentation, `is_char_boundary` |
| 5 | Core answers during an accent | Type `fot`, press an accent key; the core answers and the window is redrawn; then `o` | `fotó`; the accent and cursor stayed in place | Report: replacing the text moves the cursor to the start |
| 6 | Typing very fast | 200 characters without a pause | The same text in both, in the right order | Tech stack: only the core changes the document |
| 7 | Windows line breaks | In `Voor⏎x`, paste `a\r\nb\rc` after `Voor` | `Voora⏎b⏎c⏎x` in both | `re_editor`, `code_line.dart` |
| 8 | Text from Word or PDF | Paste text with U+FEFF, U+00A0, U+00AD, U+FB01, U+2028, U+000B, loose accents and curly quotes | Every character is kept in both | Mission: never rewrite code |
| 9 | Half an emoji | Paste `a` and a loose U+D83D | `a` and U+FFFD in both | Rust text cannot hold half a character |
| 10 | Empty text and blank lines | Delete everything. Separately: `a⏎⏎` | Empty in both. Both line breaks kept | Report: Rust and the editor count lines differently |
| 11 | Only moving the cursor | Click, use the arrow keys, select | No edit is sent to the core | Report: the package also reports cursor moves |
| 12 | Undo right after the start | Open with sample text, press Cmd+Z | The sample text stays | Report: the document becomes empty |
| 13 | Several lines over a selection | In `eerste regel⏎tweede regel`, select from position 6 to position 6 on the next line, and insert `X⏎Y` as typed text. Both selection directions | `eersteX⏎Y regel` | Report: text is duplicated |
| 14 | Deleting a word | Option+Backspace after `geïnterviewd` and after `Interview met محمد علي`; Option+Delete before three spaces at the end of a line | The whole word; only `علي`; only the spaces | Unicode UAX #29. Report: leaves `geï`, deletes two words, crashes |
| 15 | Backspace between two marks | `$f''(x)$`, cursor between the marks | `$f'(x)$` | Report: both marks disappear |
| 16 | Replace everywhere | Replace `cultuur` with `cultuurgeschiedenis` in a text that contains it several times, then undo | All replaced once; one undo restores everything; the same in both | Report |
| 17 | Accent and Enter at once | `caf`, accent and `e`, with Enter in the same message | `café⏎` | Report: the é is lost |
| 18 | System languages | German then Dutch; `nl-BE`; `fy-NL`; empty list | English; Dutch; English; English | R-007. Report: Flutter chooses Dutch for the first |
| 19 | Button, then system change | System is light. Press the left button twice, then set the system to dark | Left stays light, right becomes dark; text and undo unchanged | R-006 and R-131 |

## Check it yourself

1. Open a pull request on GitHub. You should see three green checks: Linux, Windows and macOS.
2. Start the app. You should see code on the left and an empty sheet on the right.
3. Type a few Dutch sentences with `foto's`, `België` and `één`. They should appear exactly as typed.
4. Type `café` with the accent key and press Enter immediately. The é should still be there.
5. Paste a page from Word. It should appear without strange characters. The layout is gone; that is correct.
6. Type, press Cmd+Z a few times and then Shift+Cmd+Z. Your text should go back and return.
7. Drag the divider to the left and right. Both panels should stay visible.
8. Press the button in the left panel, then the one in the right. Each time, only that panel should change.
9. Restart the app, and change your Mac between light and dark in System Settings. Both panels should follow.
10. Set your Mac to Dutch and then to English, and restart the app each time. The app's text should follow.
11. Run `scripts/speed.sh`. Every row should say "within the limit".

## Security

- [ ] Permissions: no accounts and no server. The macOS app runs in the sandbox, without permission for network or files
- [ ] Input from users and external systems is validated: the core refuses impossible positions, and damaged pasted text cannot crash the app
- [ ] No secrets in code, logs or git. The GitHub workflow has read-only access
- [ ] Personal data: nothing is saved, and the log never contains document text

## Ready to merge when

- [ ] Every MUST and MUST NOT has a passing test
- [ ] Every SHOULD and SHOULD NOT is met, or the deviation is explained
- [ ] The full test suite passes
- [ ] The automated test run on the pull request is green
- [ ] The speed test on the programmer's Mac is within the limit
- [ ] The review has no blocking findings
- [ ] The programmer reviewed each feature before it was merged into the spec branch
- [ ] The programmer did the manual checks

## Results

Filled in by yannick-implementation

### Baseline of the empty app (feature 1)

Measured on 2026-12-24 with the released macOS app: MacBook Air, Apple M3, 24 GB memory, macOS 27.2.1. There were three rounds: two by the builder, on battery, and one by the reviewer, with the app in a new folder and just after heavy work on the Mac. The table gives the range over all three.

**This is an empty app**, without editor, Typst or fonts of its own. The numbers are a starting point and do not show whether the targets are met. The real test is in phase 2, with a 30-page essay.

| What | Measured | Target in `mission.md` |
|------|----------|------------------------|
| Start until the first frame | 0.3 to 0.55 seconds | At most 1 second until you can type |
| The first start after a build | 0.7 to 3.6 seconds | The same |
| Memory, 5 seconds after the first frame | 45 to 56 MB, and once 120 MB | Under 300 MB |
| Highest memory during the start | 147 to 181 MB | Under 300 MB |
| Size of the app | 19.7 MB | No target |
| Size as a zip file | 7.9 MB | Download under 100 MB |

- **Start** depends on what else the Mac is doing. The middle value was 313 ms in one round of the builder and 374 ms in the other; the reviewer measured 363 to 550 ms. Compare only large differences, and measure on a quiet Mac.
- **The first start after a build** is much slower: 0.7 and 0.9 seconds for the builder, and 3.6 seconds for the reviewer. That last one is above 1 second, so phase 2 has to look at the first start separately.
- **Memory** is the "footprint" that macOS keeps per program: memory that only this app uses. `ps` gives about 100 to 115 MB, because it also counts parts of macOS that programs share. Why one start of the reviewer gave 120 MB is not known.

To repeat it, run these commands in the project folder. They open the app 11 times and take about half a minute after the build.

```bash
export FLUTTER_MACOS_ARM64_ONLY=true
APP="$PWD/build/macos/Build/Products/Release/typst_writer.app"
rm -rf "$APP"
flutter build macos --release
cd "$TMPDIR"
python3 - "$APP/Contents/MacOS/typst_writer" <<'EOF'
import subprocess, sys, time
for number in range(11):
    begin = time.monotonic()
    app = subprocess.Popen([sys.argv[1]], stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, text=True)
    for line in app.stdout:
        if "first frame shown" in line:
            print(round((time.monotonic() - begin) * 1000), "ms", flush=True)
            break
    if number > 7:
        time.sleep(5)
        subprocess.run(["footprint", "-p", str(app.pid)])
        subprocess.run(["ps", "-o", "rss=", "-p", str(app.pid)])
    app.terminate()
    app.wait()
EOF
du -sk "$APP"
ditto -c -k --keepParent "$APP" typst_writer.zip
stat -f %z typst_writer.zip; rm typst_writer.zip
```

The first time is the start after the build. In the output of `footprint`, read `phys_footprint` and `phys_footprint_peak`.
