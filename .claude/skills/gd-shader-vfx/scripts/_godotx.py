"""Minimal helpers for shader_check.py (stdlib only, Python 3.9+).

Trimmed from EL4CTEO/godot-skills 1.1.2 (MIT): only what shader_check.py uses.
It finds the Godot executable, runs it headless with fixed arguments (no shell), and prints one JSON object.
No network access, no eval/exec of text, no writes except what shader_check.py does (one temp file).
"""
import glob
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys


def emit(obj, code=None):
    """Print one compact JSON object and optionally exit."""
    print(json.dumps(obj, separators=(",", ":"), ensure_ascii=False, default=str))
    if code is not None:
        sys.exit(code)


def _candidates():
    for k in ("GODOT_EXE", "GODOT", "GODOT_BIN"):
        if os.environ.get(k):
            yield os.environ[k]
    for n in ("godot", "godot4"):
        p = shutil.which(n)
        if p:
            yield p
    pats = []
    if os.name == "nt":
        # CowHorror: D:\godot\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe
        for base in ("D:/godot", "C:/godot", "C:/Program Files/Godot"):
            pats += [f"{base}/Godot_v4*.exe", f"{base}/*/Godot_v4*.exe"]
    found = []
    for pat in pats:
        found += glob.glob(pat)

    def key(p):
        v = re.findall(r"v(\d+)\.(\d+)(?:\.(\d+))?", p)
        ver = tuple(int(x or 0) for x in v[-1]) if v else (0, 0, 0)
        return (ver, "console" in p.lower())

    for p in sorted(found, key=key, reverse=True):
        if "template" not in p.lower():
            yield p


def find_godot():
    """Return the path of a Godot 4 executable, or None. GODOT_EXE overrides discovery."""
    for p in _candidates():
        if p and os.path.isfile(p):
            p = os.path.normpath(p)
            if os.name == "nt" and not p.lower().endswith("_console.exe"):
                con = p[:-4] + "_console.exe"
                if os.path.isfile(con):
                    return con  # console build: stdout and stderr are captured reliably
            return p
    return None


def godot_or_exit():
    exe = find_godot()
    if not exe:
        emit({"ok": False, "error": "Godot not found; set GODOT_EXE to the Godot 4.7 console executable"}, 2)
    return exe


def find_project(start="."):
    """Walk up from start to the folder holding project.godot."""
    p = pathlib.Path(start).resolve()
    if p.is_file():
        p = p.parent
    for d in (p, *p.parents):
        if (d / "project.godot").is_file():
            return d
    return None


def project_or_exit(start="."):
    d = find_project(start)
    if not d:
        emit({"ok": False, "error": f"no project.godot at or above {start}"}, 2)
    return d


def run(args, project=None, timeout=600, headless=True, exe=None):
    """Run Godot. Returns dict(rc, out, err). Adds --headless and --path <project>."""
    exe = exe or godot_or_exit()
    cmd = [exe] + (["--headless"] if headless else []) + (["--path", str(project)] if project else []) + list(args)
    try:
        # stdin=DEVNULL: a debugger prompt or any read can never block an agent's run
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, encoding="utf-8", errors="replace",
                           stdin=subprocess.DEVNULL)
        return {"rc": p.returncode, "out": p.stdout, "err": p.stderr, "cmd": cmd}
    except subprocess.TimeoutExpired as e:
        out = e.stdout.decode("utf-8", "replace") if isinstance(e.stdout, bytes) else (e.stdout or "")
        return {"rc": -1, "out": out, "err": f"timeout after {timeout}s", "cmd": cmd}


def res_path(project, path):
    """Absolute/relative file path -> res:// path (unchanged if already res://)."""
    if str(path).startswith("res://"):
        return str(path)
    rel = pathlib.Path(path).resolve().relative_to(pathlib.Path(project).resolve())
    return "res://" + rel.as_posix()


def runner(script_file, name):
    """Absolute path of a GDScript helper shipped next to script_file (pass __file__)."""
    return str(pathlib.Path(script_file).resolve().parent / name)
