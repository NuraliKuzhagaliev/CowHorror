#!/usr/bin/env python3
"""Stamps the build that is about to be exported: the date and the commit, shown in the corner of the main menu.

    python tools/stamp_version.py            before the export: writes build_version.txt into the project
    python tools/stamp_version.py --clear    after the export: takes it away again (a checkout calls itself "dev")

The export presets include *.txt, so the file goes into the .pck. A "+" after the commit means that tracked files had
changes that were not committed. The file is not in git.
"""

import datetime
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
STAMP = ROOT / "build_version.txt"


def git(*args: str) -> str:
    return subprocess.run(["git", "-C", str(ROOT), *args], check=True, capture_output=True, text=True).stdout.strip()


def main() -> int:
    if sys.argv[1:] == ["--clear"]:
        STAMP.unlink(missing_ok=True)
        print("stamp removed")
        return 0
    if sys.argv[1:]:
        print(__doc__, file=sys.stderr)
        return 2
    commit = git("rev-parse", "--short=7", "HEAD")
    changed = "+" if git("status", "--porcelain", "--untracked-files=no") else ""
    line = f"{datetime.date.today().isoformat()} {commit}{changed}"
    STAMP.write_text(line + "\n", encoding="utf-8", newline="\n")
    print(f"stamped: {line}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
