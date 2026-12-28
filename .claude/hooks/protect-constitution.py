"""PreToolUse hook: blocks replacing a whole constitution file. Editing lines stays possible."""
import json
import re
import sys
from pathlib import Path

NAMES = {"mission.md", "tech-stack.md", "roadmap.md"}

# "> file", ">| file" and "tee file" replace a file. ">> file" and "tee -a file" only add to it.
REPLACES = re.compile(r"""(?:(?<!>)>\|?(?!>)|\btee\s+(?!-a\b|--append\b))\s*["']?([^\s"'|;&<>()]+)""")


def is_filled_constitution_file(target, cwd):
    path = Path(cwd, target)
    return (
        path.name in NAMES
        and path.parent.name == "spec"
        and path.is_file()
        and path.stat().st_size > 0
    )


def main():
    data = json.load(sys.stdin)
    tool_input = data.get("tool_input", {})
    if data.get("tool_name") == "Write":
        targets = [tool_input.get("file_path", "")]
    else:
        targets = REPLACES.findall(tool_input.get("command", ""))

    for target in targets:
        if is_filled_constitution_file(target, data.get("cwd") or "."):
            reason = (
                f"spec/{Path(target).name} is part of the constitution and is never replaced as a whole. "
                "Show the programmer each change as old → new with a reason, and after approval "
                "change only those lines with the Edit tool. Do not work around this block."
            )
            print(json.dumps({"hookSpecificOutput": {
                "hookEventName": "PreToolUse",
                "permissionDecision": "deny",
                "permissionDecisionReason": reason,
            }}))
            return


main()
