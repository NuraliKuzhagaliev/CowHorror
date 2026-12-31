"""A flat cloud of dust, torn at its edge and thin all over (assets/weather/textures/tex_dust_cloud.png): white with an alpha, coloured
where it is used. Run from the root of the project: python tools/make_dust_cloud.py"""

import numpy as np
from PIL import Image

SIZE = 64
OUT = "assets/weather/textures/tex_dust_cloud.png"


def noise(rng: np.random.Generator, cells: int) -> np.ndarray:
    small = Image.fromarray((rng.random((cells, cells)) * 255).astype(np.uint8))
    return np.asarray(small.resize((SIZE, SIZE), Image.Resampling.BICUBIC), float) / 255.0


def main() -> None:
    rng = np.random.default_rng(12)
    cloud = noise(rng, 5) * 0.5 + noise(rng, 9) * 0.3 + noise(rng, 18) * 0.2
    y, x = np.mgrid[0:SIZE, 0:SIZE] / (SIZE - 1) * 2.0 - 1.0
    away = np.hypot(x, y * 1.15) + (cloud - 0.5) * 0.9
    # No plateau with a rim: that is what makes a ball of it.
    body = np.clip(1.0 - away, 0.0, 1.0) ** 1.3 * (0.55 + 0.75 * cloud) * np.clip((1.0 - np.hypot(x, y)) * 5.0, 0.0, 1.0)
    alpha = np.clip(np.round(body / body.max() * 9.0) / 9.0 * 255.0, 0, 255).astype(np.uint8)
    white = np.full((SIZE, SIZE, 3), 255, np.uint8)
    Image.fromarray(np.dstack([white, alpha]), "RGBA").save(OUT, optimize=True)


if __name__ == "__main__":
    main()
