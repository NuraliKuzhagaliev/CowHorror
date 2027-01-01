"""Blood for the menu, the cards and the panels, painted by numbers (own work): pools, trails, a smeared hand, splashes and runs.
Every function gives an RGBA array; `tint` runs from dried (nearly black) to wet. Used by make_menu_art.py and
cut_menu_pictures.py.
"""
import numpy as np
from PIL import Image

DRIED, OLD, FRESH, WET = (22, 3, 5), (52, 5, 8), (94, 9, 12), (150, 26, 24)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def noise(high, wide, cell, dice, octaves=4):
    """Soft noise 0..1; `cell` is (rows, columns) of the largest blotch."""
    total, weight = np.zeros((high, wide)), 0.0
    for octave in range(octaves):
        rows = max(int(high / cell[0] * 2 ** octave), 1) + 2
        columns = max(int(wide / cell[1] * 2 ** octave), 1) + 2
        rough = Image.fromarray(dice.random((rows, columns)).astype("float32"), "F").resize((wide, high), Image.BICUBIC)
        total += np.asarray(rough) * 0.5 ** octave
        weight += 0.5 ** octave
    total /= weight
    return np.clip((total - 0.5) * 1.9 + 0.5, 0.0, 1.0)


def dither(share):
    """A share 0..1 as whole pixels, in the pattern of the game's picture."""
    high, wide = share.shape
    return share > np.tile(BAYER, (high // 4 + 1, wide // 4 + 1))[:high, :wide] * 0.98 + 0.01


def tint(depth):
    """How thick it lies (0..1) as a colour in a few steps: thin is brown, thick is dark and wet at its rim."""
    steps = np.array([DRIED, OLD, FRESH, WET], float)
    at = np.clip(np.floor(np.clip(depth, 0, 1) * 9.0) / 9.0, 0, 1) * 3.0
    low = np.floor(at).astype(int).clip(0, 2)
    return steps[low] + (steps[low + 1] - steps[low]) * (at - low)[..., None]


def paint(depth, alpha):
    return np.dstack([tint(depth), np.clip(alpha, 0, 1) * 255]).clip(0, 255).astype("uint8")


def pool(size, dice, ragged=0.42):
    """A puddle that has begun to dry from its rim."""
    y, x = np.mgrid[-1:1:size * 1j, -1:1:size * 1j]
    edge = np.hypot(x, y) + (noise(size, size, (size / 4, size / 4), dice) - 0.5) * ragged * 2.0
    inside = np.clip((0.78 - edge) * 9.0, 0, 1)
    rim = np.exp(-((0.74 - edge) / 0.05) ** 2)
    depth = 0.34 + 0.42 * noise(size, size, (size / 5, size / 5), dice) - 0.26 * rim
    return paint(depth, inside)


def trail(high, wide, dice):
    """Something heavy was pulled along here (along the rows): lanes that run dry and come back, and the lines of four fingers."""
    x = np.linspace(-1, 1, wide)[None, :]
    lanes = noise(high, wide, (high / 5, wide / 11), dice, 3)
    rough = noise(high, wide, (high / 40, wide / 30), dice, 3)
    sway = (noise(high, 1, (high / 4, 1), dice, 2) - 0.5) * 0.35
    body = np.exp(-((x + sway) / 0.44) ** 4)
    cover = np.clip((lanes * 0.95 + rough * 0.45 + body * 0.85 - 1.05) * 3.2, 0, 1) * (body > 0.06)
    for finger in range(4):
        at = 0.66 + finger * 0.075 + sway[:, 0] + np.sin(np.linspace(0, 9, high) + finger) * 0.018
        line = np.exp(-((x - at[:, None]) / 0.016) ** 2) * (noise(high, 1, (high / 9, 1), dice, 2) > 0.38)
        cover = np.maximum(cover, line * 0.85)
    depth = 0.42 + 0.45 * lanes * cover + 0.12 * rough
    return paint(depth, cover)


def _capsule(y, x, start, end, radius):
    (ay, ax), (by, bx) = start, end
    along = np.clip(((y - ay) * (by - ay) + (x - ax) * (bx - ax)) / ((by - ay) ** 2 + (bx - ax) ** 2), 0, 1)
    return radius - np.hypot(y - ay - along * (by - ay), x - ax - along * (bx - ax))


def _shifted(field, down, right):
    moved = np.roll(field, (down, right), (0, 1))
    moved[:down] = 0.0
    if right > 0:
        moved[:, :right] = 0.0
    elif right < 0:
        moved[:, right:] = 0.0
    return moved


def hand(size, dice, smear=0.55, way=(1.0, 0.22)):
    """A left hand that has slid down and to one side: the print, its skin creases, and what the fingers have pulled along."""
    high = wide = size * 2
    y, x = np.mgrid[0:high, 0:wide] / size
    fingers = [((0.80, 0.55), (0.30, 0.36), 0.062), ((0.76, 0.68), (0.14, 0.60), 0.068), ((0.77, 0.81), (0.17, 0.84), 0.066),
               ((0.83, 0.93), (0.33, 1.07), 0.056), ((1.10, 0.50), (0.86, 0.20), 0.072)]
    shape = np.full((high, wide), -1.0)
    for start, end, radius in fingers:
        one = _capsule(y, x, start, end, radius)
        # Joints do not touch: the print of a finger is three pads.
        along = ((y - start[0]) * (end[0] - start[0]) + (x - start[1]) * (end[1] - start[1])) / ((end[0] - start[0]) ** 2 + (end[1] - start[1]) ** 2)
        for joint in (0.36, 0.69):
            one -= 0.05 * np.exp(-((along - joint) / 0.035) ** 2)
        shape = np.maximum(shape, one)
    palm = 1.0 - np.hypot((y - 1.02) / 0.27, (x - 0.74) / 0.26)
    hollow = 1.0 - np.hypot((y - 1.02) / 0.12, (x - 0.72) / 0.09)
    shape = np.maximum(shape, np.minimum(palm * 0.25, 0.25 - np.clip(hollow, 0, 1) * 0.35))
    grain = noise(high, wide, (size / 7, size / 7), dice)
    print_ = np.clip(shape * 22.0, 0, 1) * np.clip((grain - 0.22) * 3.0, 0, 1)
    pulled = np.zeros_like(print_)
    steps = int(size * smear)
    lanes = noise(high, wide, (size * 1.5, size / 14), dice, 2)
    for step in range(1, steps):
        share = step / steps
        moved = _shifted(print_, int(step * way[0]), int(step * way[1]))
        pulled = np.maximum(pulled, moved * (1.0 - share) ** 0.7 * np.clip((lanes - 0.25 - share * 0.35) * 3.0, 0, 1))
    alpha = np.maximum(print_, pulled * 0.8)
    return paint(0.18 + 0.5 * print_ * grain + 0.25 * pulled, alpha)


def splash(high, wide, dice, drops=90, origin=(0.5, 0.5), spread=0.5, largest=5.0):
    """Drops thrown from one point: near it many and round, far from it long ones that point back."""
    y, x = np.mgrid[0:high, 0:wide].astype(float)
    alpha = np.zeros((high, wide))
    depth = np.zeros((high, wide))
    for _ in range(drops):
        angle, far = dice.uniform(0, 2 * np.pi), abs(dice.normal(0, spread)) * min(high, wide)
        cy, cx = origin[0] * high + np.sin(angle) * far, origin[1] * wide + np.cos(angle) * far
        radius = max(largest * dice.random() ** 3.2, 0.55)
        length = 1.0 + dice.random() * far / min(high, wide) * 3.0
        along = (y - cy) * np.sin(angle) + (x - cx) * np.cos(angle)
        across = -(y - cy) * np.cos(angle) + (x - cx) * np.sin(angle)
        one = np.clip((1.0 - np.hypot(along / (radius * length), across / radius)) * radius * 1.4, 0, 1)
        alpha = np.maximum(alpha, one)
        depth = np.maximum(depth, one * dice.uniform(0.3, 0.72))
    return paint(depth, alpha)


def runs(high, wide, dice, count, longest=0.9, top=None):
    """It runs down from the upper edge (or from `top`, a height for every column) and stops in a drop."""
    alpha = np.zeros((high, wide))
    depth = np.zeros((high, wide))
    for _ in range(count):
        at = float(dice.integers(1, max(wide - 1, 2)))
        start = 0 if top is None else int(top[int(at)])
        long_ = int((dice.random() ** 1.7 * longest + 0.06) * (high - start))
        thick = dice.choice([0.5, 0.5, 1.0, 1.5])
        for step in range(long_):
            row = start + step
            at += dice.choice([0, 0, 0, 0, 0, 0, -1, 1]) * (dice.random() < 0.35)
            end = step > long_ - 3 - thick * 2
            half = thick + (0.8 if end else 0.0)
            left, right = int(round(at - half)), int(round(at + half))
            if 0 <= row < high:
                alpha[row, max(left, 0):max(min(right + 1, wide), 0)] = 1.0
                depth[row, max(left, 0):max(min(right + 1, wide), 0)] = 0.62 if end else 0.34 + 0.2 * dice.random()
    return paint(depth, alpha)


def over(under, top, at=(0, 0), only=None, strength=1.0):
    """Lays one picture on another at (x, y); `only`: a mask of the lower one it stays on."""
    high, wide = under.shape[:2]
    x, y = at
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + top.shape[1], wide), min(y + top.shape[0], high)
    if x0 >= x1 or y0 >= y1:
        return under
    piece = top[y0 - y:y1 - y, x0 - x:x1 - x].astype(float)
    below = under[y0:y1, x0:x1].astype(float)
    share = piece[..., 3:] / 255.0 * strength
    if only is not None:
        share = share * only[y0:y1, x0:x1, None]
    mixed = below.copy()
    mixed[..., :3] = below[..., :3] * (1 - share) + piece[..., :3] * share
    if under.shape[2] == 4:
        mixed[..., 3] = np.maximum(below[..., 3], share[..., 0] * 255) if only is None else below[..., 3]
        bare = below[..., 3] == 0
        mixed[bare, :3] = piece[bare, :3]
    under[y0:y1, x0:x1] = mixed.clip(0, 255).astype("uint8")
    return under
