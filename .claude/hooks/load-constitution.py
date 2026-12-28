"""SessionStart hook: puts the mission, the current phase and the tech stack in Claude's context."""
import json
import re
import subprocess
import sys
from pathlib import Path

# Claude Code does not load hook output above 10,000 characters in full.
LIMIT = 9000


def project_root(cwd):
    """The checkout Claude works in, so a worktree loads its own version."""
    result = subprocess.run(
        ["git", "-C", cwd, "rev-parse", "--show-toplevel"], capture_output=True, text=True
    )
    return Path(result.stdout.strip() if result.returncode == 0 else cwd)


def current_phase(roadmap):
    """The first phase that is not done, the same one yannick-spec picks."""
    phases = re.findall(r"^## Phase .*?(?=^## |\Z)", roadmap, re.M | re.S)
    if not phases:
        return "No phases found. Read spec/roadmap.md."
    for phase in phases:
        if not re.search(r"^Status:\s*done\b", phase, re.M | re.I):
            return phase.strip()
    return "Every phase in spec/roadmap.md is done."


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    spec = project_root(json.load(sys.stdin).get("cwd") or ".") / "spec"
    if not spec.is_dir():
        return

    # Most important first: what does not fit is replaced by a pointer.
    sources = [
        ("spec/mission.md", "mission.md", str),
        ("current phase from spec/roadmap.md", "roadmap.md", current_phase),
        ("spec/tech-stack.md", "tech-stack.md", str),
    ]
    used = 0
    for title, name, select in sources:
        path = spec / name
        if not path.is_file():
            text = f"=== {title} ===\nMissing: spec/{name} does not exist."
        else:
            text = f"=== {title} ===\n{select(path.read_text(encoding='utf-8')).strip()}"
            if used + len(text) > LIMIT:
                text = f"=== {title} ===\nToo long to load here. Read spec/{name} before working."
        used += len(text)
        print(text + "\n")


main()
