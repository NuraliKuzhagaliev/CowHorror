"""How Asel moves. The two gaits keep the hands and the feet where they stand: METRES tells how far one cycle carries her."""

from __future__ import annotations

import math

import numpy as np

from posekit import SIDES, Pose, Rig, add_clip, turned, unit

DOWN = np.array([0.0, -1.0, 0.0])
# Metres of ground per cycle of the clip; the game moves her at METRES / seconds.
METRES = {"asel_crawl": 0.62, "asel_scuttle": 3.0}
SECONDS = {"asel_crawl": 1.4, "asel_scuttle": 1.0}
STRIDES = {"asel_crawl": 1, "asel_scuttle": 3}
WRIST_UP = 0.034
KNEE_UP = 0.066
ON_GROUND = (0.8, -0.42, -0.35)
# From the head's joint to the lips and to the eyes' height (metres, the head upright).
LIPS = np.array([0.0, 0.0227, 0.088])


def ease(low: float, high: float, t: float) -> float:
    x = min(max((t - low) / (high - low), 0.0), 1.0)
    return x * x * (3 - 2 * x)


def snap(low: float, high: float, t: float, over: float = 0.12) -> float:
    """There at once, a little too far, and back."""
    x = min(max((t - low) / (high - low), 0.0), 1.0)
    return 1 - (1 - x) ** 3 + over * math.sin(math.pi * x) * x


def way_of(side: str) -> int:
    return 1 if side == "L" else -1


def loose(p: Pose, tag=(0.0, -1.0, 0.0), blow=(0.0, 0.0), keep: float = 0.12) -> Pose:
    """Hair and tag fall as the head and the wrist are held. `blow`: pushed aside and to the front (parts of its weight)."""
    pull = np.array([blow[0], -1.0, blow[1]])
    for side in SIDES:
        p.hang("hair_front." + side, pull, keep, (0, 0.0, -1))
        p.hang("hair_front_tip." + side, pull * (1.6, 1, 1.6), 0.0)
        p.hang("hair_side." + side, pull, keep, (-way_of(side), 0, 0))
        p.hang("hair_side_tip." + side, pull * (1.6, 1, 1.6), 0.0)
    p.hang("hair_back", pull, keep, (0, 0, 1))
    p.hang("hair_back_tip", pull * (1.6, 1, 1.6), 0.0)
    p.hang("tag", tag)
    return p


def flat_hand(p: Pose, side: str, at, out: float = 14.0, up: float = 0.0, fold: float = 8.0) -> None:
    """The palm on the ground at `at` (the heel of the hand), the fingers forward and a little apart. `up`: it leaves the ground."""
    k = way_of(side)
    fingers = np.array([math.sin(math.radians(out)) * k, -0.10 - up * 0.9, math.cos(math.radians(out))])
    p.arm(side, np.asarray(at, float), (k * 1.0, 0.35, -0.75), fingers, DOWN + np.array([0, 0, -0.4 * up]))
    p.fingers(side, (2 + fold, fold * 1.6, fold), (0, 6, 8), 9.0)


def on_knees(p: Pose, knees: dict[str, np.ndarray]) -> None:
    """The hips sink or rise until the thighs reach the ground where the knees are; the shins lie behind."""
    long = np.linalg.norm(p.rig.at0("shin.L") - p.rig.at0("thigh.L"))
    shin = np.linalg.norm(p.rig.at0("foot.L") - p.rig.at0("shin.L"))
    for _ in range(12):
        away = np.mean([long - np.linalg.norm(p.at("thigh." + s) - knees[s]) for s in SIDES])
        p.hips = p.hips + (0, away, 0)
        p._known.clear()
    for side in SIDES:
        k = way_of(side)
        ankle = knees[side] + unit((0.10 * k, -0.045, -1.0)) * shin
        p._limb("thigh." + side, "shin." + side, "foot." + side, ankle, knees[side] - (p.at("thigh." + side) + ankle) / 2, (0, 0, -1))
        turn = p.place("shin." + side)[0] @ p.rig.turn0("shin." + side).T
        # The foot lies on its back, the toes behind.
        p.set_turn("foot." + side, turn @ turned(52) @ p.rig.turn0("foot." + side))


def all_fours(rig: Rig, hips_z=-0.24, pitch=84.0, yaw=0.0, roll=0.0, sway=0.0, hands=0.30, wide=0.17, knees=(-0.19, -0.13), curve=(-4.0, 2.0)) -> Pose:
    p = Pose(rig)
    p.body((sway, 0.4, hips_z), pitch, yaw, roll)
    p.bend("spine", curve[0])
    p.bend("chest", curve[1])
    on_knees(p, {"L": np.array([0.115, KNEE_UP, knees[0]]), "R": np.array([-0.125, KNEE_UP, knees[1]])})
    flat_hand(p, "L", (wide, WRIST_UP, hands), 18)
    flat_hand(p, "R", (-wide - 0.01, WRIST_UP, hands - 0.07), 10)
    return p


# ------------------------------------------------------------------ standing still on all fours
def idle(rig: Rig):
    def at(t: float) -> Pose:
        turn = 2 * math.pi * t / 4.0
        breath = math.sin(turn * 2)
        p = all_fours(rig, pitch=85 + 1.2 * breath, sway=0.014 * math.sin(turn), roll=1.5 * math.sin(turn), curve=(-6 - 2.0 * breath, 6 + 2.0 * breath))
        p.face(62 + 2.5 * breath + 3 * math.sin(turn), 7 * math.sin(turn), 5 * math.sin(turn + 1.0), 0.55)
        return loose(p, ON_GROUND, (0.06 * math.sin(turn - 0.6), 0.05 * math.sin(turn * 2 - 0.8)))
    return at


def look(rig: Rig):
    """The head comes up out of the hair at whoever stands before her, and stays. Too quick for a person."""
    def at(t: float) -> Pose:
        s = snap(0.08, 0.30, t)
        still = math.sin(t * 61) * 0.7 * ease(0.3, 0.45, t)
        p = all_fours(rig, pitch=85 - 7 * s, curve=(-6, 6 - 12 * s))
        p.face(62 - 66 * s + still, 0, 5 * math.sin(1.0) + 9 * s, 0.55)
        return loose(p, ON_GROUND, (-0.25 * math.sin(math.pi * min(t / 0.45, 1)), 0.5 * math.sin(math.pi * min(t / 0.4, 1))))
    return at


def scream(rig: Rig):
    def at(t: float) -> Pose:
        s = snap(0.0, 0.09, t, 0.3)
        back = ease(0.5, 0.6, t)
        shake = (1 - back) * ease(0.05, 0.1, t)
        p = all_fours(rig, hips_z=-0.24 + 0.09 * s, pitch=78 - 5 * s, sway=0.008 * shake * math.sin(t * 95), curve=(-6 - 4 * s, -6 - 8 * s), hands=0.33)
        p.face(-4 - 10 * s + 3.2 * shake * math.sin(t * 88), 3.4 * shake * math.sin(t * 71), 9 + 5 * shake * math.sin(t * 79 + 1), 0.6)
        return loose(p, ON_GROUND, (0.10 * shake * math.sin(t * 40), 0.45 * s * (1 - ease(0.06, 0.3, t))))
    return at


def rear(rig: Rig):
    """The same scream, but up on bent legs: her face comes before the eyes of one who stands. The hands are not for grasping:
    the palms are out, she is afraid of them."""
    def at(t: float) -> Pose:
        s = snap(0.0, 0.12, t, 0.18)
        shake = ease(0.06, 0.12, t) * (1 - ease(0.52, 0.6, t))
        p = Pose(rig)
        p.body((0.008 * shake * math.sin(t * 95), 0.50 + 0.335 * s, -0.30 + 0.12 * s), 62 - 40 * s)
        p.bend("spine", 10 + 6 * s)
        p.bend("chest", 6 + 6 * s)
        for side in SIDES:
            k = way_of(side)
            p.leg(side, (k * 0.16, 0.03, -0.10 + 0.05 * k), (k * 0.45, 0.2, 1.0), 24, 16)
            start, to = np.array([k * 0.20, 0.55, 0.30]), np.array([k * 0.235, 1.10 + 0.05 * k, 0.26])
            wrist = start + (to - start) * s + np.array([0.006, 0.008, 0]) * shake * math.sin(t * 83 + k)
            p.arm(side, wrist, (k * 1.0, -0.8, -0.2), (0.22 * k, 1.0 * s - 0.2, 0.55 - 0.25 * s), (-0.15 * k, -0.35, 1.0))
            p.fingers(side, (10, 26, 18), (-6, 12, 14), 12)
        p.face(5 - 8 * s + 3.0 * shake * math.sin(t * 88), 3.4 * shake * math.sin(t * 71), 8 + 5 * shake * math.sin(t * 79 + 1), 0.6)
        return loose(p, (0.2, -1, 0.1), (0.08 * shake * math.sin(t * 40), 0.4 * s * (1 - ease(0.08, 0.3, t))))
    return at


# ------------------------------------------------------------------ the gaits
def limb_at(phase: float, stands: float, travel: float, high: float) -> tuple[float, float, float]:
    """Where a hand or a foot is in its cycle: along the way, above the ground, how much it is in the air."""
    phase %= 1.0
    if phase < stands:
        return travel * (0.5 - phase / stands), 0.0, 0.0
    s = (phase - stands) / (1 - stands)
    # It leaves and comes down at the ground's own speed, else it would scrape.
    pace = -(1 - stands) / stands
    h00, h10 = 2 * s ** 3 - 3 * s ** 2 + 1, s ** 3 - 2 * s ** 2 + s
    h01, h11 = -2 * s ** 3 + 3 * s ** 2, s ** 3 - s ** 2
    along = -0.5 * h00 + pace * h10 + 0.5 * h01 + pace * h11
    return travel * along, high * math.sin(math.pi * s) ** 0.8, math.sin(math.pi * s)


def crawl(rig: Rig):
    """Slow and low, the knees almost on the ground, the head swinging like an animal's."""
    seconds, metres = SECONDS["asel_crawl"], METRES["asel_crawl"]
    stands = 0.66

    def at(t: float) -> Pose:
        turn = t / seconds
        a = 2 * math.pi * turn
        p = Pose(rig)
        p.body((0.022 * math.sin(a), 0.355 + 0.012 * math.cos(2 * a), -0.24), 88, 7 * math.cos(a), 6 * math.sin(a))
        p.bend("spine", -5, 0, -5 * math.cos(a))
        p.bend("chest", 2, 0, -7 * math.cos(a))
        for side in SIDES:
            k, half = way_of(side), 0.0 if side == "L" else 0.5
            z, y, air = limb_at(turn + half, stands, metres * stands, 0.085)
            flat_hand(p, side, (k * 0.175, WRIST_UP + y, 0.27 + z), 14, 0.45 * air, 8 + 22 * air)
            z, y, air = limb_at(turn + half + 0.5 + 0.06, stands, metres * stands, 0.05)
            p.leg(side, (k * 0.13, 0.018 + y, -0.43 + z), (k * 0.45, -0.25, 1.0), 62 + 22 * air, 10)
        p.face(26 + 4 * math.cos(2 * a), 13 * math.sin(a - 0.5), 8 * math.sin(a), 0.6)
        return loose(p, ON_GROUND if limb_at(turn, stands, 1, 1)[1] < 0.02 else (0.4, -1, 0), (-0.22 * math.cos(a - 0.9), 0.1 * math.sin(2 * a)))
    return at


def scuttle(rig: Rig):
    """Three strides in a second, no two alike; the elbows and the knees above the back, the head still as if carried."""
    seconds, metres, strides = SECONDS["asel_scuttle"], METRES["asel_scuttle"], STRIDES["asel_scuttle"]
    stands = 0.42
    travel = metres / strides * stands

    def at(t: float) -> Pose:
        turn = t / seconds * strides
        a = 2 * math.pi * turn
        slow = 2 * math.pi * t / seconds
        p = Pose(rig)
        p.body((0.03 * math.sin(a) + 0.02 * math.sin(slow), 0.40 + 0.03 * math.cos(2 * a) + 0.02 * math.sin(slow + 1), -0.26), 94 + 5 * math.sin(2 * a), 12 * math.cos(a), 9 * math.sin(a))
        p.bend("spine", -6 + 7 * math.sin(2 * a + 1), 0, -9 * math.cos(a))
        p.bend("chest", -4, 0, -12 * math.cos(a) + 3 * math.sin(slow))
        for side in SIDES:
            k, half = way_of(side), 0.0 if side == "L" else 0.5
            wide = 0.23 + 0.03 * math.sin(slow + (0 if k > 0 else 2.2))
            z, y, air = limb_at(turn + half, stands, travel, 0.13)
            flat_hand(p, side, (k * (wide if air == 0 else wide + 0.05 * air), WRIST_UP + y, 0.30 + z), 22, air, 10 + 34 * air)
            p.arm(side, (k * (wide + 0.05 * air), WRIST_UP + y, 0.30 + z), (k * 1.0, 0.95, -0.35),
                  (0.35 * k, -0.10 - 0.9 * air, 0.95), DOWN + np.array([0, 0, -0.4 * air]))
            z, y, air = limb_at(turn + half + 0.5 + 0.08, stands, travel, 0.11)
            p.leg(side, (k * (0.21 + 0.03 * air), 0.018 + y, -0.36 + z), (k * 1.0, 0.75, 0.75), 56 + 26 * air, 22)
        p.face(4 + 5 * math.sin(2 * a), 4 * math.sin(slow), 13 * math.sin(slow + 0.6) + 5 * math.sin(a), 0.65)
        tag = ON_GROUND if p.at("tag")[1] < 0.11 else (0.3, -0.7, -0.8)
        return loose(p, tag, (-0.3 * math.cos(a), -0.75 + 0.2 * math.sin(2 * a)))
    return at


# ------------------------------------------------------------------ crouched
def crouched(rig: Rig, breath: float = 0.0, lean: float = 26.0) -> Pose:
    p = Pose(rig)
    p.body((0, 0.185, -0.14), 14)
    p.bend("spine", lean * 0.7 + breath)
    p.bend("chest", lean * 0.6 - breath)
    for side in SIDES:
        k = way_of(side)
        p.leg(side, (k * 0.10, 0.03, 0.07 + 0.02 * k), (k * 0.30, 1.0, 0.75), 24, 12)
    return p


def hug(p: Pose, side: str) -> None:
    """The arm round the shins; on her left wrist the tag is seen."""
    k = way_of(side)
    p.arm(side, (k * 0.075, 0.30 + 0.035 * k, 0.285), (k * 1.0, 0.1, 0.1), (-k * 0.95, -0.25, 0.1), (0, 0.1, -1.0))
    p.fingers(side, (28, 34, 20), (6, 14, 12), 4)


def coats(rig: Rig):
    def at(t: float) -> Pose:
        a = 2 * math.pi * t / 3.0
        p = crouched(rig, 1.6 * math.sin(a))
        p.face(9 + 1.2 * math.sin(a), 0, 6, 0.5)
        hug(p, "L")
        hug(p, "R")
        return loose(p, (0.1, -1, 0.25))
    return at


def hush(rig: Rig):
    def at(t: float) -> Pose:
        s = ease(0.0, 0.42, t)
        p = crouched(rig, 0.0)
        shake = 5 * math.sin((t - 0.9) * 13) * ease(0.85, 1.0, t) * (1 - ease(1.6, 1.8, t))
        p.face(9 - 5 * s, shake, 6 + 5 * s, 0.5)
        hug(p, "L")
        turn, joint = p.place("head")
        lips = joint + turn @ p.rig.turn0("head").T @ LIPS
        to = lips + np.array([0.004, -0.150, 0.052])
        start = np.array([-0.075, 0.265, 0.285])
        bow = np.array([-0.05, 0.0, 0.07]) * math.sin(math.pi * s)
        wrist = start + (to - start) * s + bow
        fingers = unit(np.array([0.95, -0.25, 0.1]) * (1 - s) + np.array([0.02, 1.0, -0.06]) * s)
        palm = unit(np.array([0, 0.1, -1.0]) * (1 - s) + np.array([0.70, 0.0, -0.72]) * s)
        p.arm("R", wrist, (-1.0, -0.6 * s, 0.1), fingers, palm)
        fold = ease(0.05, 0.35, t)
        curl = lambda a, b, c: (28 + (a - 28) * fold, 34 + (b - 34) * fold, 20 + (c - 20) * fold)
        p.fingers("R", {"index": curl(3, 4, 3), "middle": curl(72, 96, 50), "ring": curl(78, 98, 52), "little": curl(80, 98, 52)}, (18, 34, 30))
        return loose(p, (0.1, -1, 0.25))
    return at


def reach(rig: Rig):
    """Out of a hole at a wrist: the right hand flies half a metre to the front, closes at 0.2 s and pulls."""
    def at(t: float) -> Pose:
        out, shut, back = snap(0.0, 0.17, t, 0.1), ease(0.15, 0.24, t), ease(0.28, 0.6, t)
        p = crouched(rig, 0.0, 26 - 4 * out)
        p.bend("chest", 14 + 10 * out - 8 * back, 22 * out * (1 - 0.6 * back))
        p.face(2, 0, 14 * out, 0.5)
        hug(p, "L")
        start, to = np.array([-0.10, 0.30, 0.24]), np.array([-0.07, 0.56, 0.56])
        wrist = start + (to - start) * out - np.array([0, 0.05, 0.15]) * back
        p.arm("R", wrist, (-1.0, -0.5, 0.0), (0.12, 0.05, 1.0), (0.75, -0.65, 0.0))
        fold = lambda a, b: a + (b - a) * shut
        p.fingers("R", (fold(-6, 58), fold(6, 72), fold(4, 40)), (fold(-14, 24), fold(0, 38), fold(2, 34)), 12 * (1 - shut))
        return loose(p, (0.1, -1, 0.25), (0.0, 0.3 * math.sin(math.pi * out)))
    return at


# ------------------------------------------------------------------ lying, peeping
def curled(rig: Rig):
    """On her right side, the knees to the chest, the hands under the face; the crown lies to -X."""
    def at(t: float) -> Pose:
        breath = math.sin(2 * math.pi * t / 4.0)
        p = Pose(rig)
        p.body((0.16, 0.150, -0.10), 0, 0, -90)
        p.bend("spine", 24 + 1.5 * breath)
        p.bend("chest", 26 - 1.5 * breath)
        p.bend("neck", 26)
        p.bend("head", 12, 0, 6)
        for side in SIDES:
            y = 0.20 if side == "L" else 0.075
            shin = np.array([0.24 if side == "L" else 0.20, y - 0.03 * (side == "L"), 0.06 if side == "L" else 0.09])
            p._limb("thigh." + side, "shin." + side, "foot." + side, shin, (-0.6, 0.05 if side == "L" else -0.02, 1.0), (0, 0, -1))
        head = p.at("head")
        p.arm("R", head + (0.10, -0.085, 0.13), (0.8, 0.5, 0.9), (-1.0, 0.0, 0.05), (0.0, 0.95, -0.2))
        p.arm("L", head + (0.15, 0.03, 0.18), (0.8, 0.5, 0.8), (-0.95, -0.15, -0.1), (0.0, -0.75, -0.6))
        for side in SIDES:
            p.fingers(side, (30, 38, 22), (10, 16, 14), 2)
        return loose(p, (0.25, -0.6, 0.75), (0, 0.0), 0.3)
    return at


def peek_up(rig: Rig):
    """Out of a hole in the floor (its near edge at z = 0.06, the floor at y = 0): the fingers lie on the edge, the eyes rise over it."""
    def at(t: float) -> Pose:
        s = ease(0.25, 0.95, t)
        p = Pose(rig)
        p.body((0, -0.93 + 0.35 * s, -0.10), 4)
        p.bend("spine", 4)
        p.bend("chest", 4)
        for side in SIDES:
            k = way_of(side)
            p._limb("thigh." + side, "shin." + side, "foot." + side, (k * 0.12, -1.50, -0.16), (k * 0.4, 0, 1), (0, 0, -1))
            hold = ease(0.0, 0.16, t - (0.10 if side == "R" else 0.0))
            p.arm(side, (k * 0.20, -0.045 - 0.12 * (1 - hold), -0.035), (k * 0.9, -0.9, -0.3), (0.05 * k, 0.55, 0.85), (0, -0.85, 0.5))
            p.fingers(side, (34 * hold + 4, 26, 12), (4, 10, 8), 9)
        p.face(6 - 8 * s, 0, 16 * ease(1.15, 1.4, t), 0.6)
        return loose(p, (0.1, -1, 0.2))
    return at


CLIPS = {
    "asel_idle": (4.0, idle, True), "asel_look": (0.9, look, False), "asel_scream": (0.6, scream, False), "asel_rear": (0.6, rear, False), "asel_crawl": (SECONDS["asel_crawl"], crawl, True),
    "asel_scuttle": (SECONDS["asel_scuttle"], scuttle, True), "asel_coats": (3.0, coats, True), "asel_hush": (2.2, hush, False), "asel_reach": (0.7, reach, False),
    "asel_curled": (4.0, curled, True), "asel_peek_up": (1.6, peek_up, False),
}


def add_all(glb) -> None:
    rig = Rig(glb)
    for name, (seconds, make, loops) in CLIPS.items():
        add_clip(rig, name, seconds, make(rig), loops, 30 if seconds < 2 else 15)
