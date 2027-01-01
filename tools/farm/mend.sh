#!/bin/bash
# The artist's files (by default the ones this work began with, out of git) -> the game's. From the project's root:
#   bash tools/farm/mend.sh [FOLDER_WITH_HIS_FILES]
set -e
FIRST=7c35f5bf
HIS="$1"
if [ -z "$HIS" ]; then
  HIS="$(mktemp -d)"
  for file in env_farm env_farm_gore; do
    git show "$FIRST:assets/farm/models/$file.glb" | git lfs smudge > "$HIS/$file.glb"
  done
fi
HIS="$(cygpath -m "$HIS" 2>/dev/null || echo "$HIS")"
for file in env_farm env_farm_gore; do
  PYTHONPATH=tools/farm python tools/farm/mend_farm.py "$HIS/$file.glb" "assets/farm/models/$file.glb"
done
