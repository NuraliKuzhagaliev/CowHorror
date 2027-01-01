#!/bin/bash
# Compares every scene of an exported build with the project: check_pack.sh GODOT BUILD.pck [PROJECT]
# Anything printed under "not as in the project" means the build holds old scenes. Before every export for a release:
#   rm -rf PROJECT/.godot/exported
HERE="$(cd "$(dirname "$0")" && pwd)"; GODOT="$1"; PACK="$(cygpath -m "$(realpath "$2")")"; PROJECT="${3:-$HERE/../..}"
[ -s "$2" ] || { echo "No such build: $2"; exit 2; }
mkdir -p "$PROJECT/.godot"; TMP="$(mktemp -d -p "$PROJECT/.godot")"; trap 'rm -rf "$TMP"' EXIT
OUT="$(cygpath -m "$TMP")"; SCRIPT="$(cygpath -m "$HERE/scene_state.gd")"
# The Steam library is looked for beside the engine: without it some scripts of the build cannot be read.
cp "$(dirname "$GODOT")"/*.exe "$PROJECT"/addons/godotsteam/win64/*.dll "$TMP/"; echo 480 > "$TMP/steam_appid.txt"
"$GODOT" --headless --path "$PROJECT" -s "$SCRIPT" -- "$OUT/project.txt" > "$TMP/a.log" 2>&1 &
(cd "$TMP" && "./$(basename "$GODOT")" --headless --main-pack "$PACK" -s "$SCRIPT" -- "$OUT/build.txt" > "$TMP/b.log" 2>&1) &
wait
[ -s "$TMP/project.txt" ] && [ -s "$TMP/build.txt" ] || { echo "Nothing to compare"; tail -5 "$TMP/a.log" "$TMP/b.log"; exit 2; }
# These four are written otherwise by every export and change nothing that is seen (the sandbox, and a HUD as large as the screen).
LEFT="$(diff "$TMP/project.txt" "$TMP/build.txt" | grep '^[<>]' | grep -vE 'CodeLock1\.hint_keys|UI/Hud\.grow_|hud\.tscn \.\.anchors_preset')"
if [ -n "$LEFT" ]; then echo "not as in the project:"; echo "$LEFT" | head -40; exit 1; fi
echo "The build holds the $(grep -c ' \. : ' "$TMP/project.txt") scenes of the project."
