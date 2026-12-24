# Tech stack

## Choices

| Topic | Choice | Version | Why | Rejected alternative |
|-------|--------|---------|-----|----------------------|
| Interface | Flutter (Dart) | Flutter 3.50.4, Dart 3.14.4 | Draws everything itself, so it looks the same on every system; official Material 3 | Tauri + web: differences between browser engines, Google's Material web library is in maintenance mode. Slint: we would have to build the code editor ourselves. Electron: too heavy |
| Design | Material 3, from Flutter's official library | `material_ui` 1.14.0 | Maintained by the Flutter team. Move to Material 3 Expressive once the official version is stable | Third-party Expressive packages: extra dependency for the whole interface |
| Core | Rust | 1.100.1 | Typst itself is a Rust library, so the compiler runs inside the app | Calling the `typst` command: slower, and no link between page and code |
| Typst | Crates `typst`, `typst-ide`, `typst-render`, `typst-kit` | 0.15.1, all the same version | Official compiler, so the page is identical to real Typst output | Our own approximation of the layout |
| Link between Dart and Rust | `flutter_rust_bridge` | 2.13.0, with Flutter's native assets | Generates the connecting code for all three systems | Hand-written connection: error-prone |
| Code editor | `re_editor` | 0.10.0 | Made for code and large files in Flutter | Our own editor: too much work. Fallback if the package falls short: our own adapted copy (MIT license) |
| Backend and API | Not needed | - | Everything runs on the user's computer | Server: cost, login and privacy duties |
| Database and migrations | Not needed | - | Documents are ordinary files; settings are one small local file | SQLite: nothing that needs it |
| Login and permissions | Not needed in the app | - | No accounts; the system's file permissions apply. Push and pull use the git logins already set up on the computer | Logging in to GitHub inside the app: we would have to store keys safely on three systems |
| External integrations | Typst Universe packages, and git servers chosen by the user | - | Packages are needed for portable projects; the app asks before each new download and keeps them for offline use. Push and pull happen only when the user asks | Automatic downloads and automatic syncing: the programmer wants control |
| Version history | Git, with the `git2` library built into the core | 0.22.0 | Standard git repos that any git tool can open. Works offline and without git installed | Own history format: not portable |
| New GitHub repo for a document | The app opens GitHub's own page for a new repo in the browser, with the name filled in and private selected. The user confirms there and the app links the project to it | - | Private by default without a login in the app. Afterwards the app links to the repo's settings page, where the user can change the visibility | Creating it from the app: needs a GitHub login in the app |
| Push and pull | The `git` program on the user's computer | The user's version | Uses existing logins, so the app never sees or stores a password. Without git, the app explains how to set it up | Built-in library: would have to handle logins itself |
| Style guides | Typst code plus a CSL file, copied into the project | CSL 1.0.2 | Compiles in every Typst editor | Own guide format; guide installed per computer |
| Toolbar and insert menu | A standard toolbar in the app. A guide can grey out buttons, change what a button does by default and add its own elements, written as Typst functions and labelled metadata. Without a guide, the standard toolbar applies | - | Customisable per guide without our own format | A fixed menu in the app: would favour one guide |
| Export | PDF, PNG, SVG, HTML and bundle, through the official Typst crates | 0.15.1 | Everything Typst can export, the app can export. Formats Typst calls experimental are marked as such | PDF only |
| Style checks | Written in Typst: the guide searches the document and stores findings as labelled metadata, which the app reads | - | Works without our app: any Typst editor can print the findings as an extra page. Tried successfully on Typst 0.15.1 with two CAOS rules | Rules in our own format |
| Sources | BibTeX or Hayagriva files | - | Both are read by Typst itself, and reference managers can export BibTeX | Own source list format |
| Document fonts | Libertinus Serif as default and New Computer Modern for a LaTeX look, both included, plus all fonts on the user's computer | Come with Typst | The same defaults as Typst itself | Own default font: pages would differ from other Typst editors |
| Missing fonts | The app turns Typst's own "unknown font family" warning into a clear notice that the style guide's requirements cannot be met without that font. The page then falls back to Libertinus Serif | - | Works for every guide. Times New Roman, required for CAOS, may not be distributed with the app | A silent replacement: the user would hand in a paper that breaks the guide |
| Interface font | Roboto, included | - | Same interface on every system | The system's font: differs per system |
| Interface languages | English and Dutch, with Flutter's own localisation | - | Follows the system language; all text in one place | English only |
| Hosting and distribution | GitHub Releases, unsigned | - | Free. Users override a macOS warning at first launch. Signing can be added later | Apple signing: 99 dollars per year. App Store: strict file access limits |
| Supported system | macOS 14 or newer, Apple silicon | - | Keeps the download small | Intel Macs: a second build to test |
| Secrets and configuration | None needed | - | Nothing to log in to. GitHub Actions uses only its built-in read-only token | - |
| Personal data (GDPR) | Stays on the user's computer, unless the user pushes a project to a git server | - | Documents can contain names and student numbers, and saved versions contain the author's name and email address. The app says so before the first push. No tracking, and logs never contain document text | Analytics |
| Unit tests | `cargo test` and `flutter test` | Come with Rust and Flutter | Standard tools | - |
| Integration tests | Rust tests on complete sample projects, compared with the official `typst` command | 0.15.1 | Proves that projects stay portable | - |
| End-to-end tests | Flutter `integration_test`, operating the real app | Comes with Flutter | Works on all three systems | Tools per system |
| Logging and errors | Local log file, limited in size | - | Users can attach it to a GitHub issue themselves | Online crash reports |
| Load and budget | One user per computer; 0 euros per month | - | No server; GitHub Actions is free for public repos | - |
| License | Apache 2.0 | 2.0 | Same license as Typst | GPL 3.0 |

## Following Typst

- The Typst version is updated on purpose, in its own change, when a new stable version appears.
- Sample projects covering the whole Typst reference are compared with the official `typst` command of the same version in every test run.
- Edits on the page change only the code of the edited part. All other code stays exactly as it was.

## Automated test run

- One command runs everything: `scripts/test.sh`. It checks formatting and code quality and runs all tests. GitHub Actions and developers use the same command.
- It runs on every pull request into `developer` and `main`, on Linux, Windows and macOS. No extra services are needed.
- **Linux and Windows must pass** before merging, except in the last case below.
- Only GitHub's standard machines are used. These are free for public repos and do not use the account's included minutes. Larger machines cost money and are not used.
- **macOS fallback:** macOS machines are not always available on GitHub. If the macOS run does not start or finish, `scripts/test.sh` is run on the programmer's Mac and the result is put in the pull request. No merge without a passed macOS run, on GitHub or locally.
- **If GitHub runs nothing at all:** the local macOS run is enough to merge into `developer`. The programmer is told explicitly that this fallback is being proposed and why, and approves it each time. Linux and Windows are then noted as open in the pull request, and must pass before the phase is done.
- Speed targets are measured on the programmer's Mac, because GitHub machines vary too much.
- Never a self-hosted runner, because the repo is public.

## How it fits together

```mermaid
flowchart LR
    user([User])

    subgraph app[TypstWriter on the user's computer]
        subgraph ui[Interface: Flutter]
            code[Code editor, left]
            page[Page editor, right]
            tools[Toolbar, checks and guide builder]
        end
        bridge[flutter_rust_bridge]
        subgraph core[Core: Rust]
            doc[Document: Typst source and undo history]
            map[Page to code mapping]
            typst[Typst compiler]
            guides[Style guide loader]
            history[Version history: git2]
        end
    end

    subgraph disk[Project folder]
        files[Typst files, images and sources]
        guide[Style guide: Typst and CSL]
    end

    universe[(Typst Universe)]
    git[Git program on the computer]
    server[(Git server, such as GitHub)]
    export[Exports: PDF, PNG, SVG, HTML, bundle]

    user --> code
    user --> page
    user --> tools
    code -->|text edits| bridge
    page -->|clicks and edits| bridge
    tools -->|commands| bridge
    bridge --> doc
    bridge --> map
    map -->|edits as source changes| doc
    doc -->|source| typst
    guides -->|copies guide| guide
    bridge --> guides
    guide --> typst
    typst -->|pages, errors and check findings| bridge
    bridge -->|updates| ui
    doc <-->|open and save| files
    typst --> export
    bridge --> history
    history <-->|save, compare and restore| files
    history -->|push and pull when the user asks| git
    git <--> server
    universe -->|after user confirms| typst
```

## Rules for the code

- Only the Rust core changes the document. The interface sends edits and shows results.
- Restoring an older version saves the current state first, so nothing is lost. If a pull would cause a conflict, the app leaves the user's files unchanged and explains what to do.
- Compiling never blocks typing. If the source has an error, the last good page stays visible.
- Code for one system only lives in one folder, with a version for all three systems or a clear reason why not.

## To be proven in phases 1 and 2

These choices are not measured yet. If one fails, we discuss the alternative before building further.

- The speed and size targets in `mission.md` with Flutter and Typst together
- `re_editor` with a 30-page essay
- Building the Rust core into the app on all three systems
- The free test runs on GitHub for this account

## Exceptions to standard Typst

Each exception needs the programmer's approval before it is built.

| What | Why Typst cannot do it | What happens in other editors | Approved on |
|------|------------------------|-------------------------------|-------------|
| None yet | | | |
