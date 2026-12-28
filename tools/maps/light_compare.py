"""Lays the pictures of two runs of light_views side by side: before left, after right, the numbers under each.

python tools/maps/light_compare.py BEFORE_FOLDER AFTER_FOLDER OUT.png [ONLY,ONLY]
Each folder holds the pictures and the printed lines of the run (any *.log or *.txt in it with 'VIEW name ...').
"""
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw

# What each kind of place should come to (luma 0-255 of the ground band).
GOALS = {
    "open night ground": (18, 30), "under a lamp": (60, 90), "station roof": (80, 110), "unlit room": (6, 12), "tunnel": (2, 5),
}
KIND = {
    "03": "open night ground", "04": "station roof", "08": "under a lamp", "13": "open night ground", "14": "open night ground",
    "15": "unlit room", "20": "tunnel",
}


def numbers(folder: Path) -> dict:
    found = {}
    for log in sorted([*folder.glob("*.log"), *folder.glob("*.txt")]):
        for line in log.read_text(encoding="utf-8", errors="replace").splitlines():
            match = re.match(r"VIEW (\S+) (.*)", line.strip())
            if match:
                found[match.group(1)] = dict(re.findall(r"(\w+)=([\d.]+)", match.group(2)))
    return found


def main() -> None:
    before, after, out = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
    only = sys.argv[4].split(",") if len(sys.argv) > 4 else []
    old, new = numbers(before), numbers(after)
    names = [p.stem for p in sorted(after.glob("*.png")) if (before / p.name).exists()]
    names = [n for n in names if not only or n.split("_")[0] in only or n in only]
    width, height, text = 640, 360, 26
    sheet = Image.new("RGB", (width * 2, (height + text) * max(len(names), 1)), (40, 40, 44))
    draw = ImageDraw.Draw(sheet)
    print(f"{'view':<20}{'ground':>14}{'goal':>10}{'sky':>12}{'burnt %':>14}{'gpu ms':>16}")
    for row, name in enumerate(names):
        top = row * (height + text)
        for side, folder in enumerate((before, after)):
            sheet.paste(Image.open(folder / f"{name}.png").convert("RGB"), (side * width, top))
        a, b = old.get(name, {}), new.get(name, {})
        for side, values in enumerate((a, b)):
            label = "  ".join(f"{k} {values.get(k, '-')}" for k in ("ground", "sky", "all", "burnt", "gpu", "draws", "shadow"))
            draw.text((side * width + 6, top + height + 6), f"{name}  {label}", fill=(230, 230, 220))
        goal = GOALS.get(KIND.get(name.split("_")[0], ""), None)

        def pair(key: str) -> str:
            return f"{a.get(key, '-')} > {b.get(key, '-')}"
        print(f"{name:<20}{pair('ground'):>14}{(f'{goal[0]}-{goal[1]}' if goal else ''):>10}{pair('sky'):>12}{pair('burnt'):>14}{pair('gpu'):>16}")
    sheet.save(out)


if __name__ == "__main__":
    main()
