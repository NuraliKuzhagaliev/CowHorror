#!/usr/bin/env python3
"""Run a skill script in headless Blender and print only its JSON result.

Host-side (system Python 3.9+, no bpy). The only process it starts is Blender itself.
Blender is found via: $BLENDER_EXE > PATH > standard Windows/macOS/Linux install dirs (newest wins).

Usage:
  python run_in_blender.py --list
  python run_in_blender.py --which          # print the Blender path it would use
  python run_in_blender.py --tool qa_check -- --help
  python run_in_blender.py --blend FILE --tool qa_check --require-pass -- --objects Chair
  python run_in_blender.py --empty --tool terrain -- --size 400 --save out.blend
  python run_in_blender.py [--blend FILE] [--user-prefs] SCRIPT.py [-- script args]
  python run_in_blender.py --expr "import bpy; print(bpy.app.version_string)"
Exit codes: 0 ran, 1 execution failed, 2 invalid request or Blender unavailable,
3 --require-pass was requested and the last result did not have pass=true.
"""
import argparse
from collections import deque
import glob
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

MARK = "@@JSON@@"


def catalog():
    """Installed headless tools: scripts/*.py of sibling skills that ship the shared _bpyx.py helper."""
    root = Path(__file__).absolute().parents[2]
    tools = {}
    for path in sorted(root.glob("blender-*/scripts/*.py")):
        if path.name.startswith("_") or path.stem == "run_in_blender":
            continue
        if not (path.parent / "_bpyx.py").is_file():
            continue  # not part of this tool suite
        if path.stem in tools:
            raise ValueError(f"ambiguous tool {path.stem}: use a script path")
        tools[path.stem] = path
    return tools


def _ver(path):
    m = re.search(r"(\d+)\.(\d+)", path)
    return (int(m.group(1)), int(m.group(2))) if m else (0, 0)


def _windows_patterns():
    pats = [
        r"C:\Program Files\Blender Foundation\Blender *\blender.exe",
        os.path.expandvars(r"%LOCALAPPDATA%\Programs\Blender Foundation\Blender *\blender.exe"),
    ]
    for drive in "CDEFG":  # Steam libraries on any common drive
        pats.append(drive + r":\SteamLibrary\steamapps\common\Blender\blender.exe")
        pats.append(drive + r":\Program Files (x86)\Steam\steamapps\common\Blender\blender.exe")
    return pats


def find_blender():
    env = os.environ.get("BLENDER_EXE")
    if env and os.path.isfile(env):
        return env
    hit = shutil.which("blender") or shutil.which("blender.exe")
    if hit:
        return hit
    if sys.platform == "win32":
        pats = _windows_patterns()
    elif sys.platform == "darwin":
        pats = ["/Applications/Blender*.app/Contents/MacOS/Blender",
                os.path.expanduser("~/Applications/Blender*.app/Contents/MacOS/Blender")]
    else:
        pats = ["/usr/bin/blender", "/opt/blender*/blender", "/snap/bin/blender",
                os.path.expanduser("~/blender*/blender")]
    found = [p for pat in pats for p in glob.glob(pat) if os.path.isfile(p)]
    return max(found, key=_ver) if found else None


def unmangle(arg):
    """Undo Git Bash (MSYS) path rewriting, so no MSYS_NO_PATHCONV prefix is needed.

    MSYS turns a one-part blend-relative path `//out.png` into `/out.png`; every real
    Unix-style absolute path is already rewritten to `C:/...`, so a leftover `/name` can
    only have been `//name`. With MSYS_NO_PATHCONV=1 set anyway,
    `/c/Users/...` arrives untouched, so it becomes `C:/Users/...`.
    """
    if not os.environ.get("MSYSTEM") or not isinstance(arg, str):
        return arg
    m = re.match(r"^/([A-Za-z])/(.*)$", arg)
    if m:
        return f"{m.group(1).upper()}:/{m.group(2)}"
    if re.match(r"^/[^/]", arg):
        return "/" + arg
    return arg


def argument_parser():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0], allow_abbrev=False)
    scene = parser.add_mutually_exclusive_group()
    scene.add_argument("--blend", metavar="FILE")
    scene.add_argument("--empty", action="store_true", help="start without the factory cube, camera or light")
    parser.add_argument("--user-prefs", action="store_true")
    parser.add_argument("--require-pass", action="store_true", help="exit 3 unless the final check returns pass=true")
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--list", action="store_true", help="list installed headless tools without launching Blender")
    mode.add_argument("--tool", metavar="NAME", help="run an installed tool by name (use -- --help for JSON options)")
    mode.add_argument("--which", action="store_true", help="print the Blender executable path")
    mode.add_argument("--expr", help="run a Python expression")
    mode.add_argument("script", metavar="SCRIPT.py", nargs="?", help="skill script to run")
    return parser


def main():
    argv = sys.argv[1:]
    end = argv.index("--") if "--" in argv else len(argv)
    parser = argument_parser()
    args = parser.parse_args(argv[:end])
    if args.empty and args.user_prefs:
        parser.error("--empty uses factory settings and cannot be combined with --user-prefs")
    rest = [unmangle(arg) for arg in argv[end + 1:]]
    if args.list or args.tool is not None:
        try:
            tools = catalog()
        except ValueError as exc:
            print(json.dumps({"ok": False, "error": str(exc)}))
            return 2
        if args.list:
            print(json.dumps({"ok": True, "tools": {name: p.parents[1].name for name, p in tools.items()}}))
            return 0
        if args.tool not in tools:
            print(json.dumps({"ok": False, "error": f"Unknown headless tool {args.tool!r}. Check --list."}))
            return 2
        args.script = str(tools[args.tool])
    exe = find_blender()
    if not exe:
        print(json.dumps({"ok": False, "error": "Blender not found; set BLENDER_EXE to the full path of blender.exe"}))
        return 2
    if args.which:
        print(exe)
        return 0
    cmd = [exe, "-b", "--disable-autoexec"]   # never auto-run scripts embedded in .blend files
    if not args.user_prefs:
        cmd.append("--factory-startup")
    if args.blend:
        cmd.append(unmangle(args.blend))
    cmd += ["--python-exit-code", "1"]
    if args.empty:
        cmd += ["--python-expr", "import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)"]
    if args.expr is not None:
        cmd += ["--python-expr", args.expr]
    else:
        cmd += ["-P", unmangle(args.script)]
    cmd += ["--"] + rest
    try:
        # Keep a bounded diagnostic tail and forward each completed record immediately.
        with subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                              encoding="utf-8", errors="replace") as process:
            return _forward(process, args)
    except OSError as exc:
        print(json.dumps({"ok": False, "error": f"Blender process error: {exc}"}))
        return 2


def _forward(process, args):
    tail = deque(maxlen=15)
    free_text = [] if args.expr is not None else None
    noise = ("Blender ", "Read prefs", "Read blend", "Blender quit", "Color management")
    last = None
    failed = False
    for raw in process.stdout:
        line = raw.rstrip("\r\n")
        if not line.startswith(MARK):
            if line:
                tail.append(line[-1000:])
                if free_text is not None and not line.startswith(noise):
                    free_text.append(line)
            continue
        payload = line[len(MARK):]
        try:
            last = json.loads(payload)
            if not isinstance(last, dict):
                raise ValueError("expected an object")
        except ValueError:
            last = {"ok": False, "error": "Expected a JSON object after @@JSON@@", "line": payload[:200]}
            payload = json.dumps(last)
        failed |= last.get("ok") is False
        print(payload, flush=True)
    code = process.wait()
    if free_text is not None and last is None:
        print("\n".join(free_text))
    if code and (last is None or last.get("ok") is not False):
        print(json.dumps({"ok": False, "returncode": code, "log_tail": list(tail)}))
    if code or failed:
        return 1
    if last is None and args.expr is None:
        print(json.dumps({"ok": False, "error": "Script emitted no @@JSON@@ result",
                          "log_tail": list(tail)[-8:]}))
        return 1
    if args.require_pass and (not last or last.get("pass") is not True):
        return 3
    return 0


if __name__ == "__main__":
    sys.exit(main())
