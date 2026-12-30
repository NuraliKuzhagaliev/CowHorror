"""Gives every character real hands: five fingers of three joints each, in place of the mitten (or the rigid bars).

python build_hands.py OUT_DIR MODEL.glb [MODEL.glb ...]      (numpy and Pillow; no Blender needed)

Works on the .glb itself, so the body, its clips and its other bones stay exactly as they were:
  * the triangles skinned to the old hand, fingers and thumb are taken out;
  * 16 bones per hand are added under `hand.L/R`: `thumb1..3`, `index1..3`, `middle1..3`, `ring1..3`, `little1..3`
    and `palm` (on the palm's skin). In each digit bone +Y runs along the digit and turning about +X closes it;
  * one low-poly hand (the same for all, mirrored for the left) is skinned to them, welded to the old wrist ring,
    with a small texture of its own painted from that character's skin colour.
  * the forearm is joined to it (`join_forearm`): its end is brought round the wrist (a cuff closes on it), hand and forearm
    share the weights of the joint by the same rule, and a bone `forearm_twist.L/R` rolls the forearm's lower end.
The old `fingers`, `thumb` and `hand_item` bones stay: the clips move them and the game reads them. UVs, materials and
textures of the body are never changed; only the hand's own small texture is painted. On a bare arm its first rows are the
colours the clean picture of the body has round the wrist (WORN); tools/heroes/make_hero_looks.py does the same for the dirty
hand, so run it with `hands` after this.
Run it on the models of commit 1649f27b (`git show 1649f27b:assets/models/characters/...`). On its own output it replaces the
hands and leaves the forearms as they are.

The hand is bound straight and rests slightly bent (REST): the game's HandRig has the same numbers.
"""
import copy
import io
import json
import math
import os
import struct
import sys

import numpy as np
from PIL import Image

COMPONENT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
SIDES = ("L", "R")
OLD_BONES = ("hand", "fingers", "thumb", "hand_item")
TEXTURE = 128

# The hand frame (metres, origin at the wrist joint): u across to the thumb's side, f along the fingers, n out of the palm.
# Per finger: knuckle (u, f, n), the three lengths, radius at the knuckle and at the tip, fan (degrees towards the thumb).
FINGERS = {
    "index": ((0.0265, 0.0880, -0.0010), (0.043, 0.026, 0.022), 0.0096, 0.0078, 4.0),
    "middle": ((0.0070, 0.0910, -0.0020), (0.047, 0.029, 0.023), 0.0100, 0.0080, 0.5),
    "ring": ((-0.0125, 0.0875, -0.0010), (0.043, 0.027, 0.022), 0.0096, 0.0076, -3.0),
    "little": ((-0.0305, 0.0800, 0.0010), (0.034, 0.020, 0.020), 0.0084, 0.0068, -7.0),
}
THUMB_ROOT = (0.0170, 0.0220, 0.0060)
THUMB_WAYS = ((0.62, 0.72, 0.32), (0.50, 0.85, 0.18), (0.42, 0.90, 0.10))
THUMB_LENGTHS = (0.042, 0.034, 0.028)
THUMB_RADII = (0.0150, 0.0118, 0.0108, 0.0088)
# Rest bend of the three joints (degrees).
REST = {"index": (12, 20, 10), "middle": (15, 24, 12), "ring": (18, 27, 13), "little": (20, 28, 14), "thumb": (0, 8, 10)}
# The palm's rings: along f, centre u, half width, half thickness, centre n.
PALM = ((0.016, 0.0000, 0.0260, 0.0180, 0.0000), (0.045, 0.0000, 0.0375, 0.0165, 0.0000),
        (0.070, -0.0015, 0.0405, 0.0140, 0.0000), (0.083, -0.0020, 0.0385, 0.0105, 0.0010), (0.090, -0.0020, 0.0330, 0.0050, 0.0015))
PALM_SKIN = (0.0, 0.066, 0.0150)
AROUND_PALM, AROUND_DIGIT = 10, 6
# The joint. Bare arms end in the wrist itself; the others in a cuff. The wrist's half width and half thickness; where a
# bare forearm ends and the hand goes on (along f); how far up a sleeve the wrist begins; the cuff's half width.
BARE = {"timur_skater.glb": "R", "char_p2.glb": "LR", "char_p3.glb": "L"}
WRIST = (0.0250, 0.0200)
BARE_WRIST = (0.0228, 0.0190)
SEAM = -0.002
IN_SLEEVE = -0.045
CUFF = 0.0300
# The hand takes over from the forearm between these two (along f), a cuff only by this share of it.
JOINT = (-0.032, 0.028)
# From here to the hand every place of a bare arm has one normal.
WELDED = -0.075
CUFF_SHARE = 0.35
# The pictures the heroes with a bare arm wear, by a part of the material's name: clean, dirty (HeroLook.PICTURES).
MODELS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "models", "characters")
WORN = {
    "timur_skater.glb": {"Front": ("timur_skater/tex_timur_clean_front.png", "timur_skater/timur_skater_Character.png"),
                         "Back": ("timur_skater/tex_timur_clean_back.png", "timur_skater/timur_skater_Back.png")},
    "char_p2.glb": {"body": ("p2/tex_p2_clean.png", "p2/char_p2_tex_p2_body.png")},
    "char_p3.glb": {"body": ("p3/tex_p3_clean.png", "p3/char_p3_tex_p3_body.png")},
}


# ------------------------------------------------------------------ glb in and out
class Glb:
    def __init__(self, path):
        raw = open(path, "rb").read()
        size = struct.unpack("<I", raw[12:16])[0]
        self.json = json.loads(raw[20:20 + size])
        self.blob = raw[28 + size:]
        self.accessors = [self._read(i) for i in range(len(self.json["accessors"]))]
        self.images = [self._view(i["bufferView"]) for i in self.json.get("images", [])]

    def _view(self, index):
        view = self.json["bufferViews"][index]
        start = view.get("byteOffset", 0)
        return self.blob[start:start + view["byteLength"]]

    def _read(self, index):
        info = self.json["accessors"][index]
        kind, width = COMPONENT[info["componentType"]], WIDTH[info["type"]]
        view = self.json["bufferViews"][info["bufferView"]]
        start = view.get("byteOffset", 0) + info.get("byteOffset", 0)
        item = np.dtype(kind).itemsize * width
        stride = view.get("byteStride", item)
        rows = [np.frombuffer(self.blob, kind, width, start + k * stride) for k in range(info["count"])]
        return np.array(rows, kind).reshape(info["count"], width)

    def add(self, array, type_name, bounds=False):
        array = np.asarray(array)
        code = next(c for c, t in COMPONENT.items() if t == array.dtype.type)
        info = {"componentType": code, "type": type_name, "count": len(array)}
        if bounds:
            info["min"], info["max"] = array.min(0).tolist(), array.max(0).tolist()
        self.json["accessors"].append(info)
        self.accessors.append(array.reshape(len(array), -1))
        return len(self.accessors) - 1

    def write(self, path):
        """Writes only what is still used; everything kept is byte for byte what was read."""
        j = self.json
        used = {}

        def keep(index):
            return used.setdefault(index, len(used))

        targets = {}
        for mesh in j["meshes"]:
            for part in mesh["primitives"]:
                for key in part["attributes"]:
                    part["attributes"][key] = keep(part["attributes"][key])
                    targets[part["attributes"][key]] = 34962
                # Blend shapes (the screaming heads of tools/scares).
                for shape in part.get("targets", []):
                    for key in shape:
                        shape[key] = keep(shape[key])
                        targets[shape[key]] = 34962
                part["indices"] = keep(part["indices"])
                targets[part["indices"]] = 34963
        for skin in j["skins"]:
            skin["inverseBindMatrices"] = keep(skin["inverseBindMatrices"])
        for clip in j.get("animations", []):
            for sampler in clip["samplers"]:
                sampler["input"], sampler["output"] = keep(sampler["input"]), keep(sampler["output"])
        blob, views, accessors = bytearray(), [], []

        def store(data, target=None):
            while len(blob) % 4:
                blob.append(0)
            view = {"buffer": 0, "byteOffset": len(blob), "byteLength": len(data)}
            if target:
                view["target"] = target
            blob.extend(data)
            views.append(view)
            return len(views) - 1

        for old, new in sorted(used.items(), key=lambda pair: pair[1]):
            info = copy.deepcopy(j["accessors"][old])
            info.pop("byteOffset", None)
            info["count"] = len(self.accessors[old])
            info["bufferView"] = store(self.accessors[old].tobytes(), targets.get(new))
            accessors.append(info)
        for image, data in zip(j.get("images", []), self.images):
            image["bufferView"] = store(data)
        while len(blob) % 4:
            blob.append(0)
        j["accessors"], j["bufferViews"], j["buffers"] = accessors, views, [{"byteLength": len(blob)}]
        text = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode()
        text += b" " * (-len(text) % 4)
        with open(path, "wb") as out:
            out.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)))
            out.write(struct.pack("<II", len(text), 0x4E4F534A) + text)
            out.write(struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))


# ------------------------------------------------------------------ small maths
def unit(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v)


def turn(axis, degrees):
    x, y, z = unit(axis)
    a = math.radians(degrees)
    c, s, t = math.cos(a), math.sin(a), 1 - math.cos(a)
    return np.array([[t * x * x + c, t * x * y - s * z, t * x * z + s * y], [t * x * y + s * z, t * y * y + c, t * y * z - s * x],
                     [t * x * z - s * y, t * y * z + s * x, t * z * z + c]])


def quaternion(m):
    w = math.sqrt(max(0.0, 1 + m[0, 0] + m[1, 1] + m[2, 2])) / 2
    x = math.copysign(math.sqrt(max(0.0, 1 + m[0, 0] - m[1, 1] - m[2, 2])) / 2, m[2, 1] - m[1, 2])
    y = math.copysign(math.sqrt(max(0.0, 1 - m[0, 0] + m[1, 1] - m[2, 2])) / 2, m[0, 2] - m[2, 0])
    z = math.copysign(math.sqrt(max(0.0, 1 - m[0, 0] - m[1, 1] + m[2, 2])) / 2, m[1, 0] - m[0, 1])
    return (np.array([x, y, z, w]) / np.linalg.norm([x, y, z, w])).tolist()


def placed(basis, origin):
    m = np.eye(4)
    m[:3, :3], m[:3, 3] = basis, origin
    return m


# ------------------------------------------------------------------ the hand, in its own frame (right-handed: u, f, n as x, y, z)
def digits():
    """Per digit: the joints' points, the straight bone bases (columns x = closing axis, y = along, z) and the radii."""
    out = {}
    for name, (root, lengths, wide, thin, fan) in FINGERS.items():
        way = turn((0, 0, 1), -fan) @ np.array([0.0, 1.0, 0.0])
        # Turning about +X takes +Y to +Z, and +Z is out of the palm: that closes the finger.
        basis = np.column_stack([np.cross(way, (0, 0, 1)), way, (0, 0, 1)])
        points = [np.array(root)]
        for length in lengths:
            points.append(points[-1] + way * length)
        out[name] = (points, [basis] * 3, np.interp(range(4), (0, 3), (wide, thin)))
    points, bases = [np.array(THUMB_ROOT)], []
    for way, length in zip(THUMB_WAYS, THUMB_LENGTHS):
        way = unit(way)
        # The thumb closes across the palm: towards the little finger's side and out over the palm.
        close = np.array([-0.80, 0.0, 0.60])
        close = unit(close - way * close.dot(way))
        bases.append(np.column_stack([np.cross(way, close), way, close]))
        points.append(points[-1] + way * length)
    out["thumb"] = (points, bases, np.array(THUMB_RADII))
    return out


class Builder:
    def __init__(self):
        self.points, self.uvs, self.weights, self.faces = [], [], [], []

    def ring(self, points, uvs, weights):
        first = len(self.points)
        self.points += [np.asarray(p, float) for p in points]
        self.uvs += uvs
        self.weights += [weights] * len(points)
        return list(range(first, first + len(points)))

    def bridge(self, low, high):
        """Quads between two open strips of the same length (the strip's last column repeats the first one's points)."""
        for i in range(len(low) - 1):
            self.faces += [(low[i], low[i + 1], high[i + 1]), (low[i], high[i + 1], high[i])]

    def lace(self, low, low_at, high, high_at):
        """As `bridge`, between strips of different lengths: always on by the nearer of the two next points."""
        i, k = 0, 0
        while i < len(low) - 1 or k < len(high) - 1:
            if k == len(high) - 1 or i < len(low) - 1 and low_at[i + 1] <= high_at[k + 1]:
                self.faces.append((low[i], low[i + 1], high[k]))
                i += 1
            else:
                self.faces.append((low[i], high[k + 1], high[k]))
                k += 1

    def cap(self, ring, centre, uv, weights):
        tip = self.ring([centre], [uv], weights)[0]
        for i in range(len(ring) - 1):
            self.faces.append((ring[i], ring[i + 1], tip))


def around(count):
    """Angles of a ring's columns; the seam is doubled. 0 is the back of the hand (-n), going round by the thumb's side."""
    return [2 * math.pi * i / count for i in range(count + 1)]


def tile_uv(tile, across, along):
    left, top, wide, high = tile
    return ((left + 0.5 + across * (wide - 1)) / TEXTURE, (top + 0.5 + along * (high - 1)) / TEXTURE)


PALM_TILE = (0, 0, 128, 64)
DIGIT_TILES = {name: (i * 25, 64, 25, 64) for i, name in enumerate(("thumb", "index", "middle", "ring", "little"))}


def smooth(low, high, x):
    x = min(max((x - low) / (high - low), 0.0), 1.0)
    return x * x * (3 - 2 * x)


def joint_weights(along):
    """Who moves the skin at this place along the arm: the forearm's lower end, then more and more the hand."""
    hand = smooth(JOINT[0], JOINT[1], along)
    return {name: w for name, w in (("hand", hand), ("forearm_twist", 1.0 - hand)) if w > 0.001}


def hand_mesh(start, loop):
    """`start`: the rings of points (hand frame) the skin begins with, from the arm to the palm; `loop`: the end of a bare arm,
    that it goes on from."""
    b = Builder()
    angles = around(AROUND_PALM)
    rings = []
    for points in start:
        along = float(np.mean([p[1] for p in points]))
        rings.append(b.ring(points, [tile_uv(PALM_TILE, i / AROUND_PALM, max(0.0, (along + 0.015) / 0.111)) for i in range(AROUND_PALM + 1)],
                            joint_weights(along)))
    for along, cu, half_u, half_n, cn in PALM:
        points = []
        for a in angles:
            s, c = math.sin(a), -math.cos(a)
            # A rounded box rather than an ellipse: a palm is flat.
            k = (abs(s) ** 2.6 + abs(c) ** 2.6) ** (-1 / 2.6)
            hollow = 0.0022 if c > 0.5 and abs(s) < 0.6 and 0.03 < along < 0.08 else 0.0
            points.append((cu + half_u * s * k, along, cn + half_n * c * k - hollow))
        rings.append(b.ring(points, [tile_uv(PALM_TILE, i / AROUND_PALM, (along + 0.015) / 0.111) for i in range(AROUND_PALM + 1)], joint_weights(along)))
    if loop:
        turns = [math.atan2(p[0], -p[2]) / (2 * math.pi) for p in loop]
        turns = [t + 1.0 if t < turns[0] else t for t in turns] + [turns[0] + 1.0]
        ring = b.ring(loop + loop[:1], [tile_uv(PALM_TILE, t, (SEAM + 0.015) / 0.111) for t in turns], joint_weights(SEAM))
        b.lace(ring, turns, rings[0], [i / AROUND_PALM for i in range(AROUND_PALM + 1)])
    for low, high in zip(rings, rings[1:]):
        b.bridge(low, high)
    b.cap(rings[-1], (PALM[-1][1], PALM[-1][0] + 0.002, PALM[-1][4]), tile_uv(PALM_TILE, 0.25, 1.0), {"hand": 1.0})
    for name, (points, bases, radii) in digits().items():
        columns = around(AROUND_DIGIT)
        strips = []
        total = sum(np.linalg.norm(points[i + 1] - points[i]) for i in range(3))

        def strip(at, basis, radius, along, weights, flat=0.92):
            places = [at + basis[:, 0] * math.sin(a) * radius - basis[:, 2] * math.cos(a) * radius * flat for a in columns]
            uvs = [tile_uv(DIGIT_TILES[name], i / AROUND_DIGIT, along) for i in range(AROUND_DIGIT + 1)]
            strips.append(b.ring(places, uvs, weights))

        bone = lambda i: "%s%d" % (name, i)
        back = 0.024 if name != "thumb" else 0.010
        # Rooted inside the palm, so a closed fist opens no gap on the back of the hand.
        strip(points[0] - bases[0][:, 1] * back, bases[0], radii[0] * 0.80, 0.0, {"hand": 1.0})
        strip(points[0], bases[0], radii[0] * 1.06, 0.10, {"hand": 0.5, bone(1): 0.5})
        gone = 0.0
        for i in (1, 2):
            gone += np.linalg.norm(points[i] - points[i - 1])
            along = 0.10 + 0.90 * gone / total
            strip(points[i], bases[i], radii[i] * 1.04, along, {bone(i): 0.5, bone(i + 1): 0.5})
        end = points[3] - bases[2][:, 1] * radii[3] * 0.75
        strip(end, bases[2], radii[3] * 0.94, 0.93, {bone(3): 1.0})
        for low, high in zip(strips, strips[1:]):
            b.bridge(low, high)
        b.cap(strips[-1], points[3] - bases[2][:, 2] * 0.0008, tile_uv(DIGIT_TILES[name], 0.5, 1.0), {bone(3): 1.0})
    return b


# ------------------------------------------------------------------ the painted skin
def wrist_share():
    """How much each row of the hand's picture is the forearm's: all of it at the seam (row 7), none from the heel of the palm on."""
    x = np.clip((np.arange(TEXTURE) - 9) / 27.0, 0.0, 1.0)
    return 1.0 - x * x * (3 - 2 * x)


def paint(tone, arm=None):
    """A 128 x 128 skin: the palm's wrap on top (the middle column is the palm's centre), the five digits below. Towards the
    wrist it goes over into `arm`, the colours round a bare forearm's end, one for each column (`wrist_columns`)."""
    rng = np.random.default_rng(7)
    shade = np.ones((TEXTURE, TEXTURE))
    red = np.zeros((TEXTURE, TEXTURE))
    nail = np.zeros((TEXTURE, TEXTURE), bool)
    ys, xs = np.mgrid[0:64, 0:128]
    facing = -np.cos(2 * np.pi * xs / 127)          # -1 the back of the hand, +1 the palm
    top = shade[:64]
    top *= 1.01 + 0.04 * np.clip(facing, 0, 1)
    side = 1 - np.abs(facing)
    top *= 1 - 0.10 * side ** 2
    along = ys / 63
    for centre, strong in ((0.99, 0.14),):                  # the shade between the knuckles and behind them
        top *= 1 - strong * np.exp(-((along - centre) / 0.04) ** 2) * (facing < -0.2)
    for line in (14, 5, 122, 113):                                       # tendons on the back
        top *= 1 - 0.07 * np.exp(-((xs - line) / 1.2) ** 2) * (along > 0.4)
    heart = 0.80 + 0.06 * np.sin((xs - 40) / 14)
    head = 0.62 - 0.10 * (xs - 64) / 30
    life = 0.36 + ((xs - 44) / 26.0) ** 2 * 0.40
    for line, on in ((heart, (xs > 40) & (xs < 84)), (head, (xs > 42) & (xs < 82)), (life, (xs > 34) & (xs < 62) & (along < 0.75))):
        top *= 1 - 0.20 * np.exp(-((along - line) / 0.016) ** 2) * on
    red[:64] += 0.30 * np.clip(facing, 0, 1) * np.exp(-((along - 0.88) / 0.10) ** 2) + 0.25 * np.exp(-((along - 0.90) / 0.06) ** 2) * (facing < -0.3)
    for name, (left, high, wide, tall) in DIGIT_TILES.items():
        lengths = THUMB_LENGTHS if name == "thumb" else FINGERS[name][1]
        joints = [0.10 + 0.90 * sum(lengths[:i]) / sum(lengths) for i in (1, 2)]
        y, x = np.mgrid[0:tall, 0:wide]
        face = -np.cos(2 * np.pi * x / (wide - 1))
        run = y / (tall - 1)
        part = np.ones((tall, wide)) * (1.01 + 0.04 * np.clip(face, 0, 1))
        part *= 1 - 0.20 * (1 - np.abs(face)) ** 1.5                     # dark where two fingers meet
        part *= 1 - 0.16 * np.exp(-((run - 0.16) / 0.05) ** 2) * (np.abs(face) < 0.75)
        for joint in joints:
            part *= 1 - 0.20 * np.exp(-((run - joint) / 0.014) ** 2) * (np.abs(face) > 0.35)
            part *= 1 - 0.10 * np.exp(-((run - joint - 0.035) / 0.012) ** 2) * (face < -0.5)
            red[high:high + tall, left:left + wide] += 0.35 * np.exp(-((run - joint) / 0.05) ** 2) * (face < -0.3)
        red[high:high + tall, left:left + wide] += 0.30 * np.clip((run - 0.85) / 0.1, 0, 1)
        shade[high:high + tall, left:left + wide] = part
        # The nail: on the back (the seam of the wrap), the last third of the last joint.
        start, stop = joints[1] + (1 - joints[1]) * 0.42, 0.97
        near = np.minimum(x, wide - 1 - x)
        plate = (near <= 3) & (run > start) & (run < stop)
        rim = (near <= 4) & (run > start - 0.025) & (run < stop + 0.02) & ~plate
        shade[high:high + tall, left:left + wide][rim] *= 0.78
        nail[high:high + tall, left:left + wide] |= plate
    shade *= 1 + rng.normal(0, 0.018, shade.shape)
    tone = np.asarray(tone, float)
    colour = tone[None, None] * shade[..., None]
    colour *= 1 + red[..., None] * np.array([0.07, -0.10, -0.10])
    if arm is not None:
        share = wrist_share()[:64, None, None]
        # No shade of the palm's own on the very seam: there it is the arm's colour and nothing else.
        colour[:64] = colour[:64] * (1 - share) + arm[None] * (1 + rng.normal(0, 0.012, (64, 128)))[..., None] * share
    light = tone + (np.array([232, 205, 190]) - tone) * 0.28
    colour[nail] = light[None] * shade[nail][:, None]
    image = Image.fromarray(np.clip(colour, 0, 255).astype(np.uint8), "RGB")
    out = io.BytesIO()
    image.quantize(40 if arm is None else 64, dither=Image.Dither.NONE).convert("RGB").save(out, "PNG")
    return out.getvalue()


# ------------------------------------------------------------------ one character
def skin_tone(glb, part, rows):
    """The character's own skin: the middle colour of the texture under the old hand."""
    material = glb.json["materials"][part["material"]]
    texture = glb.json["textures"][material["pbrMetallicRoughness"]["baseColorTexture"]["index"]]
    image = Image.open(io.BytesIO(glb.images[texture["source"]])).convert("RGB")
    pixels = np.asarray(image)
    uv = glb.accessors[part["attributes"]["TEXCOORD_0"]][rows]
    x = np.clip((uv[:, 0] * image.width).astype(int), 0, image.width - 1)
    y = np.clip((uv[:, 1] * image.height).astype(int), 0, image.height - 1)
    return np.median(pixels[y, x], axis=0).tolist()


def forearm_bone(names, side):
    return names.index("forearm.%s" % side if "forearm.%s" % side in names else "forearm.%s" % side.lower())


def outline(points):
    """The outer edge of a ring of points (u, n) as a function of the angle (0 = the back of the hand, then the thumb's side)."""
    points = np.unique(np.asarray(points).round(5), axis=0)
    hull = points[np.argsort(points[:, 0])]

    def half(run):
        out = []
        for p in run:
            while len(out) > 1:
                a, b = out[-1] - out[-2], p - out[-2]
                if a[0] * b[1] - a[1] * b[0] > 0:
                    break
                out.pop()
            out.append(p)
        return out[:-1]
    hull = np.array(half(hull) + half(hull[::-1]))
    middle = (hull.max(0) + hull.min(0)) / 2

    def at(a):
        ray = np.array([math.sin(a), -math.cos(a)])
        best = 0.0
        for p, q in zip(hull - middle, np.roll(hull, -1, 0) - middle):
            system = np.column_stack([ray, p - q])
            if abs(np.linalg.det(system)) < 1e-12:
                continue
            far, share = np.linalg.solve(system, p)
            if far > 0 and -1e-6 <= share <= 1 + 1e-6:
                best = max(best, far)
        return best
    return middle, at


def wrist_radius(a, scale=1.0, size=WRIST):
    return scale / math.hypot(math.sin(a) / size[0], math.cos(a) / size[1])


def cuff_radius(a):
    return max(CUFF, wrist_radius(a) + 0.005)


def join_forearm(glb, body, names, rest, side, bare):
    """Brings the forearm's end to the wrist and shares its weights: the forearm, its twist bone, the hand. Returns the edge
    of the seam (a function of the angle) for a bare arm, else None."""
    j = glb.json
    to_hand = np.linalg.inv(hand_frame(rest, side))
    from_hand = np.linalg.inv(to_hand)
    arm, twist, hand = forearm_bone(names, side), names.index("forearm_twist.%s" % side), names.index("hand.%s" % side)
    elbow = (to_hand @ rest[names[arm]][:, 3])[:3]
    parts = []
    for part in body["primitives"]:
        attributes = part["attributes"]
        points = glb.accessors[attributes["POSITION"]].astype(float)
        joints = glb.accessors[attributes["JOINTS_0"]].astype(int)
        weights = glb.accessors[attributes["WEIGHTS_0"]].astype(float)
        if weights.max() > 1.5:
            weights /= 255.0 if weights.max() <= 255 else 65535.0
        local = (to_hand @ np.c_[points, np.ones(len(points))].T).T[:, :3]
        parts.append([part, points, joints, weights, local, np.where(joints == arm, weights, 0).sum(1)])
    everything = np.concatenate([p[4][p[5] > 0.5] for p in parts])
    far = everything[:, 1].max()
    # The last ring of the arm: how wide it is and where its middle is.
    ring = everything[everything[:, 1] > far - (0.012 if bare else 0.022)]
    middle, edge = outline(ring[:, [0, 2]])
    # A wide sleeve is gathered over a longer way than a narrow one.
    wide = (ring[:, [0, 2]].max(0) - ring[:, [0, 2]].min(0)).mean() / 2
    gather = -0.028 if bare else min(-0.05, -wide * 1.35)
    end = SEAM if bare else 0.004
    for entry in parts:
        part, points, joints, weights, local, own = entry
        mine = np.where(own > 0.01)[0]
        if not len(mine):
            continue
        moved = np.zeros(len(points), bool)
        new = local.copy()
        for i in mine:
            u, f, n = local[i]
            if f > gather:
                share = smooth(gather, min(far - 0.012, -0.004), f)
                a = math.atan2(u - middle[0], -(n - middle[1]))
                size = math.hypot(u - middle[0], n - middle[1])
                wanted = wrist_radius(a, 1.0, BARE_WRIST) if bare else cuff_radius(a)
                scale = 1.0 + (min(wanted / max(edge(a), 1e-6), 1.0 if not bare else 9.0) - 1.0) * share
                centre = middle * (1.0 - share)
                new[i, 0] = centre[0] + math.sin(a) * size * scale
                new[i, 2] = centre[1] - math.cos(a) * size * scale
                low = -0.024
                if f > low:
                    new[i, 1] = low + (f - low) * (end - low) / (far - low) if not (bare and f > far - 0.012) else end
                moved[i] = True
        slots = np.zeros((len(points), 4), np.uint8)
        shares = np.zeros((len(points), 4), np.float32)
        for i in range(len(points)):
            pull = {}
            for bone, w in zip(joints[i], weights[i]):
                if w > 0:
                    pull[bone] = pull.get(bone, 0.0) + w
            whole = pull.pop(arm, 0.0)
            if whole > 0:
                f = new[i, 1]
                bent = smooth(JOINT[0], JOINT[1], f) * (1.0 if bare else CUFF_SHARE)
                rolled = min(max((f - elbow[1] * 0.92) / (JOINT[0] - elbow[1] * 0.92), 0.0), 1.0)
                for bone, w in ((hand, bent), (twist, (1 - bent) * rolled), (arm, (1 - bent) * (1 - rolled))):
                    if w > 0.001:
                        pull[bone] = pull.get(bone, 0.0) + whole * w
            most = sorted(pull.items(), key=lambda pair: -pair[1])[:4]
            total = sum(w for _bone, w in most)
            for slot, (bone, w) in enumerate(most):
                slots[i, slot], shares[i, slot] = bone, w / total
        world = points.copy()
        world[moved] = (from_hand @ np.c_[new[moved], np.ones(moved.sum())].T).T[:, :3]
        faces = glb.accessors[part["indices"]].reshape(-1, 3).astype(int)
        normals = glb.accessors[part["attributes"]["NORMAL"]].astype(float).copy()
        corner = world[faces]
        out = np.cross(corner[:, 1] - corner[:, 0], corner[:, 2] - corner[:, 0])
        fresh = np.zeros_like(world)
        for k in range(3):
            np.add.at(fresh, faces[:, k], out)
        near = np.zeros(len(points), bool)
        near[np.unique(faces[moved[faces].any(1)])] = True
        near &= np.linalg.norm(fresh, axis=1) > 1e-12
        normals[near] = fresh[near] / np.linalg.norm(fresh[near], axis=1, keepdims=True)
        entry[1:5] = [world, slots, shares, new]
        entry += [faces, normals]
    if not bare:
        close_cuff(glb, [p for p in parts if len(p) > 6], from_hand)
    for part, world, slots, shares, _new, own, *rest_of in parts:
        if not rest_of:
            continue
        faces, normals = rest_of[0], rest_of[1]
        attributes = part["attributes"]
        extra = len(world) - len(glb.accessors[attributes["POSITION"]])
        if extra:
            for key in attributes:
                if key not in ("POSITION", "NORMAL", "JOINTS_0", "WEIGHTS_0"):
                    old = glb.accessors[attributes[key]]
                    info = j["accessors"][attributes[key]]
                    attributes[key] = glb.add(np.concatenate([old, old[rest_of[2]]]), info["type"])
                    j["accessors"][attributes[key]].update({k: info[k] for k in ("normalized",) if k in info})
            part["indices"] = glb.add(faces.reshape(-1, 1).astype(np.uint16 if len(world) < 65535 else np.uint32), "SCALAR")
        attributes["POSITION"] = glb.add(world.astype(np.float32), "VEC3", True)
        attributes["NORMAL"] = glb.add(normals.astype(np.float32), "VEC3")
        attributes["JOINTS_0"] = glb.add(slots, "VEC4")
        attributes["WEIGHTS_0"] = glb.add(shares.astype(np.float32), "VEC4")


def close_cuff(glb, parts, from_hand):
    """An open sleeve gets a lip from its edge in to the wrist, or one looks into it past the hand."""
    seen = {}
    for number, (_part, _world, _slots, _shares, local, own, faces, _normals) in enumerate(parts):
        for face in faces[(own[faces] > 0.4).all(1)]:
            for x, y in ((0, 1), (1, 2), (2, 0)):
                ends = [tuple(local[face[k]].round(4)) for k in (x, y)]
                if ends[0] != ends[1]:
                    seen.setdefault(frozenset(ends), []).append((number, face[x], face[y]))
    for entry in parts:
        entry.append([])
    for edge in seen.values():
        if len(edge) != 1:
            continue
        number, x, y = edge[0]
        part, world, slots, shares, local, own, faces, normals, copies = parts[number]
        if min(local[x][1], local[y][1]) < -0.03:
            continue
        first = len(world)
        fresh = []
        for i in (x, y):
            a = math.atan2(local[i][0], -local[i][2])
            r = wrist_radius(a, 0.97)
            fresh.append([r * math.sin(a), local[i][1] - 0.003, -r * math.cos(a)])
        ring = np.array([local[x], local[y]] + fresh)
        out = (from_hand @ np.c_[ring, np.ones(4)].T).T[:, :3]
        normal = np.tile(unit(from_hand[:3, 1]), (4, 1))
        # The edge runs x to y on its own face, so the lip's faces run y to x.
        parts[number][1:8] = [
            np.concatenate([world, out]), np.concatenate([slots, slots[[x, y, x, y]]]), np.concatenate([shares, shares[[x, y, x, y]]]),
            np.concatenate([local, ring]), np.concatenate([own, [0, 0, 0, 0]]),
            np.concatenate([faces, [[first + 1, first, first + 2], [first + 1, first + 2, first + 3]]]), np.concatenate([normals, normal]),
        ]
        copies += [x, y, x, y]


def arm_points(glb, body, names, rest, side):
    """For every part of the body: its points in the hand's frame, and which of them hang on this arm below the elbow."""
    to_hand = np.linalg.inv(hand_frame(rest, side))
    own = [names.index("hand.%s" % side), names.index("forearm_twist.%s" % side), forearm_bone(names, side)]
    for part in body["primitives"]:
        attributes = part["attributes"]
        points = glb.accessors[attributes["POSITION"]].astype(float)
        weights = np.where(np.isin(glb.accessors[attributes["JOINTS_0"]], own), glb.accessors[attributes["WEIGHTS_0"]], 0).sum(1)
        yield part, (to_hand @ np.c_[points, np.ones(len(points))].T).T[:, :3], weights > 0.9


def seam_loop(glb, body, names, rest, side):
    """The very points the bare forearm ends in, in order round the arm from the one nearest to the middle of its back. The hand
    begins with the same ones: a ring of its own, however near, would cut the corners of this one and leave a ledge."""
    found = [local[own & (np.abs(local[:, 1] - SEAM) < 3e-4)] for _part, local, own in arm_points(glb, body, names, rest, side)]
    loop = {}
    for point in np.concatenate(found):
        loop.setdefault(tuple(point.round(5)), point)
    loop = sorted(loop.values(), key=lambda p: math.atan2(p[0], -p[2]))
    start = min(range(len(loop)), key=lambda i: abs(math.atan2(loop[i][0], -loop[i][2])))
    return loop[start:] + loop[:start]


def open_end(glb, body, names, rest, side):
    """A scanned arm is closed with a lid at its end; under the hand nobody sees it, and it would turn the light at the seam."""
    for part, local, own in arm_points(glb, body, names, rest, side):
        faces = glb.accessors[part["indices"]].reshape(-1, 3)
        lid = (own[faces] & (np.abs(local[faces][:, :, 1] - SEAM) < 3e-4)).all(1)
        if lid.any():
            part["indices"] = glb.add(faces[~lid].reshape(-1, 1), "SCALAR")


def weld_light(glb, body, names, rest, side, world, faces, smooth):
    """One normal for one place on the bare forearm's lower end and on the hand's first ring, whichever skin it belongs to: the
    light does not break where one goes over into the other. Changes `smooth` (the hand's normals) and the body's own."""
    to_hand = np.linalg.inv(hand_frame(rest, side))
    local = (to_hand @ np.c_[world, np.ones(len(world))].T).T[:, :3]
    skins = [[None, world, faces, smooth, np.abs(local[:, 1] - SEAM) < 3e-4]]
    for part, at, own in arm_points(glb, body, names, rest, side):
        if own.any():
            skins.append([part, glb.accessors[part["attributes"]["POSITION"]].astype(float), glb.accessors[part["indices"]].reshape(-1, 3).astype(int),
                          glb.accessors[part["attributes"]["NORMAL"]].astype(float).copy(), own & (at[:, 1] > WELDED)])
    sums = {}
    for _part, points, tris, _normals, near in skins:
        corner = points[tris]
        out = np.cross(corner[:, 1] - corner[:, 0], corner[:, 2] - corner[:, 0])
        for face, normal in zip(tris, out):
            for i in face:
                if near[i]:
                    key = tuple(points[i].round(5))
                    sums[key] = sums.get(key, 0.0) + normal
    for part, points, _tris, normals, near in skins:
        for i in np.where(near)[0]:
            total = sums.get(tuple(points[i].round(5)))
            if total is not None and np.linalg.norm(total) > 1e-12:
                normals[i] = unit(total)
        if part is not None:
            part["attributes"]["NORMAL"] = glb.add(normals.astype(np.float32), "VEC3")


def wrist_columns(glb, body, names, rest, sides, model, is_dirty):
    """The colours round a bare arm just above the wrist, one for each column of the hand's picture (128 x 3)."""
    pictures = {part: np.asarray(Image.open(os.path.join(MODELS, pair[is_dirty])).convert("RGB")).astype(float) for part, pair in WORN[model].items()}
    out = []
    for side in sides:
        faces, texels, images = [], [], []
        for part, local, own in arm_points(glb, body, names, rest, side):
            name = glb.json["materials"][part["material"]]["name"]
            image = next((image for key, image in pictures.items() if key in name), None)
            if image is None:
                continue
            uv = glb.accessors[part["attributes"]["TEXCOORD_0"]].astype(float)
            for face in glb.accessors[part["indices"]].reshape(-1, 3):
                if own[face].all() and local[face][:, 1].max() > -0.03:
                    faces.append(local[face]), texels.append(uv[face]), images.append(image)
        rows = []
        for column in range(TEXTURE):
            a = 2 * math.pi * column / (TEXTURE - 1)
            way = np.array([math.sin(a), 0.0, -math.cos(a)])
            seen = []
            for along in np.linspace(-0.020, -0.004, 9):
                best = (0.0, None)
                for (p, q, o), uv, image in zip(faces, texels, images):
                    system = np.column_stack([way, p - q, p - o])
                    if abs(np.linalg.det(system)) < 1e-15:
                        continue
                    far, b, c = np.linalg.solve(system, p - np.array([0.0, along, 0.0]))
                    if far > best[0] and b >= -1e-3 and c >= -1e-3 and b + c <= 1.001:
                        at = uv[0] + (uv[1] - uv[0]) * b + (uv[2] - uv[0]) * c
                        best = (far, image[int(at[1] * image.shape[0]) % image.shape[0], int(at[0] * image.shape[1]) % image.shape[1]])
                if best[1] is not None:
                    seen.append(best[1])
            rows.append(np.median(seen, axis=0) if seen else np.full(3, np.nan))
        rows = np.array(rows)
        good = ~np.isnan(rows[:, 0])
        rows = np.column_stack([np.interp(np.arange(TEXTURE), np.where(good)[0], rows[good, k]) for k in range(3)])
        out.append(rows)
    round_arm = np.mean(out, axis=0)
    # Three texels to each side: the arm's own blocks are bigger than the hand's.
    return np.mean([np.roll(round_arm, step, 0) for step in range(-3, 4)], axis=0)


def read(path):
    """A model with what the functions above ask for: the file, its body, the bones' names, their rest, their binds."""
    glb = Glb(path)
    j = glb.json
    skin = j["skins"][0]
    names = [j["nodes"][i]["name"] for i in skin["joints"]]
    binds = glb.accessors[skin["inverseBindMatrices"]].reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    rest = {name: np.linalg.inv(binds[i]) for i, name in enumerate(names)}
    body = next(m for m in j["meshes"] if not m["name"].lower().split(".")[0].endswith("head"))
    return glb, body, names, rest, binds


def worn_wrist(path):
    """For make_hero_looks.py: the colours round the wrist of a finished model, clean and dirty. None: no bare arm."""
    model = os.path.basename(path)
    if model not in WORN:
        return None
    glb, body, names, rest, _binds = read(path)
    return [wrist_columns(glb, body, names, rest, BARE[model], model, is_dirty) for is_dirty in (0, 1)]


def add_twist_bones(glb, skin, names, index_of, rest, all_binds):
    for side in SIDES:
        arm = names[forearm_bone(names, side)]
        set_bone(glb.json, skin, names, index_of, "forearm_twist.%s" % side, arm, np.eye(4))
        all_binds["forearm_twist.%s" % side] = np.linalg.inv(rest[arm])


def give_hands(path, out_path):
    glb, body, names, rest, binds = read(path)
    j = glb.json
    skin = j["skins"][0]
    kept = j["asset"].setdefault("extras", {}).get("hands")
    if kept is None:
        part = body["primitives"][0]
        attributes = part["attributes"]
        points, joints = glb.accessors[attributes["POSITION"]].astype(float), glb.accessors[attributes["JOINTS_0"]]
        weights = glb.accessors[attributes["WEIGHTS_0"]].astype(float)
        if weights.max() > 1.5:
            weights /= 255.0 if weights.max() <= 255 else 65535.0
        faces = glb.accessors[part["indices"]].reshape(-1, 3)
        kept, gone = {"wrist": {}}, np.zeros(len(faces), bool)
        for side in SIDES:
            mine = np.isin(joints, [names.index("%s.%s" % (b, side)) for b in OLD_BONES])
            in_hand = np.where(mine, weights, 0).sum(1) > 0.5
            whole = in_hand[faces].all(1)
            gone |= whole
            to_hand = np.linalg.inv(hand_frame(rest, side))
            local = (to_hand @ np.c_[points, np.ones(len(points))].T).T[:, :3]
            ring = local[in_hand & (local[:, 1] < 0.0)]
            kept["wrist"][side] = np.unique(ring.round(4), axis=0).tolist()
            if side == "R":
                kept["tone"] = skin_tone(glb, part, np.unique(faces[whole]))
        left = faces[~gone]
        rows, again = np.unique(left, return_inverse=True)
        for key in list(attributes):
            info = j["accessors"][attributes[key]]
            attributes[key] = glb.add(glb.accessors[attributes[key]][rows], info["type"], key == "POSITION")
            j["accessors"][attributes[key]].update({k: info[k] for k in ("normalized",) if k in info})
        part["indices"] = glb.add(again.reshape(-1, 1).astype(np.uint16 if len(rows) < 65535 else np.uint32), "SCALAR")
        j["asset"]["extras"]["hands"] = kept
    else:
        body["primitives"] = [p for p in body["primitives"] if j["materials"][p["material"]]["name"] != "mat_hand"]

    index_of = {n.get("name"): i for i, n in enumerate(j["nodes"])}
    all_binds = {name: binds[i] for i, name in enumerate(names)}
    bare = BARE.get(os.path.basename(path), "")
    add_twist_bones(glb, skin, names, index_of, rest, all_binds)
    if not kept.get("joined"):
        for side in SIDES:
            join_forearm(glb, body, names, rest, side, side in bare)
            if side in bare:
                open_end(glb, body, names, rest, side)
        kept["joined"] = True
    arm = wrist_columns(glb, body, names, rest, bare, os.path.basename(path), 0) if bare else None
    tone = kept["tone"] if arm is None else np.median(arm, axis=0).tolist()
    positions, normals, uvs, bones, shares, triangles = [], [], [], [], [], []
    for side in SIDES:
        frame = hand_frame(rest, side)
        # Straight bones for the bind, bent ones for the rest pose.
        elbow = (np.linalg.inv(frame) @ rest[names[forearm_bone(names, side)]][:, 3])[:3]
        loop = seam_loop(glb, body, names, rest, side) if side in bare else None
        b = hand_mesh([] if loop else first_rings(elbow), loop)
        for digit, (joints_at, bases, _radii) in digits().items():
            parent, parent_world = "hand.%s" % side, rest["hand.%s" % side]
            for i in range(3):
                name = "%s%d.%s" % (digit, i + 1, side)
                straight = frame @ placed(bases[i], joints_at[i])
                # One hand is the mirror of the other, a bone never is: +Y and +Z stay, so +X still closes the digit.
                straight[:3, 0] = np.cross(straight[:3, 1], straight[:3, 2])
                local = np.linalg.inv(parent_world) @ straight
                local[:3, :3] = local[:3, :3] @ turn((1, 0, 0), REST[digit][i])
                set_bone(j, skin, names, index_of, name, parent, local)
                all_binds[name] = np.linalg.inv(straight)
                parent, parent_world = name, straight
        n = frame[:3, 2]
        f = frame[:3, 1]
        palm = np.linalg.inv(rest["hand.%s" % side]) @ placed(np.column_stack([np.cross(f, n), f, n]), (frame @ np.r_[PALM_SKIN, 1])[:3])
        set_bone(j, skin, names, index_of, "palm.%s" % side, "hand.%s" % side, palm)
        all_binds["palm.%s" % side] = np.linalg.inv(rest["hand.%s" % side] @ palm)
        world = (frame @ np.c_[np.array(b.points), np.ones(len(b.points))].T).T[:, :3]
        faces = np.array(b.faces)
        corner = world[faces]
        # Faces look outwards whichever way the frame is handed: a closed shape's signed volume is positive.
        middle = corner - world.mean(0)
        if np.einsum("ij,ij->i", np.cross(middle[:, 0], middle[:, 1]), middle[:, 2]).sum() < 0:
            faces = faces[:, ::-1]
            corner = world[faces]
        out = np.cross(corner[:, 1] - corner[:, 0], corner[:, 2] - corner[:, 0])
        smooth = np.zeros_like(world)
        keys = {}
        for i, p in enumerate(b.points):
            keys.setdefault((tuple(np.round(p, 5)), tuple(sorted(b.weights[i]))), []).append(i)
        for k in range(3):
            np.add.at(smooth, faces[:, k], out)
        for group in keys.values():
            smooth[group] = smooth[group].sum(0)
        smooth /= np.maximum(np.linalg.norm(smooth, axis=1, keepdims=True), 1e-12)
        if loop:
            weld_light(glb, body, names, rest, side, world, faces, smooth)
        offset = sum(len(p) for p in positions)
        positions.append(world), normals.append(smooth), uvs.append(np.array(b.uvs)), triangles.append(faces + offset)
        for weights in b.weights:
            pairs = [(names.index("%s.%s" % (bone, side)), w) for bone, w in weights.items()] + [(0, 0.0)] * 4
            bones.append([p[0] for p in pairs[:4]])
            shares.append([p[1] for p in pairs[:4]])
    skin["inverseBindMatrices"] = glb.add(np.array([all_binds[n].T.reshape(16) for n in names], np.float32), "MAT4")
    body["primitives"].append({
        "attributes": {
            "POSITION": glb.add(np.concatenate(positions).astype(np.float32), "VEC3", True),
            "NORMAL": glb.add(np.concatenate(normals).astype(np.float32), "VEC3"),
            "TEXCOORD_0": glb.add(np.concatenate(uvs).astype(np.float32), "VEC2"),
            "JOINTS_0": glb.add(np.array(bones, np.uint8), "VEC4"),
            "WEIGHTS_0": glb.add(np.array(shares, np.float32), "VEC4"),
        },
        "indices": glb.add(np.concatenate(triangles).reshape(-1, 1).astype(np.uint16), "SCALAR"),
        "material": hand_material(glb, paint(tone, arm)),
    })
    glb.write(out_path)
    count = sum(len(t) for t in triangles[-2:])
    print("%s: %d triangles per hand, %d bones, tone %s" % (os.path.basename(path), count // 2, len(names), [round(v) for v in tone]))


def orthonormal(m):
    u, _s, v = np.linalg.svd(m)
    return u @ v


def hand_frame(rest, side):
    """The hand frame in the model's space: columns u (thumb), f (fingers), n (palm). Characters stand with the palms to
    the thighs and the thumbs forward; forward is where the model's toes or, on the older rig, its thumb bones point."""
    hand = rest["hand.%s" % side]
    facing = 1.0 if "foot.R" in rest else -1.0
    f = unit(hand[:3, 1] * np.array([1, 1, 0]))
    inward = np.array([-math.copysign(1.0, hand[0, 3]), 0.0, 0.0])
    n = unit(inward - f * inward.dot(f))
    return placed(np.column_stack([np.array([0.0, 0.0, facing]), f, n]), hand[:3, 3])


def first_rings(elbow):
    """The rings the hand's skin begins with in a sleeve: a wrist that starts up in it, on the way to the elbow."""
    angles = around(AROUND_PALM)
    def round_wrist(along, scale):
        off = elbow * (along / elbow[1])
        return [(off[0] + wrist_radius(a, scale) * math.sin(a), along, off[2] - wrist_radius(a, scale) * math.cos(a)) for a in angles]
    return [round_wrist(IN_SLEEVE, 0.92), round_wrist(-0.006, 1.0)]


def set_bone(j, skin, names, index_of, name, parent, local):
    node = {"name": name, "translation": local[:3, 3].tolist(), "rotation": quaternion(local[:3, :3])}
    if name in index_of:
        old = j["nodes"][index_of[name]]
        if "children" in old:
            node["children"] = old["children"]
        j["nodes"][index_of[name]] = node
        return
    j["nodes"].append(node)
    index_of[name] = len(j["nodes"]) - 1
    j["nodes"][index_of[parent]].setdefault("children", []).append(index_of[name])
    skin["joints"].append(index_of[name])
    names.append(name)


def hand_material(glb, png):
    j = glb.json
    for index, material in enumerate(j["materials"]):
        if material["name"] == "mat_hand":
            glb.images[j["textures"][material["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]] = png
            return index
    j["images"].append({"name": "tex_hand", "mimeType": "image/png", "bufferView": 0})
    glb.images.append(png)
    sampler = j.setdefault("samplers", [])
    sampler.append({"magFilter": 9728, "minFilter": 9728})
    j["textures"].append({"sampler": len(sampler) - 1, "source": len(j["images"]) - 1})
    j["materials"].append({"name": "mat_hand", "pbrMetallicRoughness": {
        "baseColorTexture": {"index": len(j["textures"]) - 1}, "metallicFactor": 0, "roughnessFactor": 0.9}})
    return len(j["materials"]) - 1


if __name__ == "__main__":
    for model in sys.argv[2:]:
        give_hands(model, os.path.join(sys.argv[1], os.path.basename(model)))
