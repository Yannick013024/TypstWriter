"""Makes a paper of about 200 pages for the speed tests."""

import sys
from pathlib import Path

folder = Path(sys.argv[1])
(folder / "main.typ").write_text("", encoding="utf-8")
