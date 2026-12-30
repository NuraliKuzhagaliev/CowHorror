"""The friends (and the one more) as the lens under the bridge had them: small, warm, dark and grainy.

Usage:
    python tools/make_team_photo.py CUTS_FOLDER

CUTS_FOLDER holds cut_0.png .. cut_5.png of tools/capture_team_photo.tscn (four heroes, Arman, the one more). Writes
assets/items/photos/people/person_0.png .. person_5.png, which game/evidence/team_photo.gd puts into IMG_0028.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path("assets/items/photos/people")
# The cuts are 260 pixels for 2.15 m; in the picture somebody 1.8 m tall is 92 high.
SCALE = 92.0 / 1.8 * 2.15 / 260.0
ONE_MORE = 5
# The evening is behind them: little light, warm, and the shadows of that lens are red-brown.
LIGHT = np.array([0.62, 0.45, 0.38])
# His head has no colour of its own.
PALE = np.array([0.86, 0.76, 0.72])
SHADOW = np.array([26.0, 13.0, 15.0])
GRAIN = 4.0


def main() -> None:
    rng = np.random.default_rng(28)
    OUT.mkdir(parents=True, exist_ok=True)
    for index in range(6):
        cut = Image.open(Path(sys.argv[1]) / f"cut_{index}.png").convert("RGBA")
        scale = SCALE * (0.98 if index == ONE_MORE else 1.0)
        small = cut.resize((round(cut.width * scale), round(cut.height * scale)), Image.Resampling.BOX)
        pixels = np.asarray(small).astype(float)
        colour = pixels[..., :3] * LIGHT + SHADOW + rng.normal(0.0, GRAIN, pixels.shape[:2])[..., None]
        if index == ONE_MORE:
            colour = pixels[..., :3] * PALE + SHADOW * 0.6 + rng.normal(0.0, GRAIN, pixels.shape[:2])[..., None]
        made = np.dstack([np.clip(colour, 0, 255), pixels[..., 3]]).astype(np.uint8)
        picture = Image.fromarray(made, "RGBA")
        picture.crop(picture.getbbox()).save(OUT / f"person_{index}.png")


if __name__ == "__main__":
    main()
