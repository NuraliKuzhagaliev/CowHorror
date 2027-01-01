"""The marks of blood (BloodMarks): own work, drawn from a seed. python tools/blood/make_blood.py
Each picture is small on purpose: the world is drawn in big pixels, and a mark must have them too."""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "blood"
WET = np.array([96, 6, 8], float)
DRY = np.array([46, 12, 9], float)


def noise(rng: np.random.Generator, shape: tuple[int, int], cell: int) -> np.ndarray:
    """Smooth noise 0..1 with spots about `cell` pixels wide."""
    high, wide = shape
    small = (rng.random((high // cell + 3, wide // cell + 3)) * 255).astype(np.uint8)
    big = Image.fromarray(small).resize((wide + 2 * cell, high + 2 * cell), Image.BICUBIC)
    return np.asarray(big, float)[cell:cell + high, cell:cell + wide] / 255.0


def save(name: str, cover: np.ndarray, rng: np.random.Generator) -> None:
    """`cover` 0..1 is how much blood lies there: thin it is dry and see-through, thick it is dark and wet."""
    cover = np.clip(cover, 0.0, 1.0)
    thick = np.clip(cover * 1.1 - 0.1, 0, 1)[..., None]
    colour = DRY * (1 - thick) + WET * thick
    colour *= (0.8 + 0.4 * noise(rng, cover.shape, 5))[..., None]
    alpha = np.where(cover > 0.12, np.clip(0.35 + cover * 0.7, 0, 1), 0.0)
    alpha = np.round(alpha * 6) / 6
    picture = np.dstack([np.clip(colour, 0, 255), alpha * 255]).astype(np.uint8)
    Image.fromarray(picture, "RGBA").save(OUT / f"{name}.png")


def grid(shape: tuple[int, int]) -> tuple[np.ndarray, np.ndarray]:
    y, x = np.mgrid[0:shape[0], 0:shape[1]].astype(float)
    return y, x


def dots(rng: np.random.Generator, cover: np.ndarray, count: int, spread, sizes: tuple[float, float]) -> None:
    y, x = grid(cover.shape)
    for _ in range(count):
        at_x, at_y = spread()
        r = rng.uniform(*sizes) ** 1.0
        cover[:] = np.maximum(cover, np.clip(1.6 - np.hypot(x - at_x, y - at_y) / r, 0, 1))


def pool(rng: np.random.Generator) -> np.ndarray:
    y, x = grid((96, 96))
    angle = np.arctan2(y - 48, x - 48)
    edge = 30 + 7 * np.sin(angle * 3 + 1.0) + 5 * np.sin(angle * 5 + 2.2) + 9 * (noise(rng, (96, 96), 12) - 0.5)
    cover = np.clip((edge - np.hypot(x - 48, y - 48)) / 5, 0, 1) * (0.75 + 0.35 * noise(rng, (96, 96), 10))
    dots(rng, cover, 16, lambda: (rng.normal(48, 27), rng.normal(48, 27)), (0.8, 2.6))
    return cover


def spatter(rng: np.random.Generator) -> np.ndarray:
    """Thrown from the lower left: the drops get longer and fewer away from there."""
    cover = np.zeros((96, 96))
    y, x = grid(cover.shape)
    for _ in range(85):
        far = rng.beta(1.4, 2.2) * 100
        angle = rng.normal(-0.75, 0.38)
        at_x, at_y = 8 + far * np.cos(angle), 88 + far * np.sin(angle)
        r, long = rng.uniform(0.7, 3.4) * (1.15 - far / 130), 1 + far / 30
        along = (x - at_x) * np.cos(angle) + (y - at_y) * np.sin(angle)
        across = -(x - at_x) * np.sin(angle) + (y - at_y) * np.cos(angle)
        cover = np.maximum(cover, np.clip(1.5 - np.hypot(along / (r * long), across / r), 0, 1))
    return cover


def drag(rng: np.random.Generator) -> np.ndarray:
    """A body pulled along (up the picture): broad, streaked, thinner towards the end, heels on both sides."""
    cover = np.zeros((256, 64))
    y, x = grid(cover.shape)
    middle = 32 + 5 * np.sin(y / 47.0) + 3 * np.sin(y / 19.0 + 1)
    wide = 15 + 4 * np.sin(y / 33.0 + 2)
    streaks = np.repeat(noise(rng, (1, 64), 3), 256, axis=0) * 0.7 + 0.5 * noise(rng, (256, 64), 14)
    cover = np.clip((wide - np.abs(x - middle)) / 4, 0, 1) * np.clip(streaks, 0, 1)
    gaps = noise(rng, (256, 64), 30)
    cover *= np.clip(gaps * 2.4 - 0.35, 0.15, 1) * np.clip((y + 10) / 90, 0, 1)
    for side in (-1, 1):
        heel = np.clip(1.5 - np.abs(x - middle - side * 20 - 2 * np.sin(y / 11.0)), 0, 1)
        cover = np.maximum(cover, heel * 0.6 * np.clip(noise(rng, (256, 64), 18) * 2 - 0.7, 0, 1))
    return cover


def hand(rng: np.random.Generator, high: int = 64, slide: int = 0) -> np.ndarray:
    """A right hand, fingers up; `slide`: it slid down so many pixels."""
    cover = np.zeros((high, 64))
    y, x = grid(cover.shape)

    def bone(ax: float, ay: float, bx: float, by: float, r: float) -> np.ndarray:
        dx, dy = bx - ax, by - ay
        t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
        return np.clip((r - np.hypot(x - ax - t * dx, y - ay - t * dy)) / 1.3 + 0.5, 0, 1)

    # A print is only where the skin pressed: the pads of the fingers, the heads of the palm, its heel.
    fingers = [(23, 31, 15, 13, 2.7), (29, 28, 26, 6, 2.9), (36, 28, 38, 8, 2.9), (42, 32, 49, 17, 2.4), (21, 47, 7, 36, 3.0)]
    for finger in fingers:
        ax, ay, bx, by, r = finger
        whole = np.zeros(cover.shape)
        for start, end, press in ((0.02, 0.22, 0.45), (0.36, 0.58, 0.7), (0.72, 1.0, 1.0)):
            pad = bone(ax + (bx - ax) * start, ay + (by - ay) * start, ax + (bx - ax) * end, ay + (by - ay) * end, r * rng.uniform(0.75, 1.1))
            whole = np.maximum(whole, pad * press * rng.uniform(0.6, 1.1))
        cover = np.maximum(cover, whole)
        if slide:
            lean = rng.uniform(-0.03, 0.05)
            streak = np.clip((r * 0.9 - np.abs(x - bx - lean * (y - by) - 1.2 * np.sin(y / 23.0))) / 1.5 + 0.3, 0, 1)
            fade = np.clip((by + slide * rng.uniform(0.7, 1.1) - y) / slide, 0, 1) * (y > by)
            cover = np.maximum(cover, streak * fade * (0.45 + 0.6 * noise(rng, cover.shape, 9)))
    palm = np.maximum.reduce([
        0.95 * bone(23, 36, 41, 37, 4.6), 0.9 * bone(43, 40, 41, 54, 4.4), 1.0 * bone(24, 45, 28, 55, 5.6), 0.5 * bone(28, 46, 38, 49, 6.0)])
    cover = np.maximum(cover, palm * np.clip(0.35 + 0.95 * noise(rng, cover.shape, 6), 0, 1.1))
    if slide:
        cover = np.maximum(cover, 0.5 * np.clip((15 - np.abs(x - 33)) / 3, 0, 1) * (y > 50) * np.clip((50 + slide * 0.6 - y) / slide, 0, 1)
                           * np.clip(np.repeat(noise(rng, (1, 64), 4), high, axis=0) * 2.6 - 0.9, 0, 1))
    return cover * (0.6 + 0.6 * noise(rng, cover.shape, 5))


def drips(rng: np.random.Generator) -> np.ndarray:
    """Run down from a splash at the top."""
    cover = np.zeros((128, 64))
    y, x = grid(cover.shape)
    cover = np.clip((11 - np.hypot((x - 32) / 2.1, y - 13) + 9 * (noise(rng, cover.shape, 7) - 0.5)) / 3, 0, 1)
    dots(rng, cover, 22, lambda: (rng.normal(32, 15), rng.normal(13, 8)), (0.7, 2.4))
    for _ in range(11):
        at, long, r = rng.normal(32, 9), rng.uniform(25, 118), rng.uniform(0.8, 1.9)
        cover = np.maximum(cover, np.clip((r - np.abs(x - at - 0.8 * np.sin(y / 13))) + 0.5, 0, 1) * (y < long) * (y > 15))
        cover = np.maximum(cover, np.clip(1.4 - np.hypot(x - at, (y - long) / 1.6) / (r + 0.7), 0, 1))
    return cover


def main() -> None:
    OUT.mkdir(exist_ok=True)
    made = {"pool": pool, "spatter": spatter, "drag": drag, "hand": hand, "drips": drips,
            "slide": lambda rng: hand(rng, 160, 110)}
    for seed, (name, draw) in enumerate(made.items()):
        rng = np.random.default_rng(406 + seed)
        save(name, draw(rng), rng)


if __name__ == "__main__":
    main()
