"""Clips made by numbers for a body on the shared skeleton `rig_human`: hands and feet are put where they shall stand and the
joints between follow, so nothing slides. Metres, +Y up, the face to +Z; angles in degrees."""

from __future__ import annotations

import math

import numpy as np

import glbkit as gk

SIDES = ("L", "R")
DIGITS = ("thumb", "index", "middle", "ring", "little")
REST_BEND = gk.build_hands.REST


def unit(v):
    v = np.asarray(v, float)
    return v / max(np.linalg.norm(v), 1e-9)


def about(axis, degrees: float) -> np.ndarray:
    return gk.build_hands.turn(axis, degrees)


def turned(pitch: float = 0.0, yaw: float = 0.0, roll: float = 0.0) -> np.ndarray:
    """Pitch: the front goes down. Yaw: to the body's left. Roll: the crown goes to the body's left."""
    return about((0, 1, 0), yaw) @ about((1, 0, 0), pitch) @ about((0, 0, 1), -roll)


def frame_of(along, across) -> np.ndarray:
    """A square frame: y along, x as near to `across` as can be."""
    y = unit(along)
    x = unit(np.asarray(across, float) - y * np.dot(across, y))
    return np.column_stack([x, y, np.cross(x, y)])


def between(a: np.ndarray, b: np.ndarray, share: float) -> np.ndarray:
    """A part of the way from one turn to another."""
    way = a.T @ b
    angle = math.acos(np.clip((np.trace(way) - 1) / 2, -1, 1))
    if angle < 1e-6:
        return a
    axis = np.array([way[2, 1] - way[1, 2], way[0, 2] - way[2, 0], way[1, 0] - way[0, 1]]) / (2 * math.sin(angle))
    return a @ about(axis, math.degrees(angle) * share)


class Rig:
    def __init__(self, glb) -> None:
        self.glb = glb
        nodes = glb.json["nodes"]
        self.rest = gk.global_rest(glb)
        self.index = {n["name"]: i for i, n in enumerate(nodes)}
        self.above = {nodes[c]["name"]: n["name"] for n in nodes for c in n.get("children", [])}
        self.offset = {n["name"]: np.array(n.get("translation", [0, 0, 0]), float) for n in nodes}
        self.order = [name for name in self.rest if name in self.above and "mesh" not in nodes[self.index[name]]]
        self.local = {name: self.turn0(self.above[name]).T @ self.turn0(name) for name in self.order}

    def turn0(self, bone: str) -> np.ndarray:
        return self.rest[bone][:3, :3]

    def at0(self, bone: str) -> np.ndarray:
        return self.rest[bone][:3, 3]


class Pose:
    def __init__(self, rig: Rig) -> None:
        self.rig = rig
        self.local = dict(rig.local)
        self.hips = rig.offset["hips"].copy()
        self._known: dict[str, tuple[np.ndarray, np.ndarray]] = {}

    def place(self, bone: str) -> tuple[np.ndarray, np.ndarray]:
        """The turn and the origin of a bone as posed."""
        if bone not in self._known:
            if bone not in self.rig.above:
                self._known[bone] = (np.eye(3), np.zeros(3))
            else:
                turn, at = self.place(self.rig.above[bone])
                offset = self.hips if bone == "hips" else self.rig.offset[bone]
                self._known[bone] = (turn @ self.local[bone], at + turn @ offset) if bone in self.local else (turn, at)
        return self._known[bone]

    def at(self, bone: str) -> np.ndarray:
        return self.place(bone)[1]

    def set_turn(self, bone: str, turn: np.ndarray) -> None:
        self.local[bone] = self.place(self.rig.above[bone])[0].T @ turn
        self._known.clear()

    def body(self, hips, pitch=0.0, yaw=0.0, roll=0.0) -> None:
        self.hips = np.array(hips, float)
        self._known.clear()
        self.set_turn("hips", turned(pitch, yaw, roll) @ self.rig.turn0("hips"))

    def bend(self, bone: str, pitch=0.0, yaw=0.0, roll=0.0) -> None:
        """Turned in the joint, the axes those of the standing body."""
        r0 = self.rig.turn0(bone)
        self.local[bone] = self.rig.local[bone] @ r0.T @ turned(pitch, yaw, roll) @ r0
        self._known.clear()

    def face(self, pitch=0.0, yaw=0.0, roll=0.0, neck=0.5) -> None:
        """The head turned so in the world; the neck goes a part of the way."""
        wanted = turned(pitch, yaw, roll)
        chest = self.place("chest")[0] @ self.rig.turn0("chest").T
        self.set_turn("neck", between(chest, wanted, neck) @ self.rig.turn0("neck"))
        self.set_turn("head", wanted @ self.rig.turn0("head"))

    def _limb(self, upper: str, lower: str, end: str, target, pole, folds_to) -> None:
        rig = self.rig
        start = self.at(upper)
        way0, way1 = rig.at0(lower) - rig.at0(upper), rig.at0(end) - rig.at0(lower)
        long0, long1 = np.linalg.norm(way0), np.linalg.norm(way1)
        to = np.asarray(target, float) - start
        far = np.clip(np.linalg.norm(to), abs(long0 - long1) + 1e-3, (long0 + long1) * 0.999)
        way = unit(to)
        side = unit(np.asarray(pole, float) - way * np.dot(pole, way))
        along = (long0 ** 2 - long1 ** 2 + far ** 2) / (2 * far)
        out = math.sqrt(max(long0 ** 2 - along ** 2, 0.0))
        joint = way * along + side * out
        across = np.cross(way, side)
        # At rest the limb is all but straight: which way it folds has to be said.
        across0 = np.cross(unit(way0 + way1), -np.asarray(folds_to, float))
        self.set_turn(upper, frame_of(joint, across) @ frame_of(way0, across0).T @ rig.turn0(upper))
        self.set_turn(lower, frame_of(way * far - joint, across) @ frame_of(way1, across0).T @ rig.turn0(lower))

    def arm(self, side: str, wrist, elbow, fingers, palm) -> None:
        """The wrist to a place, the elbow towards a way, the fingers and the palm facing so."""
        self._limb("upper_arm." + side, "forearm." + side, "hand." + side, wrist, elbow, (0, 0, 1))
        frame0 = self.rig.turn0("palm." + side)
        f0, n0 = frame0[:, 1], frame0[:, 2]
        n = np.asarray(palm, float)
        wanted = frame_of(fingers, np.cross(fingers, n)) @ frame_of(f0, np.cross(f0, n0)).T @ self.rig.turn0("hand." + side)
        # Half of the hand's roll is taken by the forearm's lower end.
        forearm, r0 = self.place("forearm." + side)[0], self.rig.local["hand." + side]
        free = forearm.T @ wanted @ r0.T
        roll = math.degrees(2 * math.atan2((free[0, 2] - free[2, 0]), 1 + np.trace(free)))
        self.set_turn("forearm_twist." + side, forearm @ about((0, 1, 0), np.clip(roll * 0.75, -110, 110)))
        self.set_turn("hand." + side, wanted)

    def leg(self, side: str, ball, knee, down=50.0, out=8.0) -> None:
        """The ball of the foot to a place, the heel lifted: the foot points `down` degrees; the toes lie flat."""
        way = 1 if side == "L" else -1
        foot0, toe0 = self.rig.at0("foot." + side), self.rig.at0("toe." + side)
        rest_down = math.degrees(math.atan2(foot0[1] - toe0[1], toe0[2] - foot0[2]))
        turn = turned(down - rest_down, out * way)
        ankle = np.asarray(ball, float) - turn @ (toe0 - foot0)
        self._limb("thigh." + side, "shin." + side, "foot." + side, ankle, knee, (0, 0, -1))
        self.set_turn("foot." + side, turn @ self.rig.turn0("foot." + side))
        self.set_turn("toe." + side, turned(min(down - rest_down, 0.0), out * way) @ self.rig.turn0("toe." + side))

    def fingers(self, side: str, bends, thumb=(4, 8, 10), spread=0.0) -> None:
        """`bends`: three angles for all four, or a table by finger."""
        for digit in DIGITS:
            angles = thumb if digit == "thumb" else bends[digit] if isinstance(bends, dict) else bends
            for i in range(3):
                bone = "%s%d.%s" % (digit, i + 1, side)
                self.local[bone] = self.rig.local[bone] @ about((1, 0, 0), angles[i] - REST_BEND[digit][i])
                if i == 0 and digit != "thumb":
                    fan = {"index": 1, "middle": 0.2, "ring": -0.6, "little": -1.3}[digit] * spread * (1 if side == "R" else -1)
                    self.local[bone] = self.local[bone] @ about((0, 0, 1), fan)
        self._known.clear()

    def hang(self, bone: str, pull=(0.0, -1.0, 0.0), keep=0.0, not_into=None, stiff: float = 1.0) -> None:
        """A loose thing points where it is pulled, `keep` of the way it stayed with its parent; `not_into`: a way in the
        parent's rest it cannot go (the skull)."""
        r0 = self.rig.turn0(bone)
        above = self.rig.above[bone]
        body = self.place(above)[0] @ self.rig.turn0(above).T
        way = body.T @ unit(pull)
        if not_into is not None:
            wall = unit(not_into)
            way = way - wall * max(np.dot(way, wall), 0.0)
        way = unit(way * (1 - keep) + r0[:, 1] * keep)
        self.set_turn(bone, body @ frame_of(way, r0[:, 0]) @ frame_of(r0[:, 1], r0[:, 0]).T @ r0)


def quaternions(turns: list[np.ndarray]) -> np.ndarray:
    out = []
    for m in turns:
        u, _s, v = np.linalg.svd(m)
        m = u @ v
        k = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0], [m[0, 1] + m[1, 0], m[1, 1] - m[0, 0] - m[2, 2], 0, 0],
                      [m[0, 2] + m[2, 0], m[1, 2] + m[2, 1], m[2, 2] - m[0, 0] - m[1, 1], 0],
                      [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], np.trace(m)]]) / 3.0
        q = np.linalg.eigh(k)[1][:, -1]
        if out and np.dot(out[-1], q) < 0:
            q = -q
        out.append(q)
    return np.array(out, np.float32)


def add_clip(rig: Rig, name: str, seconds: float, pose_at, loops: bool, rate: int = 30) -> None:
    """`pose_at(seconds) -> Pose`. A loop ends with the pose it began with."""
    count = max(2, round(seconds * rate) + 1)
    times = np.linspace(0.0, seconds, count)
    poses = [pose_at(0.0 if loops and i == count - 1 else t) for i, t in enumerate(times)]
    glb, channels, samplers = rig.glb, [], []
    ends = glb.add(np.array([0.0, seconds], np.float32).reshape(-1, 1), "SCALAR", True)
    every = glb.add(times.astype(np.float32).reshape(-1, 1), "SCALAR", True)

    def write(bone: str, path: str, values: np.ndarray, kind: str) -> None:
        still = np.abs(values - values[0]).max() < 2e-5
        samplers.append({"input": ends if still else every, "output": glb.add(values[[0, -1]] if still else values, kind), "interpolation": "LINEAR"})
        channels.append({"sampler": len(samplers) - 1, "target": {"node": rig.index[bone], "path": path}})

    write("hips", "translation", np.array([p.hips for p in poses], np.float32), "VEC3")
    for bone in rig.order:
        if bone == "root":
            continue
        write(bone, "rotation", quaternions([p.local[bone] for p in poses]), "VEC4")
    glb.json.setdefault("animations", []).append({"name": name, "channels": channels, "samplers": samplers})
