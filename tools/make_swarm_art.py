"""Draws the two small textures of the locust swarm (LocustSwarm): a clump of insects in two frames, and an old plank.

    python tools/make_swarm_art.py        writes assets/swarm/locust_clump.png and old_plank.png (NumPy only)
"""

from __future__ import annotations

import math
import random
import struct
import zlib
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parent.parent / "assets/swarm"
BODIES = [(92, 78, 42), (110, 92, 50), (74, 66, 38), (120, 104, 64)]
WINGS = [(176, 164, 128), (150, 138, 104), (196, 184, 150)]


def save(path: Path, image: np.ndarray) -> None:
    high, wide, channels = image.shape
    rows = b"".join(b"\0" + image[y].tobytes() for y in range(high))
    chunk = lambda kind, data: struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    head = struct.pack(">IIBBBBB", wide, high, 8, 6 if channels == 4 else 2, 0, 0, 0)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", head) + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))


def polygon(image: np.ndarray, points: list[tuple[float, float]], colour: tuple[int, ...]) -> None:
    high, wide = image.shape[:2]
    ys, xs = np.mgrid[0:high, 0:wide]
    inside = np.zeros((high, wide), bool)
    for index in range(len(points)):
        (x0, y0), (x1, y1) = points[index - 1], points[index]
        crosses = (y0 > ys + 0.5) != (y1 > ys + 0.5)
        inside ^= crosses & (xs + 0.5 < (x1 - x0) * (ys + 0.5 - y0) / ((y1 - y0) or 1e-9) + x0)
    image[inside] = colour


def line(image: np.ndarray, start: tuple[float, float], end: tuple[float, float], colour: tuple[int, ...], thick: int) -> None:
    steps = int(max(abs(end[0] - start[0]), abs(end[1] - start[1])) * 2) + 1
    for step in range(steps + 1):
        x = start[0] + (end[0] - start[0]) * step / steps
        y = start[1] + (end[1] - start[1]) * step / steps
        half = thick / 2
        x0, x1, y0, y1 = round(x - half), round(x + half), round(y - half), round(y + half)
        image[max(y0, 0):max(y1, y0 + 1), max(x0, 0):max(x1, x0 + 1)] = colour


def clump() -> np.ndarray:
    random.seed(7)
    image = np.zeros((128, 256, 4), np.uint8)
    spots: list[tuple[float, float]] = []
    while len(spots) < 78:
        spot = (random.uniform(9, 119), random.uniform(9, 119))
        if all((spot[0] - other[0]) ** 2 + (spot[1] - other[1]) ** 2 > 9.5 ** 2 for other in spots):
            spots.append(spot)
    for x, y in spots:
        angle = random.uniform(-0.5, 0.5)
        size = random.uniform(4.0, 8.5)
        body, wing = random.choice(BODIES) + (255,), random.choice(WINGS) + (255,)
        dx, dy = math.cos(angle), math.sin(angle)
        nx, ny = -dy, dx
        for frame in (0, 1):
            cx = x + 128 * frame
            reach = size * (0.95 if frame == 0 else -0.55)
            polygon(image, [(cx + dx * size * 0.25, y + dy * size * 0.25),
                            (cx - dx * size * 0.9 + nx * reach, y - dy * size * 0.9 + ny * reach),
                            (cx - dx * size * 0.5, y - dy * size * 0.5)], wing)
            line(image, (cx - dx * size, y - dy * size), (cx + dx * size, y + dy * size), body, 2)
            line(image, (cx - dx * size * 0.2, y - dy * size * 0.2),
                 (cx - dx * size * 0.9 - nx * 2.6, y - dy * size * 0.9 - ny * 2.6), body, 1)
    return image


def plank() -> np.ndarray:
    dice = np.random.default_rng(3)
    ys, xs = np.mgrid[0:32, 0:128].astype(float)
    grain = 0.5 + 0.18 * np.sin(ys * 1.7 + np.sin(xs * 0.05) * 2.2) + 0.12 * np.sin(ys * 4.1 + xs * 0.02) + dice.uniform(-0.09, 0.09, ys.shape)
    image = np.stack([92 + 46 * grain, 86 + 42 * grain, 76 + 36 * grain], axis=2)
    image[[0, 31]] *= 0.55
    for x, y in ((22, 12), (71, 20), (104, 9)):
        knot = ((xs - x) / 3.5) ** 2 + ((ys - y) / 2.5) ** 2
        image[knot < 1.0] = (58, 50, 42)
        image[knot < 0.2] = (30, 26, 22)
    for x in (5, 122):
        for y in (10, 21):
            image[y:y + 2, x:x + 2] = (70, 40, 24)
            image[y + 2:y + 6, x] *= 0.75
    return image.clip(0, 255).astype(np.uint8)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    save(OUT / "locust_clump.png", clump())
    save(OUT / "old_plank.png", plank())
