"""Small painting tools for make_hero_looks.py: PNG in and out, masks, filters, colour ramps. NumPy and ffmpeg only."""

from __future__ import annotations

import struct
import subprocess
import zlib
from collections.abc import Sequence
from pathlib import Path

import numpy as np

Point = tuple[float, float]
LUMA = np.array([0.3, 0.55, 0.15])
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47


def load(path: Path) -> np.ndarray:
    """A picture as floats 0..1, three channels."""
    size = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "stream=width,height", "-of", "csv=p=0", str(path)],
        capture_output=True, check=True, text=True,
    ).stdout.strip().split(",")
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(path), "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True, check=True,
    ).stdout
    return np.frombuffer(raw, np.uint8).reshape(int(size[1]), int(size[0]), 3) / 255.0


def save(path: Path, image: np.ndarray) -> None:
    """With a palette when 256 colours are enough: such a file is a fraction of the size."""
    pixels = (np.clip(image, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)
    high, wide, _ = pixels.shape
    colours, index = np.unique(pixels.reshape(-1, 3), axis=0, return_inverse=True)
    has_palette = len(colours) <= 256
    rows = index.reshape(high, wide).astype(np.uint8) if has_palette else pixels
    packed = zlib.compress(b"".join(b"\0" + rows[y].tobytes() for y in range(high)), 9)

    def chunk(kind: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    head = struct.pack(">IIBBBBB", wide, high, 8, 3 if has_palette else 2, 0, 0, 0)
    palette = chunk(b"PLTE", colours.tobytes()) if has_palette else b""
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", head) + palette + chunk(b"IDAT", packed) + chunk(b"IEND", b""))


def hexes(colours: str) -> np.ndarray:
    return np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in colours.split()]) / 255.0


def luma(image: np.ndarray) -> np.ndarray:
    return image @ LUMA


def polygon(shape: tuple[int, int], points: Sequence[Point]) -> np.ndarray:
    inside = np.zeros(shape, bool)
    corner = np.floor(np.min(points, axis=0)).astype(int).clip(0)
    end = np.ceil(np.max(points, axis=0)).astype(int).clip(0)
    box = inside[corner[1]:end[1], corner[0]:end[0]]
    ys, xs = np.mgrid[corner[1]:corner[1] + box.shape[0], corner[0]:corner[0] + box.shape[1]] + 0.5
    for index in range(len(points)):
        (x0, y0), (x1, y1) = points[index - 1], points[index]
        box ^= ((y0 > ys) != (y1 > ys)) & (xs < (x1 - x0) * (ys - y0) / ((y1 - y0) or 1e-9) + x0)
    return inside


def rect(shape: tuple[int, int], x0: int, y0: int, x1: int, y1: int) -> np.ndarray:
    mask = np.zeros(shape, bool)
    mask[y0:y1, x0:x1] = True
    return mask


def ellipse(shape: tuple[int, int], x: float, y: float, rx: float, ry: float) -> np.ndarray:
    """1 in the middle, 0 on the rim and outside."""
    ys, xs = np.mgrid[0:shape[0], 0:shape[1]] + 0.5
    return np.clip(1.0 - np.hypot((xs - x) / rx, (ys - y) / ry), 0.0, 1.0)


def blur(values: np.ndarray, sigma: float) -> np.ndarray:
    """Gaussian, the edges held."""
    reach = max(1, int(sigma * 3.0))
    kernel = np.exp(-0.5 * (np.arange(-reach, reach + 1) / sigma) ** 2)
    kernel /= kernel.sum()
    out = values.astype(float)
    for axis in (0, 1):
        pad = [(0, 0)] * out.ndim
        pad[axis] = (reach, reach)
        wide = np.pad(out, pad, mode="edge")
        out = sum(k * np.take(wide, np.arange(i, i + out.shape[axis]), axis) for i, k in enumerate(kernel))
    return out


def blur_in(values: np.ndarray, mask: np.ndarray, sigma: float) -> np.ndarray:
    """Blurred with the pixels of the mask only: nothing from outside it leaks in."""
    weight = blur(mask.astype(float), sigma)
    return blur(np.where(mask, values, 0.0), sigma) / np.maximum(weight, 1e-4)


def fill(values: np.ndarray, holes: np.ndarray, good: np.ndarray) -> np.ndarray:
    """The holes get what is round them, a wide one from further away."""
    out, left = values.copy(), holes.copy()
    for sigma in (3.0, 8.0, 20.0, 48.0):
        near = left & (blur(good.astype(float), sigma) > 0.12)
        out[near] = blur_in(values, good, sigma)[near]
        left &= ~near
        if not left.any():
            break
    # No seam where one reach ends and the next begins.
    return np.where(holes, blur_in(out, good | (holes & ~left), 2.5), out)


def grow(mask: np.ndarray, steps: int = 1) -> np.ndarray:
    out = mask.copy()
    for _ in range(steps):
        wide = np.pad(out, 1)
        out = wide[1:-1, 1:-1] | wide[:-2, 1:-1] | wide[2:, 1:-1] | wide[1:-1, :-2] | wide[1:-1, 2:]
    return out


def bilateral(values: np.ndarray, mask: np.ndarray, reach: int, tolerance: float) -> np.ndarray:
    """Smooths the mottle and keeps the hard edges of the folds."""
    total, weight = np.zeros_like(values), np.zeros_like(values)
    for dy in range(-reach, reach + 1):
        for dx in range(-reach, reach + 1):
            near = np.roll(values, (dy, dx), (0, 1))
            share = np.exp(-((near - values) / tolerance) ** 2 - (dx * dx + dy * dy) / (reach * reach)) * np.roll(mask, (dy, dx), (0, 1))
            total += near * share
            weight += share
    return np.where(weight > 1e-6, total / np.maximum(weight, 1e-6), values)


def noise(shape: tuple[int, int], cell: float, seed: int) -> np.ndarray:
    """Smooth value noise 0..1 with spots of about `cell` pixels."""
    raw = blur(np.random.default_rng(seed).random(shape), cell * 0.45)
    order = np.argsort(np.argsort(raw, axis=None)).reshape(shape)
    return order / order.size


def ramp(shade: np.ndarray, colours: np.ndarray, steps: int, dither: float) -> np.ndarray:
    """Shade 0..1 to a colour of the ramp, in so many steps, a chequered pixel between two of them."""
    high, wide = shade.shape
    pattern = np.tile(BAYER, (high // 4 + 1, wide // 4 + 1))[:high, :wide]
    level = np.clip(np.round(shade * (steps - 1) + pattern * dither), 0, steps - 1) / (steps - 1)
    place = level * (len(colours) - 1)
    low = np.minimum(place.astype(int), len(colours) - 2)
    share = (place - low)[..., None]
    return colours[low] * (1.0 - share) + colours[low + 1] * share


def stretch(values: np.ndarray, mask: np.ndarray, low: float = 3.0, high: float = 97.0) -> np.ndarray:
    lo, hi = np.percentile(values[mask], [low, high])
    return np.clip((values - lo) / max(hi - lo, 1e-4), 0.0, 1.0)


def snap(image: np.ndarray, palette: np.ndarray) -> np.ndarray:
    """Each pixel to the nearest colour of the palette."""
    unique, index = np.unique((image.reshape(-1, 3) * 255.0).round().astype(np.uint8), axis=0, return_inverse=True)
    best = np.argmin(((unique[:, None] / 255.0 - palette[None]) ** 2 * (LUMA + 0.2)).sum(2), axis=1)
    return palette[best][index.ravel()].reshape(image.shape)


def reduce(image: np.ndarray, count: int, mask: np.ndarray | None = None) -> np.ndarray:
    """At most so many colours (k-means from a fixed start)."""
    flat = image[mask] if mask is not None else image.reshape(-1, 3)
    unique, amounts = np.unique((flat * 255).round().astype(int), axis=0, return_counts=True)
    if len(unique) <= count:
        return image
    colours = unique / 255.0
    # Each next centre is the colour worst served so far, so a small patch of its own hue (skin, a clasp) keeps it.
    chosen = [int(np.argmax(amounts))]
    far = ((colours - colours[chosen[0]]) ** 2).sum(1)
    while len(chosen) < count:
        chosen.append(int(np.argmax(far * amounts ** 0.4)))
        far = np.minimum(far, ((colours - colours[chosen[-1]]) ** 2).sum(1))
    centres = colours[chosen].copy()
    for _ in range(16):
        near = np.argmin(((colours[:, None] - centres[None]) ** 2).sum(2), axis=1)
        for one in range(count):
            mine = near == one
            if mine.any():
                centres[one] = np.average(colours[mine], axis=0, weights=amounts[mine])
    out = image.copy()
    if mask is None:
        return snap(image, centres)
    out[mask] = snap(flat[None], centres)[0]
    return out
