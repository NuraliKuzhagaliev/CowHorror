"""What hangs a little way off is set down on what is next to it: `python tools/farm/settle.py DUMP_FOLDER tools/farm/settled.json`.
Takes the built farm (farm_dump) and writes, for every group of pieces of the artist's model that touches nothing (farm_faults, `hang`), how far
it has to go to the next thing that is held, up to NEAR metres (flat things to the wall behind them: FLAT). Group after group, until nothing moves any more: a log
comes to lie on the log that came to lie. What is farther away and bigger gets one or two thin rods of its own stuff to the next thing (a bracket, a
hook, a strut). The rest is listed: that needs a hand (farm_mends.py)."""
import json
import sys

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

from farm_faults import Farm, Grid, samples, hang_links, TOUCH

NEAR, FLAT, REST = 0.055, 0.16, 0.002
# A small thing goes as far as this; a bigger one is held by rods up to so long.
SMALL, SMALL_GOES, ROD, THICK = 0.6, 0.15, 0.4, 0.008
# The pieces of his two files; the rest is put there by the game.
HIS = ("farm_", "env_farm_main_gate", "cow_carcass")
# Bones and meat belong together: they go no farther than NEAR, and no rod is stuck into them.
STIFF = ("metal", "iron", "steel", "wood", "counter", "bone", "concrete", "fh_floor")


def closest(p, t):
    """The point of each triangle that is next to its point."""
    a, b, c = t[:, 0], t[:, 1], t[:, 2]
    n = np.cross(b - a, c - a)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    flat = p - np.einsum("ij,ij->i", p - a, n)[:, None] * n
    inside = np.ones(len(p), bool)
    best, far = np.zeros_like(p), np.full(len(p), np.inf)
    for u, v in ((a, b), (b, c), (c, a)):
        e = v - u
        inside &= np.einsum("ij,ij->i", np.cross(e, flat - u), n) >= 0
        s = np.clip(np.einsum("ij,ij->i", p - u, e) / np.maximum(np.einsum("ij,ij->i", e, e), 1e-12), 0, 1)
        q = u + s[:, None] * e
        d = np.linalg.norm(p - q, axis=1)
        best[d < far] = q[d < far]
        far = np.minimum(far, d)
    best[inside] = flat[inside]
    return best


def nearest(farm, grid, tris, held, gone):
    """How far it is from these triangles to the next thing that is held, the way there, and from which point."""
    p, _ = samples(tris, 0.03 if np.ptp(tris.reshape(-1, 3), 0).max() < 1 else 0.06)
    best, way, at = 9.0, None, None
    for start in range(0, len(p), 20000):
        which, triangle = grid.near(p[start:start + 20000])
        other = farm.owner[triangle]
        keep = held[other] & ~farm.thin[other]
        if keep.any():
            q = p[start:start + 20000][which[keep]]
            c = closest(q, farm.tris[triangle[keep]] + gone[other[keep]][:, None])
            far = np.linalg.norm(c - q, axis=1)
            if far.min() < best:
                best, way, at = far.min(), (c - q)[far.argmin()], q[far.argmin()]
    return best, way, at


def rods(farm, grid, waiting, held, gone):
    found = []
    for g, members in list(waiting.items()):
        solid = members[~farm.thin[members]]
        names = [farm.names[m] for m in solid]
        if not names[0][0].startswith(HIS) or "gore" in names[0][0] or "carcass" in names[0][0]:
            continue
        stiff = [n for n in names if any(word in n[1] for word in STIFF)] or [farm.names[solid[np.argmax((farm.high - farm.low)[solid].max(1))]]]
        tris = np.concatenate([farm.tris[farm.part[m]] + gone[m] for m in solid])
        middle, whole = (tris.min((0, 1)) + tris.max((0, 1))) / 2, np.ptp(tris.reshape(-1, 3), 0)
        level = whole * np.array([1, 0, 1])
        side = tris.mean(1)[:, level.argmax()] > middle[level.argmax()]
        made = []
        for half in ((side, ~side) if level.max() > 0.4 and side.any() and (~side).any() else (side | True,)):
            best, way, at = nearest(farm, grid, tris[half], held, gone)
            if way is not None and best <= ROD:
                along = way / max(best, 1e-6)
                made.append([*stiff[0], *np.round(at - along * 0.004, 4).tolist(), *np.round(at + way + along * 0.004, 4).tolist()])
        if made:
            found += made
            held[waiting.pop(g)] = True
    return found


def main():
    farm = Farm(sys.argv[1])
    size = farm.high - farm.low
    links = hang_links(farm)
    _, group = connected_components(coo_matrix((np.ones(len(links)), (links[:, 0], links[:, 1])), shape=(farm.count,) * 2), False)
    held = np.isin(group, group[farm.ground | (size.max(1) > 9)])
    grid = Grid(farm.tris, ROD)
    gone = np.zeros((farm.count, 3))
    waiting = {g: np.flatnonzero(group == g) for g in np.unique(group[~held & ~farm.thin])}
    for _ in range(12):
        moved = []
        for g, members in waiting.items():
            solid = members[~farm.thin[members]]
            if len(solid) == 0 or len(members) > 400:
                continue
            tris = np.concatenate([farm.tris[farm.part[m]] + gone[m] for m in solid])
            whole = tris.max((0, 1)) - tris.min((0, 1))
            best, way, _ = nearest(farm, grid, tris, held, gone)
            if way is None:
                continue
            axis = int(np.abs(way).argmax())
            is_flat = whole[axis] < 0.13 and np.sort(whole)[1] > whole[axis] * 2.5
            if "gore" in farm.names[solid[0]][0]:
                is_flat, whole = False, np.ones(3)
            if best <= (FLAT if is_flat else SMALL_GOES if whole.max() < SMALL else NEAR):
                moved.append((g, way * max(0.0, 1 + REST / max(best, 1e-6)) if best > TOUCH else way * 0))
        if not moved:
            break
        for g, way in moved:
            gone[waiting[g]] += way
            held[waiting.pop(g)] = True
    struts = rods(farm, grid, waiting, held, gone)
    found = []
    for number in np.flatnonzero(np.abs(gone).max(1) > 0.0005):
        name, material = farm.names[number]
        if name.startswith(HIS):
            middle = (farm.low[number] + farm.high[number]) / 2
            found.append([name, material, *np.round(middle, 3).tolist(), *np.round(gone[number], 4).tolist()])
    json.dump({"moved": found, "rods": struts, "thick": THICK}, open(sys.argv[2], "w"), separators=(",", ":"))
    print(len(found), "pieces set down,", len(struts), "rods")
    for members in waiting.values():
        biggest = members[np.argmax(size[members].max(1))]
        print("LEFT", len(members), farm.say(biggest))


if __name__ == "__main__":
    main()
