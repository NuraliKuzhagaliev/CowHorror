"""Measure how far the PS1 warp moves the picture, in pixels of the 640x360 frame.

Works on captures made with `capture_psx_warp.tscn -- --probe`: every texture is a coarse
black-and-white checker, so the picture is made of sharp edges. For each edge pixel of a preset's
frame, the distance to the nearest edge pixel of the reference frame (the effect off) is how far
the effect moved that edge on screen (a chamfer distance; it measures the visible, perpendicular
shift and is not fooled by long straight edges the way block matching is).

The walk series (camera stepping 15 cm along the ground) is also summed up: if the shift stays
small in every step, the ground cannot crawl more than that between two steps.

Usage: python tools/psx_warp/measure.py <capture_dir> <reference_preset> <preset> [<preset> ...]
Output columns per preset: mean / p95 / p99 / max shift of edge pixels in pixels.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

EDGE = 60.0  # grey-level jump between neighbours that counts as a checker edge
MARGIN = 4  # pixels at the frame border are skipped (edges leave and enter the frame there)


def edges(path: Path) -> np.ndarray:
    grey = np.asarray(Image.open(path).convert("L"), dtype=np.float32)
    jump = np.zeros_like(grey)
    jump[:, 1:] = np.maximum(jump[:, 1:], np.abs(grey[:, 1:] - grey[:, :-1]))
    jump[1:, :] = np.maximum(jump[1:, :], np.abs(grey[1:, :] - grey[:-1, :]))
    mask = jump > EDGE
    mask[:MARGIN], mask[-MARGIN:], mask[:, :MARGIN], mask[:, -MARGIN:] = False, False, False, False
    return mask


def shift(reference: np.ndarray, test: np.ndarray) -> np.ndarray:
    """Distance in pixels from each edge pixel of `test` to the nearest edge pixel of `reference`."""
    if not reference.any() or not test.any():
        return np.zeros(1)
    distance = ndimage.distance_transform_edt(~reference)
    return distance[test]


def summary(values: np.ndarray) -> str:
    return (
        f"{values.mean():6.2f} /{np.percentile(values, 95):5.1f} /"
        f"{np.percentile(values, 99):5.1f} /{values.max():5.1f}"
    )


def main() -> None:
    folder = Path(sys.argv[1])
    reference, presets = sys.argv[2], sys.argv[3:]
    shots = sorted({p.name.split("__", 1)[1][:-4] for p in folder.glob(f"{reference}__*.png")})
    print(f"{'shot':<12}" + "".join(f"{p:>28}" for p in presets))
    print(f"{'':<12}" + "".join(f"{'mean / p95 / p99 / max px':>28}" for _ in presets))
    for shot in shots:
        ref = edges(folder / f"{reference}__{shot}.png")
        line = f"{shot:<12}"
        for preset in presets:
            line += f"{summary(shift(ref, edges(folder / f'{preset}__{shot}.png'))):>28}"
        print(line)
    walk = [s for s in shots if s.startswith("walk_")]
    if not walk:
        return
    print(f"\nwalk series ({len(walk)} steps of 15 cm), all edge pixels together:")
    for preset in presets:
        values = np.concatenate([shift(edges(folder / f"{reference}__{w}.png"), edges(folder / f"{preset}__{w}.png"))
                                 for w in walk])
        print(f"  {preset:<12}{summary(values)}")


if __name__ == "__main__":
    main()
