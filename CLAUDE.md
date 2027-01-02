# TypstWriter

## Project workflow

Read before working: spec/mission.md, spec/tech-stack.md, and the current phase in spec/roadmap.md. A hook of the workflow plugin loads them at the start of a session. Read them yourself if they are not in your context, for example as a subagent.

Constitution (spec/mission.md, spec/tech-stack.md, spec/roadmap.md):
- Written once by workflow:setup-constitution. After that, only altered.
- Never regenerate or replace a whole file. Edit only the lines that change.
- Show every change as old → new with a reason, and write it only after the programmer approves.
- Changes are normally made in workflow:take-user-wishes, workflow:spec and workflow:replanning, and after a Stop task in workflow:implementation.
- Exception: a phase status in roadmap.md may be updated without approval.

Branches:
- Work flows from feature branch to spec branch to developer.
- You may pull from developer, and create and merge branches under it.
- Never pull from, commit to, push to or merge into main without the programmer's explicit permission, given for that one action. This includes merging developer into main. A release goes through a pull request from developer to main.
- Never merge into developer without the programmer's explicit approval.
- Before a merge into `developer` or `main`, run `tool/test_macos.sh` for the macOS check.
- Every feature has one pull request into the spec branch. Every phase has one pull request into developer, when it is finished. Never open a pull request as a trial or to start a test run.
- Never add collaborators or loosen rulesets, pull request access or GitHub Actions permissions without the programmer's explicit approval.

Credentials:
- Never open, print, copy or use the programmer's real credentials: .env files, API keys, tokens, passwords, SSH keys or cloud logins. This also applies to scripts and searches.
- Use .env.example with test values. If something needs a real secret, stop and ask the programmer to run that step. Never ask them to paste the secret.
- If you see a real secret by accident, do not repeat it. Say where it is, so the programmer can replace it.

Small changes:
- A bug fix or small change without a new requirement skips the spec. It needs a branch from developer, a test, a review, a pull request with a green test run, and approval.
- While a phase is in progress, a small change starts from the spec branch and goes back into it.

Memory of the computer:
- The programmer works on this Mac (24 GB) at the same time. Do not overload its memory. These rules also apply to subagents, so put them in their instructions.
- Before a heavy command (a build, a full test suite, a speed or memory test), run `memory_pressure | tail -1` and `sysctl vm.swapusage`. Do not start it with less than 30% free memory: wait, or tell the programmer.
- Run one heavy command at a time, for all agents together. Use `lockf -k ~/TypstWriter-worktrees/heavy.lock COMMAND`. Light commands, such as `flutter analyze` or one test file, may run next to it.
- Let at most two agents build or test at the same time.
- Every memory or endurance test has a guard that stops it at 4 GB and after 2 minutes. `ulimit -v` does not work on macOS.
- If the used swap grows by more than 1 GB during your work, stop your own heavy commands and tell the programmer. Never stop a program that you did not start.

Conventions:
- The programmer reads these languages: JavaScript/TypeScript, Python and Java. They review all code: explain Dart and Rust by comparing them with these.
- Keep the Rust part as small as possible. What can be done well in Dart is done in Dart.
- Never put a [patch] section or a fork of Typst in Cargo.toml.
- The repo is public. Never commit the original PDF of a style guide, Times New Roman, student papers, or photos without a free licence. Generate test papers with your own content.
