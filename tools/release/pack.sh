#!/bin/bash
# Packs an exported build for a release: pack.sh WINDOWS_FOLDER MAC_ZIP VERSION OUT
#   WINDOWS_FOLDER holds one folder, CowHorror, with the exe, the pck, the Steam files and the notes.
# Beside the whole game it makes the small packs without the engine, and engine_*.txt that say which engine a pack needs:
# the updaters (CowHorror.bat, CowHorror_mac.command) take the small one when the player's engine is the right one.
set -e
WIN="$(cd "$1" && pwd)"; MAC="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"; VERSION="$3"
HERE="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$4"; OUT="$(cd "$4" && pwd)"
TAR=/c/Windows/System32/tar.exe
[ -n "$VERSION" ] && [ -f "$WIN/CowHorror/CowHorror.pck" ] && [ -f "$MAC" ] || { echo "Nothing to pack"; exit 1; }

printf '%s\n' "$VERSION" > "$OUT/version.txt"
(cd "$WIN/CowHorror" && cat CowHorror.exe *.dll | md5sum | cut -c1-32) > "$OUT/engine_windows.txt"
cp "$OUT/engine_windows.txt" "$WIN/CowHorror/engine.txt"
cp "$OUT/version.txt" "$WIN/CowHorror/version.txt"
(cd "$WIN" && "$TAR" -a -cf "$(cygpath -w "$OUT/CowHorror_windows.zip")" CowHorror)
(cd "$WIN" && "$TAR" -a -cf "$(cygpath -w "$OUT/CowHorror_windows_game.zip")" --exclude '*.exe' --exclude '*.dll' CowHorror)

cp "$MAC" "$OUT/CowHorror_mac.zip"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
unzip -q "$MAC" -d "$TMP"
# Every export signs the Mac files anew, so their bytes always differ: the engine is told by its version, the Steam files it
# was built with and the sizes of the app's files.
{ cat "$APPDATA/Godot/export_templates/"*/version.txt; git -C "$HERE" rev-parse HEAD:addons/godotsteam
  (cd "$TMP/CowHorror.app/Contents" && find . -type f ! -name CowHorror.pck ! -path './_CodeSignature/*' -printf '%p %s\n' | LC_ALL=C sort)
} | md5sum | cut -c1-32 > "$OUT/engine_mac.txt"
(cd "$TMP/CowHorror.app/Contents/Resources" && "$TAR" -a -cf "$(cygpath -w "$OUT/CowHorror_mac_game.zip")" CowHorror.pck)

cp "$HERE/CowHorror.bat" "$HERE/CowHorror_mac.command" "$OUT/"
ls -l "$OUT" | awk 'NR>1 {printf "%8.1f MB  %s\n", $5/1048576, $9}'
