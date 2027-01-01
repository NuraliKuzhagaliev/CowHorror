"""Finds what is wrong in the built farm by itself. Not shipped.
    godot --headless --path . res://tools/farm/farm_dump.tscn -- FOLDER
    python tools/farm/farm_faults.py FOLDER [hang cross sweep flicker solid]      -> FOLDER/faults.txt, the worst first in each kind
hang:    pieces that touch neither ground, wall, ceiling nor anything that is held itself (gap over 1.5 cm)
cross:   an edge of one piece goes through a face of another and stands out more than 3 cm on both sides
sweep:   doors, drawers and lids that go through something on their way (everything else shut, and the other leaves open)
flicker: faces of two materials in the same plane (within 2 mm), looking the same way, over each other
solid:   things as big as a chair that one walks through, and collision where nothing is seen
Holes are found with pictures (farm_look: the sky is magenta by day)."""
import json
import sys
from collections import defaultdict

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

from islands import pieces

HINGE, STEP = 0.1, 6000
TOUCH, DEEP, LEAF_DEEP, PLANE, CELL = 0.015, 0.03, 0.015, 0.002, 0.3
# The farm with its yard; the steppe round it is not looked at.
LOW, HIGH = np.array([4.0, -12.0, -112.0]), np.array([150.0, 30.0, 6.0])
# Painted on things, seen through or made of light: they hold nothing and are in nobody's way.
THIN = ("blood", "cobweb", "halo", "soot", "window_dark", "glass_broken", "drawings", "decal", "rubble", "crack", "glow", "thornbush", "lace", "track")
GROUND = ("env_farm_ground", "gate_track", "SteppeField", "env_field_", "seams", "fence_iron", "power_wires", "cornfield", "env_farm_fence")


class Farm:
    def __init__(self, folder):
        raw = np.fromfile(folder + "/farm.bin", np.float32).reshape(-1, 3).astype(float)
        self.tris, self.owner, self.names, self.leaf = [], [], [], {}
        self.hard_tris, self.hard_names, self.hard_owner = [], [], []
        for said in json.load(open(folder + "/farm.json")):
            corners = raw[said["first"]:said["first"] + said["corners"]].reshape(-1, 3, 3)
            inside = ((corners.max(1) >= LOW) & (corners.min(1) <= HIGH)).all(1)
            corners = corners[inside]
            if not len(corners):
                continue
            if said["what"] == "solid":
                self.hard_owner.append(np.full(len(corners), len(self.hard_names)))
                self.hard_names.append(said["node"])
                self.hard_tris.append(corners)
                continue
            name = said["node"].split("/")[-1] if "Farm/" in said["node"] else said["node"]
            which = pieces(corners.reshape(-1, 3), np.arange(len(corners) * 3).reshape(-1, 3))[::3]
            if any(word in name for word in GROUND):
                which[:] = 0
            order = np.argsort(which, kind="stable")
            for mine in np.split(order, np.flatnonzero(np.diff(which[order])) + 1):
                number = len(self.names)
                self.names.append((name, said["material"].replace("mat_", "")))
                self.tris.append(corners[mine])
                self.owner.append(np.full(len(mine), number))
                if "leaf" in said:
                    self.leaf[number] = said["leaf"]
        self.tris = np.concatenate(self.tris)
        self.owner = np.concatenate(self.owner)
        self.hard_tris, self.hard_owner = np.concatenate(self.hard_tris), np.concatenate(self.hard_owner)
        self.count = len(self.names)
        cuts = np.r_[0, np.flatnonzero(np.diff(self.owner)) + 1, len(self.owner)]
        self.part = [slice(cuts[i], cuts[i + 1]) for i in range(self.count)]
        self.low = np.array([self.tris[p].min((0, 1)) for p in self.part])
        self.high = np.array([self.tris[p].max((0, 1)) for p in self.part])
        self.thin = np.array([any(word in material or word in name for word in THIN) for name, material in self.names])
        self.ground = np.array([any(word in name for word in GROUND) for name, _ in self.names])

    def say(self, number):
        name, material = self.names[number]
        middle, size = (self.low[number] + self.high[number]) / 2, self.high[number] - self.low[number]
        return f"{name}/{material} at ({middle[0]:.2f} {middle[1]:.2f} {middle[2]:.2f}) size {size[0]:.2f}x{size[1]:.2f}x{size[2]:.2f}"


class Grid:
    """Which triangles are in which cell of CELL metres."""
    def __init__(self, tris, grow=0.0, side=CELL):
        self.side = side
        low = np.floor((np.maximum(tris.min(1), LOW) - grow) / self.side).astype(int)
        high = np.floor((np.minimum(tris.max(1), HIGH) + grow) / self.side).astype(int)
        size = np.maximum(high - low + 1, 1)
        total = size.prod(1)
        of = np.repeat(np.arange(len(tris)), total)
        nth = np.arange(total.sum()) - np.repeat(np.r_[0, np.cumsum(total)[:-1]], total)
        s = size[of]
        cell = low[of] + np.stack([nth // (s[:, 1] * s[:, 2]), nth // s[:, 2] % s[:, 1], nth % s[:, 2]], 1)
        # Only the cells its plane goes through.
        n = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
        away = np.abs(np.einsum("ij,ij->i", (cell + 0.5) * self.side - tris[of, 0], n[of]))
        near = away <= np.abs(n[of]).sum(1) * self.side / 2 + grow + 1e-4
        of, key = of[near], self.key(cell[near])
        order = np.argsort(key, kind="stable")
        self.of, self.keys = of[order], key[order]

    @staticmethod
    def key(cell):
        c = cell + 8000
        return c[:, 0] * 256000000 + c[:, 1] * 16000 + c[:, 2]

    def near(self, points):
        """Pairs (point number, triangle number)."""
        key = self.key(np.floor(points / self.side).astype(int))
        first, last = np.searchsorted(self.keys, key), np.searchsorted(self.keys, key, "right")
        count = last - first
        which = np.repeat(np.arange(len(points)), count)
        nth = np.arange(count.sum()) - np.repeat(np.r_[0, np.cumsum(count)[:-1]], count)
        return which, self.of[first[which] + nth]


def distance(p, t):
    """Each point to its triangle."""
    a, b, c = t[:, 0], t[:, 1], t[:, 2]
    n = np.cross(b - a, c - a)
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
    flat = np.einsum("ij,ij->i", p - a, n)
    q = p - flat[:, None] * n
    inside = np.ones(len(p), bool)
    best = np.full(len(p), np.inf)
    for u, v in ((a, b), (b, c), (c, a)):
        e = v - u
        inside &= np.einsum("ij,ij->i", np.cross(e, q - u), n) >= 0
        s = np.clip(np.einsum("ij,ij->i", p - u, e) / np.maximum(np.einsum("ij,ij->i", e, e), 1e-12), 0, 1)
        best = np.minimum(best, np.linalg.norm(p - u - s[:, None] * e, axis=1))
    return np.where(inside, np.abs(flat), best)


def samples(tris, step):
    """Points all over the triangles, none farther than `step` from the next."""
    longest = np.sqrt(((tris - np.roll(tris, 1, 1)) ** 2).sum(2)).max(1)
    parts = np.clip(np.ceil(longest / step).astype(int), 1, 60)
    points, of = [], []
    for n in np.unique(parts):
        mine = np.flatnonzero(parts == n)
        i, j = np.meshgrid(np.arange(n + 1), np.arange(n + 1), indexing="ij")
        keep = i + j <= n
        w = np.stack([i[keep], j[keep], n - i[keep] - j[keep]], 1) / n
        points.append(np.einsum("kj,ijd->ikd", w, tris[mine]).reshape(-1, 3))
        of.append(np.repeat(mine, len(w)))
    return np.concatenate(points), np.concatenate(of)


def hang_links(farm):
    """Pairs of pieces that touch."""
    grid = Grid(farm.tris, TOUCH, 0.1)
    normal = np.cross(farm.tris[:, 1] - farm.tris[:, 0], farm.tris[:, 2] - farm.tris[:, 0])
    normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-12)
    offset = np.einsum("ij,ij->i", farm.tris[:, 0], normal)
    size = (farm.high - farm.low).max(1)
    links = set()
    small = size < 14
    mine = np.flatnonzero((small & ~farm.ground)[farm.owner])
    # The smaller a piece, the nearer its points: of two it is the smaller that finds the other.
    points, who = [], []
    for low, high, step in ((0, 0.3, 0.02), (0.3, 1, 0.04), (1, 3, 0.1), (3, 14, 0.25)):
        these = mine[(size[farm.owner[mine]] >= low) & (size[farm.owner[mine]] < high)]
        p, of = samples(farm.tris[these], step)
        points.append(p)
        who.append(farm.owner[these[of]])
    points, who = np.concatenate(points), np.concatenate(who)
    _, first = np.unique(np.concatenate([np.round(points / 0.01), who[:, None]], 1).astype(np.int32), axis=0, return_index=True)
    points, who = points[first], who[first]
    for start in range(0, len(points), 200000):
        p, w = points[start:start + 200000], who[start:start + 200000]
        which, triangle = grid.near(p)
        other = farm.owner[triangle]
        keep = (other != w[which]) & ~farm.thin[other]
        which, triangle = which[keep], triangle[keep]
        keep = np.abs(np.einsum("ij,ij->i", p[which], normal[triangle]) - offset[triangle]) <= TOUCH
        which, triangle = which[keep], triangle[keep]
        touching = distance(p[which], farm.tris[triangle]) <= TOUCH
        links.update(map(tuple, np.unique(np.stack([w[which[touching]], farm.owner[triangle[touching]]], 1), axis=0)))
    return np.array(sorted(links))


def hang(farm, say):
    size = (farm.high - farm.low).max(1)
    links = hang_links(farm)
    wide = Grid(farm.tris, 0.1)
    found = []
    for again in (True, False):
        _, group = connected_components(coo_matrix((np.ones(len(links)), (links[:, 0], links[:, 1])), shape=(farm.count,) * 2), False)
        held = set(group[farm.ground | (size > 9)])
        more = []
        for g in np.unique(group):
            members = np.flatnonzero(group == g)
            solid = members[~farm.thin[members]]
            if g in held or not len(solid):
                continue
            biggest = solid[np.argmax(size[solid])]
            # Once more with a fine comb: long pieces that touch with their ends only, or go through each other.
            here = np.concatenate([np.arange(farm.count)[:0]] + [np.arange(farm.part[m].start, farm.part[m].stop) for m in solid])
            p, of = samples(farm.tris[here], 0.015 if size[biggest] < 3 else 0.04)
            gap, next_one = 9.0, -1
            for start in range(0, len(p), STEP):
                which, triangle = wide.near(p[start:start + STEP])
                keep = (group[farm.owner[triangle]] != g) & ~farm.thin[farm.owner[triangle]]
                if keep.any():
                    far = distance(p[start:start + STEP][which[keep]], farm.tris[triangle[keep]])
                    if far.min() < gap:
                        gap, next_one = far.min(), farm.owner[triangle[keep][far.argmin()]]
            if gap <= TOUCH:
                more.append((biggest, next_one))
            elif not again:
                found.append((size[biggest], len(members), biggest, gap))
        links = np.concatenate([links, np.array(more).reshape(-1, 2)]).astype(int)
    found.sort(reverse=True)
    for big, count, biggest, gap in found:
        say("hang", f"{farm.say(biggest)}{f' and {count - 1} more' if count > 1 else ''}" + (f", {gap * 100:.1f} cm from the next" if gap < 0.3 else ""))


def shrunk(tris, by):
    """The same pieces, every face drawn in by so much: what only touches or fits is free then."""
    _, same = np.unique(np.round(tris.reshape(-1, 3) / 1e-4).astype(np.int64), axis=0, return_inverse=True)
    same = same.ravel()
    n = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
    # Godot winds its faces clockwise: this way they look outward.
    n = -np.repeat(n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12), 3, axis=0)
    a, b = np.zeros((same.max() + 1, 3, 3)), np.zeros((same.max() + 1, 3))
    np.add.at(a, same, n[:, :, None] * n[:, None, :])
    np.add.at(b, same, -by * n)
    way = np.linalg.solve(a + np.eye(3) * 0.03, b[:, :, None])[:, :, 0]
    return tris + way[same].reshape(tris.shape)


def crossings(edges, edge_owner, tris, tri_owner, grid, deep, same=None):
    """Edges through triangles: (owner of the edge, owner of the triangle) -> (how deep, where)."""
    worst = {}
    a, b = edges[:, 0], edges[:, 1]
    length = np.linalg.norm(b - a, axis=1)
    steps = np.maximum(np.ceil(length / CELL * 2).astype(int), 1)
    of = np.repeat(np.arange(len(edges)), steps + 1)
    nth = np.arange(len(of)) - np.repeat(np.r_[0, np.cumsum(steps + 1)[:-1]], steps + 1)
    points = a[of] + (b - a)[of] * (nth / steps[of])[:, None]
    for start in range(0, len(points), 200000):
        which, triangle = grid.near(points[start:start + 40000])
        pair = np.unique(of[start + which].astype(np.int64) * len(tris) + triangle)
        e, t = pair // len(tris), pair % len(tris)
        keep = edge_owner[e] != tri_owner[t]
        if same is not None:
            keep &= same(edge_owner[e], tri_owner[t])
        e, t = e[keep], t[keep]
        u, v, w = tris[t, 0], tris[t, 1], tris[t, 2]
        n = np.cross(v - u, w - u)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
        da, db = np.einsum("ij,ij->i", a[e] - u, n), np.einsum("ij,ij->i", b[e] - u, n)
        depth = np.minimum(np.abs(da), np.abs(db))
        through = (da * db < 0) & (depth > deep)
        e, t, da, db, n, depth = e[through], t[through], da[through], db[through], n[through], depth[through]
        hit = a[e] + (b[e] - a[e]) * (da / (da - db))[:, None]
        inside = np.ones(len(e), bool)
        for i in range(3):
            c, d = tris[t, i], tris[t, (i + 1) % 3]
            inside &= np.einsum("ij,ij->i", np.cross(d - c, hit - c), n) >= -1e-9
        for o, q, d, h in zip(edge_owner[e[inside]], tri_owner[t[inside]], depth[inside], hit[inside]):
            if d > worst.get((o, q), (0,))[0]:
                worst[(o, q)] = (d, h)
    return worst


def edges_of(tris, owner):
    """Every edge once; those inside a flat face are left out only when doubled."""
    e = np.concatenate([tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]])
    o = np.concatenate([owner] * 3)
    flip = np.array([tuple(x) > tuple(y) for x, y in np.round(e, 4)])
    e[flip] = e[flip][:, ::-1]
    _, first = np.unique(np.concatenate([np.round(e.reshape(-1, 6), 4), o[:, None]], 1), axis=0, return_index=True)
    return e[first], o[first]


def cross(farm, say):
    good = ~farm.thin & ~farm.ground
    size = (farm.high - farm.low).max(1)
    mine = good[farm.owner]
    small = np.concatenate([shrunk(farm.tris[farm.part[n]], min(DEEP / 2, 0.3 * (farm.high - farm.low)[n].min())) for n in np.flatnonzero(good)])
    owners = farm.owner[mine]
    edges, owner = edges_of(small, owners)
    found = crossings(edges, owner, small, owners, Grid(small, 0.0, 0.15), 0.01)
    pairs = {}
    for (o, q), (d, h) in found.items():
        key = (min(o, q), max(o, q))
        if d > pairs.get(key, (0,))[0]:
            pairs[key] = (d, h)
    for (o, q), (d, h) in sorted(pairs.items(), key=lambda item: -min(item[1][0], size[item[0][0]] / 2, size[item[0][1]] / 2)):
        small, big = (o, q) if size[o] < size[q] else (q, o)
        say("cross", f"{d * 100:.0f} cm at ({h[0]:.2f} {h[1]:.2f} {h[2]:.2f}): {farm.say(small)} | {farm.say(big)}")


def posed(tris, leaf, share):
    o, x, y, z = (np.array(leaf[k]) for k in ("origin", "x", "y", "z"))
    if leaf["kind"] == "drawer":
        return tris + z / np.linalg.norm(z) * leaf["reach"] * share
    axis = y if leaf["kind"] == "door" else x
    axis = axis / np.linalg.norm(axis)
    a = np.radians(leaf["reach"] * share)
    k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
    return (tris - o) @ (np.eye(3) + np.sin(a) * k + (1 - np.cos(a)) * k @ k).T + o


def sweep(farm, say):
    groups = defaultdict(list)
    for number, leaf in farm.leaf.items():
        groups[leaf["id"]].append(number)
    moving = np.isin(farm.owner, list(farm.leaf))
    good = ~farm.thin[farm.owner] & ~moving
    still_owner = farm.owner[good]
    still = np.concatenate([shrunk(farm.tris[farm.part[n]], min(LEAF_DEEP / 2, 0.3 * (farm.high - farm.low)[n].min())) for n in np.unique(still_owner)])
    leaves = {n: shrunk(farm.tris[farm.part[n]], min(LEAF_DEEP / 2, 0.3 * (farm.high - farm.low)[n].min())) for n in farm.leaf}
    worst = {}

    def test(name, mine, others, others_owner, share, what):
        low, high = mine.min((0, 1)) - 0.02, mine.max((0, 1)) + 0.02
        near = ((others.max(1) >= low) & (others.min(1) <= high)).all(1)
        if not near.any():
            return
        theirs, owners = others[near], others_owner[near]
        for edges, tris, back in ((mine, theirs, False), (theirs, mine, True)):
            own = np.full(len(edges), -1) if not back else owners
            e, o = edges_of(edges, own)
            to = owners if not back else np.full(len(mine), -1)
            for (p, q), (d, h) in crossings(e, o, tris, to, Grid(tris), 0.004).items():
                other = q if not back else p
                # What lies in a drawer goes with it.
                if farm.names[other][0].startswith(f"find_{name}_"):
                    continue
                # At its own hinge a leaf turns in its frame or beside the next one: nobody sees in there.
                if leaf["kind"] == "door" and np.hypot(h[0] - leaf["origin"][0], h[2] - leaf["origin"][2]) < HINGE:
                    continue
                key = (name, farm.names[other][0])
                if d > worst.get(key, (0,))[0]:
                    worst[key] = (d, h, share, other, what)

    for name, members in groups.items():
        mine = np.concatenate([leaves[m] for m in members if not farm.thin[m]])
        leaf = farm.leaf[members[0]]
        for share in np.linspace(0, 1, 12):
            here = posed(mine, leaf, share)
            test(name, here, still, still_owner, share, "")
            for other, theirs in groups.items():
                if other == name:
                    continue
                first = farm.leaf[theirs[0]]
                if np.linalg.norm(np.array(first["origin"]) - leaf["origin"]) > 3 or other == leaf.get("waits"):
                    continue
                tris = np.concatenate([leaves[m] for m in theirs])
                owner = np.concatenate([farm.owner[farm.part[m]] for m in theirs])
                for open_share in (0.0, 0.5, 1.0):
                    test(name, here, posed(tris, first, open_share), owner, share, f", that one {open_share:.0%} open")
    for (name, _), (d, h, share, other, what) in sorted(worst.items(), key=lambda item: -item[1][0]):
        say("sweep", f"{d * 100:.0f} cm at {share:.0%} at ({h[0]:.2f} {h[1]:.2f} {h[2]:.2f}): {name} through {farm.say(other)}{what}")


def flicker(farm, say):
    from shapely.geometry import Polygon
    a = farm.tris
    n = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])
    area = np.linalg.norm(n, axis=1) / 2
    n /= np.maximum(area[:, None] * 2, 1e-12)
    good = np.flatnonzero((area > 2e-4) & ~farm.ground[farm.owner])
    grid = Grid(a[good])
    found = defaultdict(lambda: [0.0, None, 0, 0])
    cuts = np.r_[0, np.flatnonzero(np.diff(grid.keys)) + 1, len(grid.keys)]
    seen = set()
    for i in range(len(cuts) - 1):
        t = good[grid.of[cuts[i]:cuts[i + 1]]]
        if len(t) < 2:
            continue
        order = np.lexsort(np.round(n[t], 2).T)
        t = t[order][:3000]
        d = np.einsum("ij,ij->i", a[t, 0], n[t])
        for k in range(1, min(len(t), 60)):
            u, v = t[:-k], t[k:]
            m = (farm.owner[u] != farm.owner[v]) & (np.einsum("ij,ij->i", n[u], n[v]) > 0.9998) & (np.abs(np.einsum("ij,ij->i", a[v].mean(1) - a[u, 0], n[u])) < PLANE)
            for x, y in zip(u[m], v[m]):
                if farm.names[farm.owner[x]][1] == farm.names[farm.owner[y]][1] or (min(x, y), max(x, y)) in seen:
                    continue
                seen.add((min(x, y), max(x, y)))
                side = a[x, 1] - a[x, 0]
                side /= np.linalg.norm(side)
                up = np.cross(n[x], side)
                shared = Polygon(np.stack([a[x] @ side, a[x] @ up], 1)).buffer(0).intersection(Polygon(np.stack([a[y] @ side, a[y] @ up], 1)).buffer(0))
                if shared.area > 1e-4:
                    key = (min(farm.owner[x], farm.owner[y]), max(farm.owner[x], farm.owner[y]))
                    found[key][0] += shared.area
                    found[key][1] = a[x].mean(0)
    for (x, y), (size, at, *_) in sorted(found.items(), key=lambda item: -item[1][0]):
        say("flicker", f"{size * 1e4:.0f} cm2 at ({at[0]:.2f} {at[1]:.2f} {at[2]:.2f}): {farm.say(x)} | {farm.say(y)}")


def solid(farm, say):
    hard = Grid(farm.hard_tris, 0.12)
    size = farm.high - farm.low
    for number in np.argsort(-size.prod(1)):
        if farm.thin[number] or farm.ground[number] or (size[number] > 12).any() or np.sort(size[number])[1] < 0.35 or size[number][1] < 0.35 or number in farm.leaf:
            continue
        p, _ = samples(farm.tris[farm.part[number]], 0.15)
        which, triangle = hard.near(p)
        far = np.full(len(p), 9.0)
        np.minimum.at(far, which, distance(p[which], farm.hard_tris[triangle]))
        bare = (far > 0.12).mean()
        if bare > 0.5:
            say("walked through", f"{bare:.0%} of {farm.say(number)}")
    eye = Grid(farm.tris, 0.15)
    for number, name in enumerate(farm.hard_names):
        mine = farm.hard_tris[farm.hard_owner == number]
        if "bounds" in name or len(mine) > 20000:
            continue
        p, _ = samples(mine, 0.3)
        which, triangle = eye.near(p)
        far = np.full(len(p), 9.0)
        np.minimum.at(far, which, distance(p[which], farm.tris[triangle]))
        bare = far > 0.15
        if bare.mean() > 0.15 and bare.sum() > 12:
            say("not seen", f"{bare.mean():.0%} of {name}, {bare.sum()} points about {np.round(np.median(p[bare], 0), 2)}")


if __name__ == "__main__":
    here = Farm(sys.argv[1])
    lines = defaultdict(list)
    for test in sys.argv[2:] or ["hang", "cross", "sweep", "flicker", "solid"]:
        {"hang": hang, "cross": cross, "sweep": sweep, "flicker": flicker, "solid": solid}[test](here, lambda kind, text: lines[kind].append(text))
    with open(sys.argv[1] + "/faults.txt", "a" if sys.argv[2:] else "w") as file:
        for kind, found in lines.items():
            file.write(f"== {kind}: {len(found)}\n" + "\n".join(found) + "\n")
            print(kind, len(found))
