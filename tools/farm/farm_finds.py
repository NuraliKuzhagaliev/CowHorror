"""The small things that lie in the farm's furniture, drawn in numbers (docs/FARM_MENDS.md). Every one is a function that fills a `Pile`, standing at
0, 0, 0 with its front towards +Z, in metres. Most of it is cut out of the artist's sheet of toys: 32 flat colours and pictures, one draw call a find.
What a player reads when he looks at one is FIND_<WORD> in localization/farm_life.csv."""
import numpy as np

TOYS = "fh_toys"
# (row, column) on that sheet.
BROWN, TAN, GREY, CREAM, OAK, RUST, RED, BLUE = [(0, i) for i in range(8)]
MUSTARD, GREEN, MILK, BLACK, ASH, UMBER, PINK, WHITE = [(1, i) for i in range(8)]
MAROON, SLATE, BURNT, LINEN, FACE, SCRATCHED = [(2, i) for i in range(6)]
BLOCKS, STRIPES, COWHIDE, CLOCK = (3, 4), (3, 6), (4, 1), (4, 6)


class Pile:
    def __init__(self):
        self.parts = {}

    def _put(self, material, points, normals, uvs, triangles, tint):
        had = self.parts.setdefault(material, [[], [], [], [], []])
        first = sum(len(p) for p in had[0])
        colours = np.ones((len(points), 4))
        colours[:, :3] = tint
        for list_, more in zip(had, (points, normals, uvs, triangles + first, colours)):
            list_.append(more)

    def surfaces(self):
        return {material: tuple(np.vstack(part) for part in parts) for material, parts in self.parts.items()}

    def faces(self, quads, paint, turn=None, tint=1.0, metres=0.4):
        """Flat four-cornered faces, each told round its edge, seen from where it goes round against the clock. `paint`: a field of the sheet, or a
        material whose picture covers so many metres."""
        sheet = isinstance(paint, tuple)
        points, normals, uvs, triangles = [], [], [], []
        for quad in quads:
            q = np.array(quad, float)
            n = np.cross(q[1] - q[0], q[2] - q[0])
            n = n if np.linalg.norm(n) > 1e-12 else np.cross(q[2] - q[0], q[3] - q[0])
            a, b = np.linalg.norm(q[1] - q[0]), np.linalg.norm(q[3] - q[0])
            corner = np.array([[0, 1], [1, 1], [1, 0], [0, 0]], float)
            uvs.append((np.array([paint[1], paint[0]]) + 0.06 + corner * 0.88) / 8 if sheet else corner * [a / metres, b / metres])
            triangles += [[len(points) * 4 + i for i in t] for t in ((0, 1, 2), (0, 2, 3))]
            points.append(q)
            normals.append(np.repeat([n / max(np.linalg.norm(n), 1e-9)], 4, 0))
        points, normals = np.vstack(points), np.vstack(normals)
        if turn is not None:
            points, normals = _turned(points, normals, *turn)
        self._put(TOYS if sheet else paint, points, normals, np.vstack(uvs), np.array(triangles), tint)

    def box(self, low, high, paint, turn=None, tint=1.0, metres=0.4, front=None):
        """`front`: another paint for the face towards +Z."""
        (a, b, c), (x, y, z) = low, high
        sides = [[(a, b, c), (a, b, z), (a, y, z), (a, y, c)], [(x, b, z), (x, b, c), (x, y, c), (x, y, z)], [(x, b, c), (a, b, c), (a, y, c), (x, y, c)],
                 [(a, y, z), (x, y, z), (x, y, c), (a, y, c)], [(a, b, c), (x, b, c), (x, b, z), (a, b, z)]]
        face = [(a, b, z), (x, b, z), (x, y, z), (a, y, z)]
        self.faces(sides if front else [*sides, face], paint, turn, tint, metres)
        if front:
            self.faces([face], front, turn, tint, metres)

    def drum(self, foot, radius, height, paint, sides=7, top=None, turn=None, tint=1.0, lid=None, metres=0.4):
        """Upright from `foot`; `lid`: another paint for its upper end. `turn` lays it down."""
        foot, top = np.array(foot, float), radius if top is None else top
        around = [2 * np.pi * i / sides for i in range(sides + 1)]
        low = [foot + [np.sin(a) * radius, 0, np.cos(a) * radius] for a in around]
        high = [foot + [np.sin(a) * top, height, np.cos(a) * top] for a in around]
        self.faces([[low[i], low[i + 1], high[i + 1], high[i]] for i in range(sides)], paint, turn, tint, metres)
        for ring, paint_, back in ((high, lid or paint, False), (low, paint, True)):
            middle = np.mean(ring[:-1], axis=0)
            fans = [[middle, ring[i], ring[i + 1], ring[i + 1]] for i in range(sides)]
            self.faces([[f[0], f[2], f[1], f[1]] for f in fans] if back else fans, paint_, turn, tint, metres)

    def sheet(self, middle, wide, long, paint, yaw=0.0, tint=1.0, metres=0.4, lean=0.0):
        """Something flat that lies face up; `lean`: how far its far edge is lifted."""
        x, z = wide / 2, long / 2
        self.faces([[(-x, 0, z), (x, 0, z), (x, lean, -z), (-x, lean, -z)]], paint, ((0, 0, 0), (0, 1, 0), yaw, middle), tint, metres)


def _turned(points, normals, about, axis, degrees, by=(0, 0, 0)):
    axis, a = np.array(axis, float) / np.linalg.norm(axis), np.radians(degrees)
    k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
    r = np.eye(3) + np.sin(a) * k + (1 - np.cos(a)) * k @ k
    about = np.array(about, float)
    return (points - about) @ r.T + about + np.array(by, float), normals @ r.T


def _lying(radius, long, x, y, z, yaw, sides=6):
    a = np.radians(yaw)
    along, across = np.array([np.cos(a), 0, -np.sin(a)]), np.array([np.sin(a), 0, np.cos(a)])
    middle = np.array([x, y + radius * np.cos(np.pi / sides), z])
    ring = [middle + across * np.sin(t) * radius + np.array([0, 1, 0]) * np.cos(t) * radius for t in (2 * np.pi * (i + 0.5) / sides for i in range(sides + 1))]
    half = along * long / 2
    quads = [[r1 - half, r0 - half, r0 + half, r1 + half] for r0, r1 in zip(ring, ring[1:])]
    quads += [[middle + half, r1 + half, r0 + half, r0 + half] for r0, r1 in zip(ring, ring[1:])]
    quads += [[middle - half, r0 - half, r1 - half, r1 - half] for r0, r1 in zip(ring, ring[1:])]
    return (quads,)


def rod(pile, x, y, z, radius, long, paint, yaw=0.0, **more):
    pile.faces(*_lying(radius, long, x, y, z, yaw), paint, **more)


# ---- the yard and its sheds ---------------------------------------------------------------------------------------------

def _boot(pile, x, z, yaw, paint, big, fallen=False):
    lay = [((0, 0, 0), (0, 0, 1), 86 if fallen else 0, (0, 0.05 * big if fallen else 0, 0)), ((0, 0, 0), (0, 1, 0), yaw, (x, 0, z))]
    for low, high, paint_ in (((-0.05, 0, -0.1), (0.05, 0.03, 0.2), BURNT), ((-0.045, 0.03, 0.03), (0.045, 0.1, 0.19), paint), ((-0.045, 0.03, -0.09), (0.045, 0.3, 0.04), paint)):
        one = Pile()
        one.box([v * big for v in low], [v * big for v in high], paint_)
        for p, n, uv, t, _ in zip(*one.parts[TOYS]):
            for turn in lay:
                p, n = _turned(p, n, *turn)
            pile._put(TOYS, p, n, uv, t, 1.0)


def boots(pile):
    for x, z, yaw, paint, big, fallen in ((-0.3, 0.05, 12, BURNT, 1.0, False), (-0.13, -0.02, -8, BLACK, 0.86, False), (0.03, 0.08, 30, RED, 0.6, False),
                                          (0.18, -0.04, -20, SLATE, 0.95, True), (0.34, 0.1, 75, UMBER, 0.78, False), (-0.02, -0.16, 110, PINK, 0.5, True)):
        _boot(pile, x, z, yaw, paint, big, fallen)


def chalk(pile):
    for x, z, yaw, long in ((-0.1, 0.02, 20, 0.05), (-0.04, -0.03, -35, 0.03), (0.01, 0.03, 70, 0.04), (0.05, -0.02, 5, 0.022), (0.09, 0.02, -60, 0.035), (0.0, -0.06, 15, 0.018)):
        rod(pile, x, 0, z, 0.009, long, WHITE, yaw)
    pile.sheet((0, 0.002, 0), 0.26, 0.17, ASH, 4)


def bells(pile):
    for x, z, y, paint in ((-0.13, 0.02, 0, GREY), (-0.02, 0.06, 0, ASH), (0.1, 0.0, 0, RUST), (0.02, -0.06, 0, GREY), (0.0, 0.01, 0.04, ASH)):
        pile.drum((x, y, z), 0.042, 0.012, BLACK, 8)
        pile.drum((x, y + 0.012, z), 0.04, 0.026, paint, 8, 0.018)
        pile.box((x + 0.03, y + 0.006, z - 0.008), (x + 0.066, y + 0.014, z + 0.008), BLACK)


def satchel(pile):
    lean = ((0, 0, 0), (1, 0, 0), -9)
    pile.box((-0.17, 0, -0.08), (0.17, 0.36, 0.07), BLUE, lean)
    pile.box((-0.175, 0.2, 0.07), (0.175, 0.37, 0.085), MAROON, lean)
    pile.box((-0.11, 0.04, 0.07), (0.11, 0.17, 0.1), MAROON, lean)
    for x in (-0.1, 0.1):
        pile.box((x - 0.014, 0.16, 0.085), (x + 0.014, 0.24, 0.094), CREAM, lean)
    pile.box((-0.04, 0.37, -0.01), (0.04, 0.4, 0.0), BLACK, lean)
    pile.box((0.22, 0, -0.02), (0.36, 0.05, 0.08), TAN, ((0.29, 0, 0), (0, 1, 0), 25))
    pile.box((0.235, 0.05, -0.01), (0.345, 0.056, 0.07), GREEN, ((0.29, 0, 0), (0, 1, 0), 25))


def phones(pile):
    for i, (x, z, yaw, paint) in enumerate(((-0.17, 0.04, 8, BLACK), (-0.08, -0.03, -14, SLATE), (0.0, 0.05, 30, MAROON), (0.09, -0.02, -4, GREY), (0.17, 0.05, 62, BLACK))):
        turn = ((x, 0, z), (0, 1, 0), yaw)
        pile.box((x - 0.023, 0, z - 0.05), (x + 0.023, 0.016, z + 0.05), paint, turn)
        if i % 2 == 0:
            # Face down, and the place of the battery is empty.
            pile.faces([[(x - 0.018, 0.0168, z + 0.03), (x + 0.018, 0.0168, z + 0.03), (x + 0.018, 0.0168, z - 0.025), (x - 0.018, 0.0168, z - 0.025)]], BURNT, turn)
        else:
            pile.faces([[(x - 0.017, 0.0168, z - 0.01), (x + 0.017, 0.0168, z - 0.01), (x + 0.017, 0.0168, z - 0.042), (x - 0.017, 0.0168, z - 0.042)]], GREEN, turn, 0.5)
            pile.faces([[(x - 0.017, 0.0168, z + 0.044), (x + 0.017, 0.0168, z + 0.044), (x + 0.017, 0.0168, z), (x - 0.017, 0.0168, z)]], ASH, turn)


def plates(pile):
    for i, (x, z, yaw, lean) in enumerate(((-0.06, 0.02, 4, -70), (0.05, 0.06, -6, -66), (-0.01, 0.1, 2, -60), (0.02, 0.24, 21, 0), (-0.14, 0.27, -12, 0))):
        y = 0.004 * i
        for low, high, paint in (((-0.26, 0, -0.055), (0.26, 0.005, 0.055), WHITE), ((-0.24, 0.005, -0.03), (-0.14, 0.007, 0.03), BLACK), ((-0.11, 0.005, -0.03), (0.06, 0.007, 0.03), BLACK), ((0.1, 0.005, -0.03), (0.16, 0.007, 0.03), BLACK), ((0.19, 0.005, -0.045), (0.24, 0.007, 0.045), SLATE)):
            one = Pile()
            one.box(low, high, paint)
            for p, n, uv, t, _ in zip(*one.parts[TOYS]):
                # Those that lean stand on their long edge against the wall behind them.
                p, n = _turned(p, n, (0, 0, 0.055), (1, 0, 0), -lean)
                p, n = _turned(p, n, (0, 0, 0), (0, 1, 0), yaw, (x, y, z))
                pile._put(TOYS, p, n, uv, t, 0.8 if i % 2 else 0.95)


def apron(pile):
    pile.faces([[(-0.2, 0.25, 0.03), (0.2, 0.22, 0.05), (0.17, 1.1, 0.0), (-0.17, 1.1, 0.0)], [(-0.17, 1.1, 0.0), (0.17, 1.1, 0.0), (0.09, 1.32, -0.01), (-0.09, 1.32, -0.01)]], "bloody_clothes", tint=0.75, metres=0.7)
    pile.faces([[(0.2, 0.22, 0.045), (-0.2, 0.25, 0.025), (-0.17, 1.1, -0.005), (0.17, 1.1, -0.005)]], "fh_hide_rot", metres=0.5)
    pile.box((-0.012, 1.3, -0.02), (0.012, 1.36, 0.0), BURNT)
    pile.sheet((0.02, 0.004, 0.06), 0.42, 0.3, "fh_rust_blood", 10, 0.8, 0.5)


# ---- the ground floor of the house --------------------------------------------------------------------------------------

def jars(pile):
    for x, z, high, what in ((-0.24, 0.0, 0.2, PINK), (-0.1, -0.06, 0.17, CREAM), (0.04, 0.02, 0.2, MAROON), (0.19, -0.03, 0.15, PINK)):
        pile.drum((x, 0, z), 0.055, high, SLATE, 7, tint=(0.55, 0.62, 0.5))
        pile.drum((x, high, z), 0.05, 0.018, RUST, 7)
        # Something pale against the glass.
        pile.box((x - 0.03, high * 0.25, z + 0.03), (x + 0.03, high * 0.66, z + 0.054), what, ((x, 0.08, z), (0, 0, 1), 17 if x < 0 else -24))


def cups(pile):
    for x, z, paint, size in ((-0.12, 0.0, WHITE, 1.0), (0.02, 0.03, WHITE, 1.0), (0.14, 0.0, COWHIDE, 0.78)):
        pile.drum((x, 0, z), 0.04 * size, 0.085 * size, paint, 7, 0.046 * size, lid=BURNT)
        pile.box((x + 0.042 * size, 0.02 * size, z - 0.006), (x + 0.07 * size, 0.066 * size, z + 0.006), paint)


def hat(pile):
    pile.drum((0, 0, 0), 0.12, 0.07, BURNT, 8, 0.105, lid=UMBER)
    pile.box((-0.115, 0.02, 0.05), (0.115, 0.075, 0.125), UMBER)
    for x in (-0.125, 0.125):
        pile.box((x - 0.012, 0.0, -0.06), (x + 0.012, 0.055, 0.05), UMBER, ((x, 0, 0), (0, 1, 0), 8))
    pile.sheet((0.0, 0.0715, 0.0), 0.09, 0.05, LINEN, 12)


def keys(pile):
    for x, z, yaw, paint in ((-0.2, 0.02, 20, RUST), (-0.1, -0.03, -40, GREY), (0.0, 0.03, 75, MUSTARD), (0.09, -0.02, 10, GREY), (0.2, 0.02, -70, RUST), (0.15, 0.06, 35, ASH)):
        turn = ((x, 0, z), (0, 1, 0), yaw)
        pile.drum((x, 0, z), 0.02, 0.005, paint, 6, turn=turn)
        pile.box((x + 0.015, 0, z - 0.004), (x + 0.07, 0.005, z + 0.004), paint, turn)
        pile.box((x + 0.05, 0, z + 0.004), (x + 0.062, 0.005, z + 0.015), paint, turn)
        pile.box((x - 0.07, 0, z - 0.014), (x - 0.02, 0.006, z + 0.014), (RED, BLUE, GREEN, CREAM, PINK, MUSTARD)[int(abs(x * 100)) % 6], turn)


def milk(pile):
    for x, z, full in ((-0.16, 0.0, 0.7), (-0.03, 0.05, 0.5), (0.1, -0.02, 0.62)):
        pile.drum((x, 0, z), 0.043, 0.19 * full, MAROON, 7)
        pile.drum((x, 0.19 * full, z), 0.043, 0.19 * (1 - full), CREAM, 7, tint=(0.62, 0.6, 0.52))
        pile.drum((x, 0.19, z), 0.043, 0.045, CREAM, 7, 0.02, tint=(0.62, 0.6, 0.52))
        pile.drum((x, 0.235, z), 0.023, 0.012, GREY, 7)
    pile.sheet((0.26, 0.004, 0.05), 0.3, 0.3, "blood_decal", 40, 1.0, 0.6)


def poison(pile):
    pile.box((-0.14, 0, -0.05), (-0.01, 0.2, 0.03), MUSTARD, front=BLACK)
    pile.box((-0.115, 0.05, 0.03), (-0.035, 0.15, 0.033), WHITE)
    pile.sheet((0.12, 0.003, 0.02), 0.18, 0.13, CREAM, 20)
    for x, z in ((0.07, 0.03), (0.11, -0.02), (0.15, 0.05), (0.18, 0.0), (0.12, 0.05)):
        pile.box((x, 0.003, z), (x + 0.018, 0.016, z + 0.014), PINK, ((x, 0, z), (0, 1, 0), x * 900))


def knives(pile):
    pile.sheet((0, 0.002, 0), 0.46, 0.3, MAROON)
    for i in (0, 1, 2, 3, 5, 6):
        x, long = -0.19 + i * 0.063, 0.11 + 0.012 * i
        pile.box((x - 0.011, 0.003, 0.03), (x + 0.011, 0.02, 0.12), BURNT)
        pile.faces([[(x - 0.013, 0.012, 0.03), (x + 0.011, 0.012, 0.03), (x + 0.004, 0.012, 0.03 - long), (x - 0.013, 0.012, 0.03 - long * 0.85)]], "fh_blade", metres=0.3)


def bucket(pile):
    pile.drum((0, 0, 0), 0.12, 0.25, "metal_pipe_rust", 9, 0.15, metres=0.6)
    pile.drum((0.01, 0.25, 0), 0.158, 0.015, GREY, 9, turn=((0, 0.25, 0), (0, 0, 1), 3))
    pile.box((-0.03, 0.27, -0.01), (0.03, 0.29, 0.01), BLACK)
    pile.sheet((0.06, 0.004, 0.13), 0.34, 0.24, "blood_decal", -15, 1.0, 0.6)


def halter(pile):
    """A ring of red straps with a rope, for a head as small as a calf's: dark leather was not to be seen in the dark trunk."""
    for y, wide in ((0.0, 0.1), (0.075, 0.088)):
        ring = [(np.sin(a) * wide, np.cos(a) * wide * 0.8) for a in (2 * np.pi * i / 8 for i in range(9))]
        pile.faces([[(a[0], y, a[1]), (b[0], y, b[1]), (b[0], y + 0.022, b[1]), (a[0], y + 0.022, a[1])] for a, b in zip(ring, ring[1:])], RED, tint=0.8)
        pile.faces([[(b[0] * 0.96, y, b[1] * 0.96), (a[0] * 0.96, y, a[1] * 0.96), (a[0] * 0.96, y + 0.022, a[1] * 0.96), (b[0] * 0.96, y + 0.022, b[1] * 0.96)] for a, b in zip(ring, ring[1:])], MAROON)
    for x in (-0.09, 0.09):
        pile.box((x - 0.008, 0.01, -0.01), (x + 0.008, 0.09, 0.014), RED, tint=0.8)
        pile.drum((x, 0.032, 0.012), 0.016, 0.01, GREY, 6)
    for i in range(7):
        rod(pile, 0.13 + 0.05 * i, 0, 0.05 * np.sin(i * 1.3), 0.011, 0.066, CREAM, -50 * np.cos(i * 1.3))
    pile.box((-0.03, 0.0, 0.075), (0.03, 0.05, 0.083), MUSTARD)


# ---- upstairs -----------------------------------------------------------------------------------------------------------

def candles(pile):
    for i in range(14):
        x, z = -0.24 + (i % 7) * 0.08, -0.05 if i < 7 else 0.04
        long = 0.1 if i >= 9 else 0.02 + 0.012 * (i % 4)
        rod(pile, x, 0, z, 0.011, long, WHITE if i >= 9 else CREAM, 90 + (i * 37) % 23 - 11)


def braid(pile):
    for i in range(11):
        z = -0.17 + i * 0.034
        x = 0.05 * np.sin(z * 9) + (0.008 if i % 2 else -0.008)
        pile.box((x - 0.018, 0, z - 0.022), (x + 0.018, 0.026 - i * 0.0009, z + 0.02), BURNT if i % 2 else BLACK, ((x, 0, z), (0, 1, 0), 28 if i % 2 else -28))
    pile.box((0.03, 0, 0.18), (0.075, 0.03, 0.2), RED)
    pile.box((-0.05, 0, -0.212), (-0.016, 0.02, -0.2), LINEN)


def teeth(pile):
    pile.sheet((0, 0.003, 0), 0.22, 0.2, LINEN, 14)
    for i in range(23):
        a, far = i * 2.4, 0.016 * np.sqrt(i)
        x, z = np.sin(a) * far, np.cos(a) * far
        pile.box((x - 0.006, 0.003, z - 0.005), (x + 0.006, 0.017, z + 0.005), WHITE if i % 4 else CREAM, ((x, 0, z), (0, 1, 0), i * 50))
        if i % 3 == 0:
            pile.box((x - 0.004, 0.003, z + 0.005), (x + 0.004, 0.011, z + 0.012), MAROON, ((x, 0, z), (0, 1, 0), i * 50))


def clothes(pile):
    for x, y, paint, tint in ((-0.55, 0, BLUE, 0.8), (-0.55, 0.06, RED, 0.7), (-0.55, 0.12, GREY, 0.9), (-0.16, 0, "fh_fabric", 1.0), (-0.16, 0.07, GREEN, 0.7), (-0.16, 0.13, STRIPES, 0.9),
                              (0.22, 0, MUSTARD, 0.7), (0.22, 0.05, PINK, 0.8)):
        pile.box((x - 0.16, y, -0.2), (x + 0.16, y + 0.05, 0.13), paint, ((x, 0, 0), (0, 1, 0), (y * 130) % 9 - 4), tint)


def buttons(pile):
    for i in range(15):
        a, far = i * 2.4, 0.018 * np.sqrt(i)
        x, z = np.sin(a) * far * 1.6, np.cos(a) * far
        pile.sheet((x, 0.003 + 0.0004 * i, z), 0.034, 0.03, (BLUE, RED, GREEN, GREY, MUSTARD)[i % 5], i * 40, 0.75)
        pile.drum((x, 0.004, z), 0.01, 0.005, (WHITE, BLACK, CREAM)[i % 3], 6)


def veil(pile):
    pile.faces([[(-0.3, 0.02, 0.2), (0.25, 0.05, 0.22), (0.3, 0.13, -0.02), (-0.28, 0.1, -0.05)], [(-0.28, 0.1, -0.05), (0.3, 0.13, -0.02), (0.26, 0.05, -0.2), (-0.3, 0.03, -0.2)]], "fh_lace", metres=0.6)
    pile.box((-0.26, 0, -0.17), (0.22, 0.05, 0.16), LINEN)
    ring = [(np.sin(a) * 0.09, np.cos(a) * 0.09) for a in (2 * np.pi * i / 8 for i in range(8))]
    for i, (x, z) in enumerate(ring):
        pile.box((x - 0.018, 0.12, z - 0.018), (x + 0.018, 0.15, z + 0.018), WHITE if i % 3 else PINK, ((x, 0, z), (0, 1, 0), i * 30))
    pile.sheet((0.2, 0.053, 0.1), 0.24, 0.16, "blood_decal", 20, 0.9, 0.5)


def parcels(pile):
    for i, (x, y, z, yaw, wide) in enumerate(((-0.5, 0, 0.05, 6, 0.3), (-0.13, 0, -0.03, -8, 0.34), (0.26, 0, 0.04, 11, 0.28), (-0.35, 0.12, 0.02, -14, 0.3), (0.08, 0.12, 0.0, 17, 0.26), (0.58, 0, -0.06, 40, 0.24))):
        turn = ((x, 0, z), (0, 1, 0), yaw)
        pile.box((x - wide / 2, y, z - 0.11), (x + wide / 2, y + 0.11, z + 0.11), LINEN, turn, (0.85, 0.82, 0.8))
        pile.box((x - wide / 2 - 0.002, y + 0.045, z - 0.112), (x + wide / 2 + 0.002, y + 0.06, z + 0.112), BURNT, turn)
        pile.faces([[(x - 0.05, y + 0.1115, z + 0.03), (x + 0.05, y + 0.1115, z + 0.03), (x + 0.05, y + 0.1115, z - 0.03), (x - 0.05, y + 0.1115, z - 0.03)]], WHITE, turn)
        if i in (1, 3, 5):
            pile.faces([[(x - wide / 2 + 0.01, y + 0.1125, z + 0.1), (x - 0.06, y + 0.1125, z + 0.1), (x - 0.06, y + 0.1125, z - 0.02), (x - wide / 2 + 0.01, y + 0.1125, z - 0.02)]], MAROON, turn)
    pile.sheet((0.1, 0.006, 0.12), 0.7, 0.34, "blood_decal", 4, 1.0, 0.9)


def doll(pile):
    lean = ((0, 0, 0), (1, 0, 0), -14)
    pile.box((-0.05, 0, -0.035), (0.05, 0.12, 0.035), RED, lean, 0.7)
    pile.box((-0.055, 0.12, -0.05), (0.055, 0.225, 0.045), FACE, lean, front=SCRATCHED)
    pile.box((-0.062, 0.2, -0.056), (0.062, 0.245, 0.03), BURNT, lean)
    for x, yaw in ((-0.03, -12), (0.03, 16)):
        pile.box((x - 0.018, 0.0, 0.03), (x + 0.018, 0.034, 0.16), LINEN, ((x, 0, 0), (0, 1, 0), yaw))
    pile.box((0.05, 0.05, -0.02), (0.07, 0.11, 0.05), LINEN, lean)


def pills(pile):
    pile.drum((-0.05, 0, -0.03), 0.024, 0.06, RUST, 7, tint=(1.0, 0.8, 0.6))
    pile.drum((-0.05, 0.06, -0.03), 0.026, 0.016, WHITE, 7)
    pile.box((-0.07, 0.014, -0.008), (-0.03, 0.045, -0.003), WHITE)
    pile.sheet((0.06, 0.004, 0.0), 0.09, 0.05, GREY, 24)
    for i in range(8):
        pile.box((0.03 + (i % 4) * 0.018, 0.004, -0.014 + (i // 4) * 0.02), (0.04 + (i % 4) * 0.018, 0.011, -0.004 + (i // 4) * 0.02), WHITE, ((0.06, 0, 0), (0, 1, 0), 24))


def brush(pile):
    turn = ((0, 0, 0), (0, 1, 0), 24)
    pile.box((-0.05, 0, -0.03), (0.05, 0.018, 0.03), OAK, turn)
    pile.box((0.05, 0.002, -0.011), (0.14, 0.016, 0.011), OAK, turn)
    pile.box((-0.044, 0.018, -0.024), (0.044, 0.034, 0.024), BLACK, turn)
    for z in (-0.016, 0.0, 0.013):
        pile.box((-0.07, 0.03, z), (0.035, 0.037, z + 0.006), ASH, ((0, 0, 0), (0, 1, 0), 24 + z * 700), 1.0)


def papers(pile):
    for x, rows, yaw in ((-0.28, 7, 4), (0.12, 5, -5)):
        for i in range(rows):
            pile.box((x - 0.17, i * 0.03, -0.13), (x + 0.17, i * 0.03 + 0.027, 0.13), LINEN if i % 2 else ASH, ((x, 0, 0), (0, 1, 0), yaw + (i * 53) % 7 - 3), 0.85)
        pile.box((x - 0.012, 0, -0.134), (x + 0.012, rows * 0.03 + 0.002, 0.134), BURNT, ((x, 0, 0), (0, 1, 0), yaw))
        pile.sheet((x + 0.07, rows * 0.03 + 0.003, 0.0), 0.13, 0.17, BLACK, yaw, 1.0)


def watches(pile):
    for i, (x, z, yaw) in enumerate(((-0.22, 0.03, 10), (-0.12, -0.06, 64), (-0.03, 0.06, -28), (0.07, -0.02, 130), (0.16, 0.06, 40), (0.24, -0.06, -75), (0.0, -0.12, 200))):
        turn = ((x, 0, z), (0, 1, 0), yaw)
        pile.box((x - 0.012, 0.0, z - 0.1), (x + 0.012, 0.006, z + 0.1), (BURNT, BLACK, GREY)[i % 3], turn)
        pile.drum((x, 0.0, z), 0.026, 0.014, (GREY, MUSTARD)[i % 2], 8, turn=turn)
        pile.faces([[(x - 0.02, 0.0146, z + 0.02), (x + 0.02, 0.0146, z + 0.02), (x + 0.02, 0.0146, z - 0.02), (x - 0.02, 0.0146, z - 0.02)]], CLOCK, turn)


def films(pile):
    for i, (x, y, z, yaw) in enumerate(((-0.17, 0, 0.0, 15), (-0.1, 0, 0.07, 80), (-0.03, 0, -0.03, -30), (0.05, 0, 0.05, 50), (0.12, 0, -0.04, 10), (0.18, 0, 0.05, -60), (-0.07, 0.034, 0.02, 40), (0.07, 0.034, 0.01, -20))):
        rod(pile, x, y, z, 0.018, 0.045, (BLACK, MUSTARD, RED)[i % 3], yaw)
    for i in range(6):
        pile.sheet((-0.1 + i * 0.045, 0.004 + 0.012 * np.sin(i * 1.1) ** 2, 0.13), 0.05, 0.03, BURNT, 6 * np.sin(i), 0.9)


def baubles(pile):
    pile.box((-0.24, 0, -0.16), (0.24, 0.03, 0.16), LINEN, tint=0.85)
    for i, paint in enumerate((RED, MUSTARD, BLUE, GREEN, RED, CREAM)):
        x, z = -0.15 + (i % 3) * 0.15, -0.07 if i < 3 else 0.07
        pile.drum((x, 0.02, z), 0.022, 0.03, paint, 7, 0.042)
        pile.drum((x, 0.05, z), 0.042, 0.032, paint, 7, 0.014)
        pile.drum((x, 0.082, z), 0.01, 0.01, GREY, 5)


def roast(pile):
    pile.box((-0.17, 0, -0.16), (0.17, 0.02, 0.16), BLACK)
    for low, high in (((-0.17, 0.02, 0.15), (0.17, 0.045, 0.16)), ((-0.17, 0.02, -0.16), (0.17, 0.045, -0.15)), ((-0.17, 0.02, -0.15), (-0.16, 0.045, 0.15)), ((0.16, 0.02, -0.15), (0.17, 0.045, 0.15))):
        pile.box(low, high, BURNT)
    pile.drum((0.0, 0.02, 0.0), 0.1, 0.06, "fh_hide_rot", 7, 0.07, metres=0.3, tint=0.7)
    rod(pile, 0.07, 0.05, 0.03, 0.012, 0.16, CREAM, 30, tint=0.7)
    rod(pile, -0.03, 0.06, -0.02, 0.012, 0.15, CREAM, -50, tint=0.7)


def drawing(pile):
    """Pinned to the back of the cupboard on the wall: it hangs, and its front is towards whoever looks in."""
    pile.faces([[(-0.15, -0.19, 0.0), (0.15, -0.2, 0.004), (0.155, 0.2, 0.0), (-0.145, 0.19, 0.006)]], WHITE, tint=0.8)
    for x in (-0.06, 0.055):
        # Somebody in crayon: two of them, by the hand; the smaller one has horns.
        small = x > 0
        size = 0.72 if small else 1.0
        stroke = MAROON if small else BLUE
        for low, high, paint in (((-0.006, 0.02, 0.006), (0.006, 0.12, 0.009), stroke), ((-0.03, 0.12, 0.006), (0.03, 0.172, 0.009), TAN), ((-0.045, 0.078, 0.006), (0.045, 0.09, 0.009), stroke),
                                 ((-0.026, -0.05, 0.006), (-0.014, 0.03, 0.009), BLACK), ((0.014, -0.05, 0.006), (0.026, 0.03, 0.009), BLACK),
                                 ((-0.016, 0.145, 0.009), (-0.008, 0.155, 0.011), BLACK), ((0.008, 0.145, 0.009), (0.016, 0.155, 0.011), BLACK)):
            pile.box([x + low[0] * size, low[1] * size - 0.03, low[2]], [x + high[0] * size, high[1] * size - 0.03, high[2]], paint)
        if small:
            for side in (-0.018, 0.018):
                pile.box((x + side - 0.004, 0.09, 0.006), (x + side + 0.004, 0.118, 0.009), BLACK)
    pile.box((-0.13, -0.15, 0.006), (0.13, -0.135, 0.008), GREEN)
    pile.drum((0.0, 0.18, 0.008), 0.007, 0.006, RED, 5)
