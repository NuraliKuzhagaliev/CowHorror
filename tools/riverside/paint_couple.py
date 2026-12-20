"""Paints the atlases of the two on the bench (game/npc/bench_couple.gd) from the atlases of the friends.

    python tools/riverside/paint_couple.py        (from the project root; needs ffmpeg and numpy)

Batarkhan: the body of char_p3 and the head of char_p5. Karina: the body of char_p4 and the head of char_p2.
"""
import subprocess

import numpy as np

SOURCE = "assets/models/characters/%s/tex_%s_body.png"
OUT = "assets/models/characters/couple/tex_%s.png"
SIZE = 256
# Parts of the shared atlas layout: x from, y from, x to, y to.
HAIR = (172, 68, 256, 136)
FACE = (172, 0, 246, 68)


def load(who: str) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", SOURCE % (who, who), "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.uint8).reshape(SIZE, SIZE, 3).astype(np.float64) / 255


def save(name: str, image: np.ndarray) -> None:
    data = (image.clip(0, 1) * 255 + 0.5).astype(np.uint8).tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{SIZE}x{SIZE}", "-i", "-", OUT % name], input=data, check=True)


def dye(image: np.ndarray, part: tuple[int, int, int, int], colour: tuple[float, float, float], gain: float = 1.0, mask: np.ndarray | None = None) -> None:
    """The light and dark of a part stay, its colour becomes `colour`."""
    x0, y0, x1, y1 = part
    piece = image[y0:y1, x0:x1]
    light = piece.mean(2, keepdims=True)
    new = np.array(colour) * (light / max(light.mean(), 1e-3)) ** 0.9 * gain
    image[y0:y1, x0:x1] = new if mask is None else np.where(mask[y0:y1, x0:x1, None], new, piece)


def batarkhan() -> None:
    body = load("p3")
    green = (body[..., 1] >= body[..., 0] - 0.01) & (body[..., 1] > body[..., 2] + 0.02)
    dye(body, (0, 0, 172, 128), (0.17, 0.23, 0.36), mask=green)
    dye(body, (180, 68, 256, 136), (0.17, 0.23, 0.36))
    dye(body, (161, 205, 192, 256), (0.72, 0.5, 0.37))
    save("batarkhan_body", body)
    head = load("p5")
    dye(head, HAIR, (0.075, 0.065, 0.065))
    # Brows, stubble and the hair round the face: what is browner and darker than the skin.
    light = head.mean(2)
    dark = np.zeros((SIZE, SIZE), bool)
    dark[FACE[1]:FACE[3], FACE[0]:FACE[2]] = light[FACE[1]:FACE[3], FACE[0]:FACE[2]] < 0.43
    head[dark] *= 0.35
    skin = np.zeros_like(dark)
    skin[FACE[1]:FACE[3], FACE[0]:FACE[2]] = True
    skin &= ~dark
    head[skin] *= np.array((0.95, 0.92, 0.84))
    save("batarkhan_head", head)


def karina() -> None:
    body = load("p4")
    warm = (body[..., 0] > body[..., 2] + 0.06) & (body[..., 0] - body[..., 1] < 0.16)
    dye(body, (0, 0, 172, 128), (0.55, 0.15, 0.19), mask=warm)
    dye(body, (112, 128, 161, 205), (0.55, 0.15, 0.19))
    save("karina_body", body)
    head = load("p2")
    dye(head, HAIR, (0.2, 0.11, 0.075))
    pink = head[..., 0] - head[..., 1] > 0.33
    pink[:, :172] = False
    pink &= head[..., 2] > head[..., 1] * 1.15
    dye(head, (172, 0, 256, 136), (0.2, 0.11, 0.075), mask=pink)
    save("karina_head", head)


if __name__ == "__main__":
    batarkhan()
    karina()
