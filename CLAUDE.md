# TypstWriter

## Project workflow

Read before working: spec/mission.md, spec/tech-stack.md, and the current phase in spec/roadmap.md

Constitution (spec/mission.md, spec/tech-stack.md, spec/roadmap.md):
- Written once by yannick-setup-constitution. After that, only altered.
- Never regenerate or replace a whole file. Edit only the lines that change.
- Show every change as old → new with a reason, and write it only after the programmer approves.
- Changes are normally made in yannick-take-user-wishes and yannick-replanning.
- Exception: a phase status in roadmap.md may be updated without approval.

Branches:
- Work flows from feature branch to spec branch to developer.
- You may pull from developer, and create and merge branches under it.
- Never pull from, commit to, push to or merge into main without the programmer's explicit permission, given for that one action. This includes merging developer into main. A release goes through a pull request from developer to main.
- Never merge into developer without the programmer's explicit approval.
- Never add collaborators or loosen rulesets, pull request access or GitHub Actions permissions without the programmer's explicit approval.

Credentials:
- Never open, print, copy or use the programmer's real credentials: .env files, API keys, tokens, passwords, SSH keys or cloud logins. This also applies to scripts and searches.
- Use .env.example with test values. If something needs a real secret, stop and ask the programmer to run that step. Never ask them to paste the secret.
- If you see a real secret by accident, do not repeat it. Say where it is, so the programmer can replace it.

Small changes:
- A bug fix or small change without a new requirement skips the spec. It needs a branch from developer, a test, a review, a pull request with a green test run, and approval.

Conventions:
- Typst is leading: never build something that blocks, removes or rewrites Typst code the app does not recognise.
- Never look inside the programmer's other or older projects on this computer.
- The programmer does not read Rust or Dart. Explain each change in plain language and give steps to try it out.
- Before building an exception to standard Typst, ask the programmer and list it in spec/tech-stack.md.
- The repo is public. Never commit anything from reference/, such as the CAOS PDF, or university logos. Describe style rules in our own words.
- Run scripts/test.sh before every pull request. If a GitHub run is unavailable, follow the fallback in spec/tech-stack.md, and tell the programmer explicitly that you propose it.
