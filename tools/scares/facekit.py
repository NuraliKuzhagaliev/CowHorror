"""One head for every scare: a cage of 19 rows and 11 columns a side, bent to the person by a function, with a mouth and
eyes that are real openings. Three blend shapes:
  * `mouth_open`  0..1: the jaw comes down further than a jaw goes, the cheeks are drawn in, the tendons of the neck stand out;
  * `eyes_wide`   0..1: the lids leave the ball;
  * `eyes_shut`   0..1: the upper lid comes down on the lower one.
The picture is painted by place in space (centimetres from the chin's foot, x to the person's left, z to the front), so what is
painted lies where it is modelled, whatever the cage was bent to. Read `cage` as a drawing: each row from the middle to the back."""

from __future__ import annotations

import math

import numpy as np

from glbkit import Mesh

COLLAR, NECK, THROAT, UNDER, CHIN, CREASE, LIP_LOW, LIP_UP, NOSE_BASE, NOSE_TIP, BAG, LID_LOW, LID_UP, FOLD, BROW, FOREHEAD, HAIRLINE, TOP, CROWN = range(19)
COLUMNS = 11
CORNER = 3          # the column where the lips meet
EYE = (2, 5)        # the columns of the eye's corners

CAGE = {
    COLLAR: [(0, -8.5, 4.6), (1.4, -8.5, 4.5), (2.7, -8.5, 4.0), (3.9, -8.5, 3.0), (4.8, -8.5, 1.6), (5.4, -8.5, 0.0), (5.5, -8.4, -1.8), (5.2, -8.2, -3.4), (4.2, -8.0, -5.0), (2.3, -7.8, -6.2), (0, -7.7, -6.6)],
    NECK: [(0, -4.2, 4.3), (1.3, -4.2, 4.4), (2.5, -4.2, 3.9), (3.7, -4.1, 3.0), (4.6, -4.0, 1.6), (5.2, -3.8, 0.0), (5.4, -3.6, -1.8), (5.1, -3.3, -3.6), (4.2, -3.0, -5.4), (2.3, -2.8, -6.7), (0, -2.7, -7.2)],
    THROAT: [(0, -0.5, 5.0), (1.2, -0.5, 4.9), (2.4, -0.5, 4.5), (3.4, -0.4, 3.8), (4.3, -0.2, 2.7), (5.0, 0.2, 1.2), (5.5, 0.9, -0.6), (5.5, 1.6, -2.8), (4.7, 1.8, -5.4), (2.6, 2.0, -7.2), (0, 2.0, -7.9)],
    UNDER: [(0, 0.1, 9.6), (1.3, 0.1, 9.4), (2.4, 0.2, 8.8), (3.4, 0.5, 7.4), (4.4, 1.0, 5.7), (5.4, 1.7, 3.4), (6.1, 2.6, 0.9), (6.2, 3.6, -1.8), (5.6, 4.0, -5.4), (3.1, 4.2, -8.4), (0, 4.2, -9.4)],
    CHIN: [(0, 1.7, 10.7), (1.3, 1.7, 10.5), (2.5, 1.8, 9.9), (3.6, 2.0, 8.7), (4.7, 2.4, 6.8), (5.9, 3.0, 4.2), (6.7, 3.7, 1.5), (6.9, 4.6, -1.4), (6.3, 5.0, -5.6), (3.6, 5.4, -9.0), (0, 5.4, -10.1)],
    CREASE: [(0, 3.7, 10.1), (1.2, 3.7, 10.0), (2.4, 3.7, 9.6), (3.7, 3.8, 8.7), (5.1, 4.0, 7.0), (6.4, 4.3, 4.5), (7.2, 4.8, 1.8), (7.4, 5.4, -1.2), (6.8, 6.0, -5.7), (3.9, 6.4, -9.4), (0, 6.4, -10.5)],
    LIP_LOW: [(0, 5.2, 11.0), (1.1, 5.25, 10.8), (2.1, 5.35, 10.3), None, None, None, None, None, None, None, None],
    LIP_UP: [(0, 5.8, 11.2), (1.1, 5.9, 11.0), (2.1, 5.75, 10.4), (3.1, 5.5, 9.6), (5.0, 5.7, 7.6), (6.7, 5.9, 4.8), (7.5, 6.2, 2.0), (7.7, 6.8, -1.0), (7.2, 7.4, -5.7), (4.2, 8.0, -9.7), (0, 8.0, -10.8)],
    NOSE_BASE: [(0, 7.5, 11.3), (1.6, 7.6, 10.7), (2.6, 7.6, 9.9), (3.9, 7.7, 9.1), (5.6, 7.9, 7.5), (7.1, 8.1, 5.0), (7.9, 8.3, 2.2), (8.1, 8.6, -0.8), (7.6, 9.2, -5.6), (4.5, 10.0, -9.9), (0, 10.0, -11.0)],
    NOSE_TIP: [(0, 8.8, 13.2), (1.6, 8.9, 11.1), (2.7, 9.2, 9.9), (4.2, 9.6, 9.3), (5.8, 10.0, 8.1), (7.3, 10.3, 5.6), (8.1, 10.4, 2.4), (8.3, 10.6, -0.6), (7.9, 11.0, -5.4), (4.8, 12.0, -9.9), (0, 12.0, -11.1)],
    BAG: [(0, 11.0, 11.7), (1.0, 11.0, 10.3), (2.0, 10.9, 9.2), (3.3, 10.6, 9.1), (4.6, 10.7, 8.6), (6.6, 11.4, 6.6), (8.1, 11.8, 2.6), (8.4, 12.0, -0.5), (8.1, 12.6, -5.2), (5.0, 13.8, -9.7), (0, 13.8, -11.0)],
    LID_LOW: [None, None, None, (2.8, 11.65, 8.95), (3.9, 11.7, 8.65), None, None, None, None, None, None],
    LID_UP: [(0, 12.3, 10.6), (0.9, 12.2, 9.6), (1.75, 12.0, 8.5), (2.75, 12.7, 9.1), (3.9, 12.7, 8.75), (5.0, 12.2, 7.4), (8.0, 12.9, 2.9), (8.6, 13.0, -0.5), (8.3, 14.2, -5.0), (5.2, 15.6, -9.4), (0, 15.6, -10.8)],
    FOLD: [(0, 13.4, 10.2), (1.0, 13.3, 9.3), (1.9, 13.2, 8.6), (2.8, 13.5, 8.8), (4.2, 13.6, 8.4), (5.7, 13.4, 6.9), (7.9, 14.1, 3.0), (8.7, 14.3, -0.5), (8.4, 15.8, -4.7), (5.3, 17.4, -8.9), (0, 17.4, -10.3)],
    BROW: [(0, 14.6, 10.8), (1.2, 14.5, 10.7), (2.3, 14.6, 10.5), (3.6, 14.9, 10.0), (5.1, 14.9, 8.9), (6.7, 14.6, 6.8), (8.0, 15.5, 3.2), (8.7, 16.0, -0.5), (8.3, 17.6, -4.3), (5.3, 19.3, -8.1), (0, 19.3, -9.4)],
    FOREHEAD: [(0, 17.4, 10.6), (1.5, 17.4, 10.5), (2.9, 17.4, 10.2), (4.3, 17.4, 9.6), (5.6, 17.4, 8.4), (6.9, 17.3, 6.2), (8.0, 17.7, 3.0), (8.6, 18.4, -0.6), (7.9, 20.0, -3.9), (5.0, 21.4, -6.9), (0, 21.6, -8.0)],
    HAIRLINE: [(0, 20.6, 9.3), (1.5, 20.6, 9.2), (2.9, 20.5, 8.9), (4.2, 20.3, 8.2), (5.4, 20.0, 7.1), (6.5, 19.9, 5.4), (7.5, 20.1, 2.8), (7.9, 20.8, -0.6), (7.1, 22.0, -3.4), (4.4, 23.2, -5.4), (0, 23.4, -6.0)],
    TOP: [(0, 23.5, 5.8), (1.3, 23.5, 5.7), (2.6, 23.4, 5.4), (3.8, 23.2, 4.8), (4.8, 23.0, 4.0), (5.6, 22.8, 2.8), (6.1, 22.8, 1.2), (6.1, 23.2, -0.8), (5.2, 23.8, -2.3), (3.0, 24.3, -3.3), (0, 24.4, -3.6)],
    CROWN: [(0, 25.0, 0.6)] * COLUMNS,
}
# How much of the jaw's fall a place takes, by its column.
FALL = {
    THROAT: (.42, .42, .38, .3, .2, .12, .05, 0), UNDER: (1, 1, 1, .97, .86, .62, .3, .08), CHIN: (1, 1, 1, .96, .84, .58, .28, .06),
    CREASE: (1, 1, 1, .9, .68, .42, .2, .04), LIP_LOW: (1, 1, 1, .5, .42, .28, .12, .02), LIP_UP: (0, 0, 0, .5, .42, .28, .12, .02),
    NOSE_BASE: (0, 0, .02, .1, .16, .12, .05, 0), NOSE_TIP: (0, 0, 0, .02, .04, .03, 0, 0),
}
HINGE = np.array([0.0, 9.5, 0.0])
# The columns' places across the picture (centimetres of skin, the back squeezed).
ACROSS = (0, 1.7, 3.1, 4.6, 6.4, 8.8, 11.2, 12.8, 14.2, 15.6, 17.0)
HIGH = (-9.0, 25.6)


def smooth(low: float, high: float, x):
    t = np.clip((np.asarray(x, float) - low) / (high - low), 0.0, 1.0)
    return t * t * (3 - 2 * t)


class Face:
    """`bend(row, column, point) -> point` makes the person; `jaw` = (degrees, centimetres down, forward)."""

    def __init__(self, bend=lambda row, column, at: at, jaw=(20.0, 3.4, 1.0), eye=(3.3, 12.15, 7.05), ball=1.85, lids=(0.85, 0.6), skew=0.0,
                 brow_lift=(0.0, 0.0), teeth=(10, 1.5, 1.35), gap=0.12) -> None:
        self.bend, self.jaw, self.eye, self.ball, self.lids, self.skew = bend, jaw, np.array(eye), ball, lids, skew
        self.brow_lift, self.teeth, self.gap = brow_lift, teeth, gap
        self.base = {}
        for row, places in CAGE.items():
            for column in range(COLUMNS):
                at = places[column]
                if at is None:
                    at = CAGE[LIP_UP if row == LIP_LOW else LID_UP][column]
                self.base[row, column] = np.array(bend(row, column, np.array(at, float)), float)

    # ------------------------------------------------------------ the two shapes
    def fall(self, at: np.ndarray, share: float, side: int = 1) -> np.ndarray:
        """Where the jaw takes a place. A jaw that is skewed goes to one side: that is undone by the mirror of the other half."""
        angle = math.radians(self.jaw[0]) * share
        way = at - HINGE
        c, s = math.cos(angle), math.sin(angle)
        out = HINGE + np.array([way[0], way[1] * c - way[2] * s, way[2] * c + way[1] * s])
        return out + np.array([self.skew * share * side, -self.jaw[1] * share, self.jaw[2] * share])

    def opened(self, row: int, column: int, side: int = 1) -> np.ndarray:
        at = self.base[row, column]
        share = FALL[row][column] if row in FALL and column < 8 else 0.0
        out = self.fall(at, share, side)
        if row == LIP_LOW and column < CORNER:
            out += (0.0, -0.55, -0.25)
        if row == CREASE and column < CORNER:
            out += (0.0, -0.25, -0.2)
        if row == LIP_UP and column <= CORNER:
            out += ((0.15, 0.75, 0.1), (0.2, 0.75, 0.1), (0.55, 0.6, 0.0), (0.35, 0.3, -0.35))[column]
        if row == NOSE_BASE and 0 < column < 4:
            out += (0.15, 0.35, 0.15)
        # The cheeks go in over the teeth, the skin over the jaw stretches flat.
        if row in (CREASE, LIP_UP, NOSE_BASE) and column in (4, 5):
            out += np.array([-1.25 if column == 4 else -1.0, 0.0, -1.35 if column == 4 else -1.0])
        # The bones over them come out, the sockets and the temples sink.
        if row == NOSE_TIP and column in (3, 4, 5):
            out += (0.25, 0.4, 0.45)
        if row in (BAG, FOLD) and 2 <= column <= 5:
            out += (0.0, 0.0, -0.4)
        if row in (FOLD, BROW, FOREHEAD) and column == 6:
            out += (-0.5, 0.0, -0.3)
        if row == BROW and 1 <= column <= 5:
            out += (0.0, -0.1, 0.35)
        # Tendons: every second column of the neck stands out, the ones between sink.
        if row in (COLLAR, NECK, THROAT) and column < 8:
            out *= np.array([1.0, 1.0, 1.0]) + np.array([1.0, 0.0, 1.0]) * ((0.17 if column in (2, 5) else -0.1) * (1.0 if row == NECK else 0.6))
        return out

    def wide(self, row: int, column: int) -> np.ndarray:
        out = self.base[row, column].copy()
        inner = column in (3, 4)
        if row == LID_UP and inner:
            out += (0.0, self.lids[0], -0.12)
        elif row == LID_LOW and inner:
            out += (0.0, -self.lids[1], -0.05)
        elif row == LID_UP and column == EYE[0]:
            out += (-0.1, 0.0, 0.0)
        elif row == FOLD and 1 <= column <= 5:
            out += (0.0, self.lids[0] * 0.55, -0.1)
        elif row == BAG and 2 <= column <= 5:
            out += (0.0, -self.lids[1] * 0.4, 0.1)
        elif row == BROW and column < 7:
            out += (0.0, self.brow_lift[0] + (self.brow_lift[1] - self.brow_lift[0]) * min(column, 5) / 5.0, 0.0)
        elif row == FOREHEAD and column < 6:
            out += (0.0, 0.3 * self.brow_lift[0], 0.0)
        return out

    def shut(self, row: int, column: int) -> np.ndarray:
        out = self.base[row, column].copy()
        if row == LID_UP and column in (3, 4):
            out = self.base[LID_LOW, column] + (0.0, 0.1, 0.32)
        elif row == LID_LOW and column in (3, 4):
            out += (0.0, 0.02, 0.24)
        elif row == FOLD and 2 <= column <= 5:
            out += (0.0, -0.45, 0.1)
        return out

    # ------------------------------------------------------------ the mesh
    def skin(self, tile, weights) -> Mesh:
        """`tile` = (left, top, wide, high) on the picture, 0..1; `weights(row, column) -> {bone: share}`."""
        mesh, known = Mesh(), {}

        def place(row: int, column: int, side: int) -> int:
            if row == LIP_LOW and column >= CORNER:
                row = LIP_UP
            if row == LID_LOW and not EYE[0] < column < EYE[1]:
                row = LID_UP
            key = (row, column, side if 0 < column else 1)
            # The seam of the picture runs down the back: there the two sides keep points of their own.
            if key not in known:
                mirror = np.array([key[2], 1.0, 1.0])
                at = self.base[row, column]
                across = ACROSS[column] / ACROSS[-1] * key[2] * 0.5 + 0.5
                up = (HIGH[1] - at[1]) / (HIGH[1] - HIGH[0])
                if row == CROWN:
                    up = 0.004
                uv = (tile[0] + across * tile[2], tile[1] + up * tile[3])
                opened = self.opened(row, column, key[2]) * mirror
                known[key] = mesh.point(at * mirror, uv, weights(row, column), {"mouth_open": opened, "eyes_wide": self.wide(row, column) * mirror,
                                                                                        "eyes_shut": self.shut(row, column) * mirror})
            return known[key]

        for row in range(COLLAR, CROWN):
            for column in range(COLUMNS - 1):
                if row == LIP_LOW and column < CORNER or row == LID_LOW and EYE[0] <= column < EYE[1]:
                    continue
                long_way = row in (UNDER, CREASE) or row == NOSE_TIP and column == 0 or row in (LIP_UP, NOSE_BASE) and column >= 3
                for side in (1, -1):
                    a, b, c, d = (place(row, column, side), place(row, column + 1, side), place(row + 1, column + 1, side), place(row + 1, column, side))
                    if side > 0:
                        mesh.quad(a, b, c, d, long_way)
                    else:
                        mesh.quad(b, a, d, c, not long_way)
        self.known = known
        return mesh

    def throat(self, tile, weights) -> Mesh:
        """The black inside of the mouth: a bag from the lips back, and a low tongue."""
        mesh, rings = Mesh(), []
        lips = [(LIP_UP, c, 1) for c in range(CORNER + 1)] + [(LIP_LOW, c, 1) for c in range(CORNER - 1, -1, -1)]
        lips += [(LIP_LOW, c, -1) for c in range(1, CORNER)] + [(LIP_UP, c, -1) for c in range(CORNER, 0, -1)]
        for deep, (back, narrow, dark) in enumerate(((0.0, 1.0, 0.08), (2.2, 0.97, 0.5), (7.5, 0.55, 0.95))):
            ring = []
            for row, column, side in lips:
                mirror = np.array([side, 1.0, 1.0])
                middle = np.array([0.0, 5.5, 0.0])
                at, opened = self.base[row, column], self.opened(row, column, side)
                wide_middle = (self.opened(LIP_UP, 0) + self.opened(LIP_LOW, 0)) * np.array([0.0, 0.5, 0.0])
                inside = middle + (at - middle) * (narrow, narrow, 1.0) - (0, 0, back)
                inside_open = wide_middle + (opened - wide_middle) * (narrow, narrow, 1.0) - (0, 0, back)
                ring.append(mesh.point(inside * mirror, (tile[0] + tile[2] * (0.1 + 0.8 * len(ring) / len(lips)), tile[1] + tile[3] * dark), weights,
                                       {"mouth_open": inside_open * mirror}))
            rings.append(ring)
        for near, far in zip(rings, rings[1:]):
            for i in range(len(near)):
                k = (i + 1) % len(near)
                mesh.quad(near[k], near[i], far[i], far[k])
        first = rings[-1]
        for i in range(1, len(first) - 1):
            mesh.faces.append((first[0], first[i + 1], first[i]))
        return mesh

    def rows_of_teeth(self, tile, weights) -> Mesh:
        """Each tooth is a wedge of its own: they stand apart, no two alike. The upper row stays, the lower one falls with the jaw."""
        mesh = Mesh()
        count, high_up, high_low = self.teeth
        random = np.random.default_rng(7)
        for is_upper in (True, False):
            n = count if is_upper else count - 1
            for i in range(n):
                share = (i + 0.5) / n * 2.0 - 1.0
                half = 2.55 / n * 1.0
                middle = share * 2.55
                long = (high_up if is_upper else high_low) * (1.0 - 0.28 * abs(share)) * random.uniform(0.78, 1.12)
                lean = random.uniform(-0.12, 0.12)
                gum = 6.35 if is_upper else 4.55
                tip = gum - long if is_upper else gum + long
                out = []
                for x, y, thick in ((middle - half * (1 - self.gap), gum, 0.0), (middle + half * (1 - self.gap), gum, 0.0),
                                    (middle + half * (0.86 - self.gap) + lean, tip, 0.1), (middle - half * (0.86 - self.gap) + lean, tip, 0.1),
                                    (middle + half * 0.6 + lean, tip, 0.7), (middle - half * 0.6 + lean, tip, 0.7)):
                    at = np.array([x, y, 9.75 - 0.2 * x * x - thick]) + (self.bend(LIP_UP, 0, np.array([0.0, 5.8, 11.2])) - (0.0, 5.8, 11.2))
                    down = at + np.array([0.0, 0.25, 0.0]) if is_upper else self.fall(at, 1.0) + np.array([0.0, 0.1, 0.0])
                    root = abs(y - gum) < 0.01
                    uv = (tile[0] + tile[2] * ((i + (0.1 if x < middle else 0.9)) / n), tile[1] + tile[3] * (0.06 if root else 0.9) * 0.5 + (0.0 if is_upper else tile[3] * 0.5))
                    out.append(mesh.point(at, uv, weights, {"mouth_open": down}))
                a, b, c, d, e, f = out
                if is_upper:
                    mesh.quad(d, c, b, a)
                    mesh.quad(f, e, c, d)
                else:
                    mesh.quad(a, b, c, d)
                    mesh.quad(d, c, e, f)
        return mesh

    def balls(self, tile, weights) -> Mesh:
        """The eyes: a piece of a ball behind each pair of lids; the picture's middle is where it looks."""
        mesh = Mesh()
        steps = (-1.0, -0.36, 0.36, 1.0)
        for side in (1, -1):
            grid = []
            for up in steps:
                line = []
                for across in steps:
                    yaw, pitch = across * 1.05, up * 0.95
                    way = np.array([math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch)])
                    line.append(mesh.point(self.eye * (side, 1, 1) + way * self.ball, (tile[0] + tile[2] * (0.5 + 0.48 * across), tile[1] + tile[3] * (0.5 - 0.48 * up)), weights))
                grid.append(line)
            for r in range(3):
                for c in range(3):
                    mesh.quad(grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c])
        return mesh

    def ears(self, tile, weights, size: float = 1.0) -> Mesh:
        mesh = Mesh()
        shape = ((0.0, 9.2, 0.4, 0.0), (0.9, 8.6, -0.6, 0.35), (1.5, 10.6, -1.3, 0.9), (1.7, 12.9, -1.6, 1.2), (0.9, 14.3, -0.9, 0.8), (0.0, 13.6, 0.5, 0.0))
        for side in (1, -1):
            root = self.base[NOSE_TIP, 7][0] - 0.15
            rim = [mesh.point(((root + out * size) * side, 11.4 + (y - 11.4) * size, z), (tile[0] + tile[2] * (0.1 + 0.8 * abs(back) / 1.2), tile[1] + tile[3] * (14.5 - y) / 6.2), weights) for back, y, z, out in shape]
            back = [mesh.point(((root - 0.1) * side, 11.4 + (y - 11.4) * size, -2.2), (tile[0] + tile[2] * 0.9, tile[1] + tile[3] * 0.5), weights) for y in (8.8, 13.8)]
            order = [(0, 1, 2), (0, 2, 5), (5, 2, 3), (5, 3, 4)]
            for a, b, c in order:
                mesh.faces.append((rim[a], rim[b], rim[c]) if side > 0 else (rim[c], rim[b], rim[a]))
            for a, b, c in ((rim[1], back[0], rim[2]), (rim[2], back[0], back[1]), (rim[2], back[1], rim[3]), (rim[3], back[1], rim[4])):
                mesh.faces.append((a, b, c) if side > 0 else (c, b, a))
        return mesh


# ------------------------------------------------------------------ painting
class Canvas:
    """A picture whose every texel knows where on the skin it lies."""

    def __init__(self, size: int) -> None:
        self.size = size
        self.rgb = np.zeros((size, size, 3))
        self.at = np.full((size, size, 3), np.nan)
        self.normal = np.zeros((size, size, 3))
        self.random = np.random.default_rng(11)

    def lay(self, mesh: Mesh, shade: np.ndarray | None = None) -> np.ndarray:
        """Finds the places of a mesh's texels. Returns the mask, grown a little over its edge; `shade` is spread too."""
        points, uvs = np.array(mesh.points), np.array(mesh.uvs) * self.size
        normals = np.zeros_like(points)
        for a, b, c in mesh._solid():
            n = np.cross(points[b] - points[a], points[c] - points[a])
            for i in (a, b, c):
                normals[i] += n
        normals /= np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-9)
        mask = np.zeros((self.size, self.size), bool)
        self.shade = np.ones((self.size, self.size))
        for a, b, c in mesh._solid():
            pa, pb, pc = uvs[a], uvs[b], uvs[c]
            low = np.floor(np.minimum(np.minimum(pa, pb), pc) - 1.5).astype(int).clip(0, self.size - 1)
            top = np.ceil(np.maximum(np.maximum(pa, pb), pc) + 1.5).astype(int).clip(0, self.size - 1)
            area = (pb[0] - pa[0]) * (pc[1] - pa[1]) - (pb[1] - pa[1]) * (pc[0] - pa[0])
            if abs(area) < 1e-9:
                continue
            ys, xs = np.mgrid[low[1]:top[1] + 1, low[0]:top[0] + 1]
            x, y = xs + 0.5, ys + 0.5
            wb = ((x - pa[0]) * (pc[1] - pa[1]) - (y - pa[1]) * (pc[0] - pa[0])) / area
            wc = ((pb[0] - pa[0]) * (y - pa[1]) - (pb[1] - pa[1]) * (x - pa[0])) / area
            wa = 1 - wb - wc
            reach = 1.2 / max(math.sqrt(abs(area)), 1.0)
            fresh = ~mask[ys, xs]
            inside = (wa > -1e-6) & (wb > -1e-6) & (wc > -1e-6)
            near = (wa > -reach) & (wb > -reach) & (wc > -reach)
            for kind in (inside, near & fresh):
                yy, xx = ys[kind], xs[kind]
                w = np.stack([wa[kind], wb[kind], wc[kind]], 1)
                self.at[yy, xx] = w @ points[[a, b, c]]
                n = w @ normals[[a, b, c]]
                self.normal[yy, xx] = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
                if shade is not None:
                    self.shade[yy, xx] = np.clip(w @ shade[[a, b, c]], 0, 1)
                mask[yy, xx] = True
        return mask

    def noise(self, scale: float, seed: int = 0, stretch=(1.0, 1.0, 1.0)) -> np.ndarray:
        """Smooth noise in space, -1..1, blots of about `scale` centimetres."""
        random = np.random.default_rng(100 + seed)
        at = np.nan_to_num(self.at) / scale / np.array(stretch)
        out = np.zeros(at.shape[:2])
        for _ in range(9):
            way = random.normal(size=3)
            out += np.sin(at @ way * 2.2 + random.uniform(0, 7))
        return np.clip(out / 4.0, -1, 1)

    def grain(self, seed: int = 0) -> np.ndarray:
        return np.random.default_rng(200 + seed).uniform(-1, 1, (self.size, self.size))

    def blot(self, centre, radius, both: bool = True) -> np.ndarray:
        """1 at the middle of an egg in space, 0 on its rim; on both halves of the face."""
        at = np.nan_to_num(self.at, nan=1e6).copy()
        if both:
            at[..., 0] = np.abs(at[..., 0])
        away = np.linalg.norm((at - np.array(centre)) / np.array(radius, float), axis=2)
        return 1.0 - smooth(0.0, 1.0, away)

    def line(self, points, wide: float, both: bool = True) -> np.ndarray:
        """1 on a line through these places, 0 `wide` centimetres off it."""
        at = np.nan_to_num(self.at, nan=1e6).copy()
        if both:
            at[..., 0] = np.abs(at[..., 0])
        out = np.zeros(at.shape[:2])
        points = [np.array(p, float) for p in points]
        for a, b in zip(points, points[1:]):
            way = b - a
            t = np.clip(((at - a) @ way) / max(way @ way, 1e-9), 0, 1)[..., None]
            out = np.maximum(out, 1.0 - np.clip(np.linalg.norm(at - a - way * t, axis=2) / wide, 0, 1))
        return out

    def mix(self, mask: np.ndarray, colour, share) -> None:
        """This colour over what is there, by a share per texel."""
        amount = (np.asarray(share) * mask)[..., None]
        self.rgb = self.rgb * (1 - amount) + np.array(colour, float) * amount

    def darken(self, mask: np.ndarray, share) -> None:
        self.rgb *= (1 - np.asarray(share) * mask)[..., None]


def hollows(meshes: list[Mesh], shape: str | None = None, rays: int = 40, far: float = 9.0) -> list[np.ndarray]:
    """How open each point of the first mesh lies to the air (1) or how deep in a hollow (0)."""
    points, faces = [], []
    first = 0
    for mesh in meshes:
        at = np.array(mesh.points)
        for i, to in mesh.shapes.get(shape, {}).items() if shape else ():
            at[i] = to
        points.append(at)
        faces.append(np.array(mesh._solid()) + first)
        first += len(at)
    every, solid = np.concatenate(points), np.concatenate(faces)
    a, e1, e2 = every[solid[:, 0]], every[solid[:, 1]] - every[solid[:, 0]], every[solid[:, 2]] - every[solid[:, 0]]
    normals = np.zeros_like(points[0])
    for f in faces[0]:
        normals[f] += np.cross(points[0][f[1]] - points[0][f[0]], points[0][f[2]] - points[0][f[0]])
    normals /= np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-9)
    random = np.random.default_rng(3)
    ways = random.normal(size=(rays, 3))
    ways /= np.linalg.norm(ways, axis=1, keepdims=True)
    out = np.zeros(len(points[0]))
    for i, (p, n) in enumerate(zip(points[0], normals)):
        d = ways * np.where(ways @ n > 0, 1, -1)[:, None] + n * 0.35
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        o = p + n * 0.08
        h = np.cross(d[:, None, :], e2[None])
        det = (h * e1[None]).sum(2)
        det = np.where(np.abs(det) < 1e-9, 1e-9, det)
        s = o - a
        u = (h * s[None]).sum(2) / det
        q = np.cross(s, e1)
        v = (d[:, None, :] * q[None]).sum(2) / det
        t = (q * e2).sum(1)[None] / det
        hit = (u >= 0) & (v >= 0) & (u + v <= 1) & (t > 0.01) & (t < far)
        blocked = np.where(hit, 1.0 - t / far, 0.0).max(1)
        out[i] = 1.0 - blocked.mean()
    return [out]


def paint_eye(canvas: Canvas, box, iris=(60, 52, 40), size: float = 0.2, white=(206, 198, 176), veins: float = 0.5, lid: float = 0.75) -> None:
    """The ball's tile: a dirty white in the shadow of the upper lid, a small iris, a pin of a pupil and one spark."""
    left, top, wide, high = box
    ys, xs = np.mgrid[0:high, 0:wide]
    x, y = (xs + 0.5) / wide * 2 - 1, (ys + 0.5) / high * 2 - 1
    r = np.hypot(x, y)
    rgb = np.ones((high, wide, 3)) * np.array(white, float)
    random = np.random.default_rng(5)
    rim = smooth(0.45, 1.0, r)[..., None]
    rgb = rgb * (1 - rim * 0.55) + np.array([120, 62, 50]) * rim * 0.55
    red = (random.uniform(size=(high, wide)) < 0.3 * veins) & (r > 0.38)
    rgb[red] = rgb[red] * 0.6 + np.array([140, 40, 34]) * 0.4
    rgb *= (1 - lid * smooth(0.12, -0.55, y))[..., None]
    rgb[r < size * 1.22] = np.array(iris) * 0.4
    rgb[r < size * 0.95] = iris
    rgb[r < size * 0.5] = (6, 5, 6)
    spark = (np.abs(x + size * 0.55) < 1.3 / wide) & (np.abs(y + size * 0.6) < 1.3 / high)
    rgb[spark] = (255, 252, 240)
    canvas.rgb[top:top + high, left:left + wide] = rgb


def paint_mouth(canvas: Canvas, box) -> None:
    """The bag: gums at its lip, then dark red, then nothing."""
    left, top, wide, high = box
    depth = np.linspace(0, 1, high)[:, None, None]
    rgb = np.array([78, 26, 24]) * (1 - smooth(0.0, 0.3, depth)) + np.array([5, 2, 3]) * smooth(0.0, 0.3, depth)
    canvas.rgb[top:top + high, left:left + wide] = rgb + canvas.grain(8)[top:top + high, left:left + wide, None] * 4 * (1 - depth)


def paint_teeth(canvas: Canvas, box, colour=(196, 176, 126)) -> None:
    """Two rows: gum at the root, then the tooth, brown at the neck."""
    left, top, wide, high = box
    random = np.random.default_rng(9)
    half = high // 2
    for row in range(2):
        for x in range(wide):
            tone = random.uniform(0.8, 1.06)
            for y in range(half):
                share = y / max(half - 1, 1)
                c = np.array(colour) * tone * (0.62 + 0.42 * share)
                if share < 0.22:
                    c = np.array([104, 40, 36]) * random.uniform(0.8, 1.05)
                elif share < 0.36:
                    c = np.array([120, 88, 48]) * tone
                canvas.rgb[top + row * half + y, left + x] = c
