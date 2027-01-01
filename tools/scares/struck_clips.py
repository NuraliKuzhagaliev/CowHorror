"""How those of build_struck.py stand, hang and run. Metres, +Y up, the face to +Z; each keeps to the numbers the game reads
from the clips' names (docs/SCARES.md, section 8)."""

from __future__ import annotations

import math

import numpy as np

from asel_clips import ease, snap, way_of
from posekit import SIDES, Pose, Rig, add_clip, turned

# One turn of the run: seconds, and metres of ground in it.
RUN_SECONDS, RUN_METRES = 0.44, 4.0


def standing(rig: Rig, pitch: float = 0.0, forward: float = 0.0, feet: float = 0.1, sink: float = 0.02) -> Pose:
    p = Pose(rig)
    high = rig.at0("hips")[1]
    p.body((0, high - sink, forward), pitch)
    for side in SIDES:
        k = way_of(side)
        p.leg(side, (k * feet, 0.03, 0.10 + 0.03 * k), (k * 0.1, 0, 1), 24, 8)
    return p


def arms_down(p: Pose, out: float = 0.05, ahead: float = 0.02, bend: float = 22.0) -> None:
    for side in SIDES:
        k = way_of(side)
        shoulder = p.at("upper_arm." + side)
        long = np.linalg.norm(p.rig.at0("hand." + side) - p.rig.at0("upper_arm." + side))
        p.arm(side, shoulder + (k * out, -long * 0.985, ahead), (k * 0.3, 0, -1), (0, -1, 0.05), (-k, 0, 0))
        p.fingers(side, (bend * 0.5, bend, bend * 0.8), (2, 8, 12), 4)


# ------------------------------------------------------------------ the vet, upright as he is modelled: the game hangs him by his left foot
def hangs(rig: Rig):
    def at(t: float) -> Pose:
        sway = math.sin(2 * math.pi * t / 4.0)
        return _hung(rig, sway, 0.0)
    return at


def _hung(rig: Rig, sway: float, grabs: float, shake: float = 0.0) -> Pose:
    p = Pose(rig)
    high = rig.at0("hips")[1]
    p.body((0, high, 0), 0)
    p.bend("spine", -5 - 4 * grabs, 0, 1.2 * sway)
    p.bend("chest", -4 - 8 * grabs, 0, 1.2 * sway)
    # The left leg holds him, straight; the right one has fallen aside, bent.
    foot = rig.at0("toe.L")
    p.leg("L", foot + (-0.06, 0.0, 0.0), (0.1, 0, 1), 62, 4)
    hip = p.at("thigh.R")
    p.leg("R", hip + (-0.34, -0.36, 0.1), (-1.0, 0.0, 0.35), 70, 20)
    crown = p.at("head")[1] + 0.25
    for side in SIDES:
        k = way_of(side)
        shoulder = p.at("upper_arm." + side)
        long = np.linalg.norm(rig.at0("hand." + side) - rig.at0("upper_arm." + side))
        down = np.array([shoulder[0] + k * 0.03 + 0.02 * sway, shoulder[1] + long * 0.97, 0.07 + 0.02 * k])
        # To both sides of whoever stands before his face.
        out = np.array([k * 0.25, crown - 0.16 + 0.05 * k, 0.5])
        wrist = down + (out - down) * grabs + np.array([0.006, 0.008, 0.004]) * shake
        fingers = np.array([0.02 * k, 1.0, 0.1]) * (1 - grabs) + np.array([-0.25 * k, 0.15, 1.0]) * grabs
        palm = np.array([-k * 1.0, 0.0, 0.1]) * (1 - grabs) + np.array([-k * 1.0, 0.0, 0.25]) * grabs
        p.arm(side, wrist, (k * 1.0, -0.2, -0.3), fingers, palm)
        bend = 16 + 10 * grabs
        p.fingers(side, (bend * 0.6, bend * 1.3, bend), (0, 12, 18), 4 + 9 * grabs)
    p.face(-6 - 8 * grabs + 2.5 * shake, 2.5 * shake, 3 * sway + 6 * grabs, 0.5)
    return p


def grabs(rig: Rig):
    def at(t: float) -> Pose:
        share = snap(0.0, 0.11, t, 0.16)
        shake = ease(0.06, 0.12, t) * math.sin(t * 84)
        return _hung(rig, 0.0, share, shake)
    return at


# ------------------------------------------------------------------ the postman
def leans(rig: Rig):
    """Over somebody's shoulder, his mouth at their ear; only the breath moves him."""
    def at(t: float) -> Pose:
        breath = math.sin(2 * math.pi * t / 3.0)
        p = standing(rig, 7)
        p.bend("spine", 11 + 0.8 * breath)
        p.bend("chest", 13 - 0.8 * breath)
        arms_down(p, 0.06, 0.05)
        p.face(16, 0, 9 + 0.6 * breath, 0.5)
        return p
    return at


def greets(rig: Rig):
    """Turned to: his face comes down to theirs, the smile goes on growing."""
    def at(t: float) -> Pose:
        down = snap(0.0, 0.12, t, 0.08)
        p = standing(rig, 7 + 3 * down)
        p.bend("spine", 11 + 4 * down)
        p.bend("chest", 13 + 5 * down)
        arms_down(p, 0.06, 0.05)
        p.face(16 - 14 * down, 0, 9 + 13 * ease(0.1, 0.6, t), 0.5)
        return p
    return at


# ------------------------------------------------------------------ the bride
def waits(rig: Rig):
    def at(t: float) -> Pose:
        breath = math.sin(2 * math.pi * t / 4.0)
        p = standing(rig, 0, 0, 0.07, 0.01)
        p.bend("chest", 4 + 0.5 * breath)
        arms_down(p, 0.03, 0.06, 16)
        p.face(13, 0, 17 + 0.5 * breath, 0.5)
        return p
    return at


# The pane stands so far before her feet.
PANE = 0.34


def slaps(rig: Rig):
    """Both palms on the glass, the face after them, as near as it lets her."""
    def at(t: float) -> Pose:
        hit, near = snap(0.0, 0.05, t, 0.0), ease(0.03, 0.12, t)
        shake = ease(0.1, 0.16, t) * (1 - ease(0.6, 0.7, t))
        p = standing(rig, 5 * hit, 0.02, 0.07, 0.01)
        p.bend("spine", 4 * hit)
        p.bend("chest", 5 * hit)
        p.face(3 * (1 - near) - 6 * near + 2.0 * shake * math.sin(t * 77), 2.5 * shake * math.sin(t * 69), 5 + 4.0 * shake * math.sin(t * 73 + 1), 0.5)
        brow = p.at("head") + p.place("head")[0] @ (0.0, 0.10, 0.105)
        p.hips = p.hips + (0, 0, (PANE - 0.02 - brow[2]) * near)
        p._known.clear()
        for side in SIDES:
            k = way_of(side)
            p.leg(side, (k * 0.07, 0.03, 0.06 + 0.05 * k), (k * 0.1, 0, 1), 24, 8)
        high = p.at("head")[1]
        for side in SIDES:
            k = way_of(side)
            start = p.at("upper_arm." + side) + (k * 0.05, -0.1, 0.2)
            to = np.array([k * 0.235, high - 0.02 + 0.05 * k, PANE - 0.012])
            p.arm(side, start + (to - start) * hit, (k * 0.8, -1.0, -0.2), (0.16 * k, 1.0, 0.02), (0, 0, 1))
            p.fingers(side, {"index": (0, 0, 0), "middle": (0, 0, 0), "ring": (0, 1, 0), "little": (1, 2, 0)}, (-8, 0, 2), 12)
        return p
    return at


# ------------------------------------------------------------------ the one more
def stands(rig: Rig):
    def at(_t: float) -> Pose:
        p = standing(rig, 0, 0, 0.07, 0.0)
        arms_down(p, 0.02, 0.0, 14)
        p.face(4, 0, 0, 0.5)
        return p
    return at


def runs(rig: Rig):
    """Long steps; the arms hang as if they did not belong to it, the head does not move at all."""
    def at(t: float) -> Pose:
        turn = 2 * math.pi * t / RUN_SECONDS
        high = rig.at0("hips")[1]
        p = Pose(rig)
        p.body((0, high - 0.09 + 0.045 * abs(math.sin(turn)), 0), 9, 7 * math.sin(turn))
        p.bend("spine", 4, -7 * math.sin(turn))
        p.bend("chest", 3)
        for side in SIDES:
            k = way_of(side)
            own = (turn / (2 * math.pi) + (0.0 if side == "L" else 0.5)) % 1.0
            # On the ground for the first 0.35 of the turn, going back under the body; then through the air to the front.
            if own < 0.35:
                share = own / 0.35
                ball = (k * 0.08, 0.03 + 0.05 * ease(0.7, 1.0, share), 0.62 - 1.24 * share)
                down = 20 + 45 * ease(0.5, 1.0, share)
            else:
                share = (own - 0.35) / 0.65
                ball = (k * 0.08, 0.08 + 0.52 * math.sin(math.pi * min(share * 1.15, 1.0)) ** 1.2, -0.62 + 1.24 * ease(0.05, 1.0, share))
                down = 70 - 55 * ease(0.3, 1.0, share)
            p.leg(side, ball, (k * 0.05, 0.25, 1), down, 4)
        for side in SIDES:
            k = way_of(side)
            shoulder = p.at("upper_arm." + side)
            long = np.linalg.norm(rig.at0("hand." + side) - rig.at0("upper_arm." + side))
            lag = 0.05 * math.sin(turn * 2 + k)
            p.arm(side, shoulder + (k * (0.05 + 0.02 * math.sin(turn)), -long * 0.97, -0.16 + lag), (k * 0.3, 0, -1), (0, -1, -0.25), (-k, 0, 0))
            p.fingers(side, (8, 16, 12), (2, 8, 12), 4)
        p.face(6, 0, 0, 0.5)
        return p
    return at


# The rider's eyes, over and before the place on the rack where he sits.
EYES_UP, EYES_ON = 0.72, 0.56


def covers(rig: Rig):
    """3.6 s, on the rack behind somebody: two hands come from both sides of their head, slowly, and lie over their eyes. They press."""
    def at(t: float) -> Pose:
        up, shut, press = ease(0.0, 0.9, t), ease(0.9, 2.3, t), snap(3.0, 3.1, t, 0.3)
        breath = math.sin(t * 2.2)
        p = Pose(rig)
        p.body((0, 0.09, -0.02), 7)
        p.bend("spine", 13 + breath)
        p.bend("chest", 11 - breath)
        for side in SIDES:
            k = way_of(side)
            p.leg(side, (k * 0.27, -0.52, 0.2), (k * 0.6, 0.1, 1), 45, 14)
        for side in SIDES:
            k = way_of(side)
            level = EYES_UP + 0.02 * k
            below = np.array([k * 0.33, 0.42, 0.4])
            beside = np.array([k * 0.27, level - 0.02, EYES_ON + 0.1])
            before = np.array([k * (0.135 - 0.012 * press), level - 0.035, EYES_ON + 0.15 - 0.045 * press])
            wrist = below + (beside - below) * up + (before - beside) * shut
            out = np.array([-k * 0.15, 0.5, 1.0])
            over = np.array([-k * 1.0, 0.3, 0.1])
            p.arm(side, wrist, (k * 1.0, -0.5, -0.2), out + (over - out) * shut, np.array([-k * 1.0, 0.0, 0.05]) * (1 - shut) + np.array([-k * 0.1, 0.0, -1.0]) * shut)
            bend = 26 - 16 * shut + 10 * press
            p.fingers(side, {"index": (bend * 0.5, bend, bend * 0.8), "middle": (bend * 0.6, bend, bend * 0.8), "ring": (bend * 0.7, bend * 1.1, bend * 0.9),
                             "little": (bend * 0.9, bend * 1.3, bend)}, (4, 10, 14), 11 - 8 * shut)
        p.face(4, 0, 9 * ease(1.2, 2.6, t), 0.5)
        return p
    return at


def rides(rig: Rig):
    """On a saddle, the feet on pedals that turn; his hands lie on the bar. The head is turned by the game, not here."""
    def at(t: float) -> Pose:
        turn = 2 * math.pi * t / RIDE_SECONDS
        p = Pose(rig)
        p.body((0, 0.02, 0), 17)
        p.bend("spine", 9)
        p.bend("chest", 6)
        for side in SIDES:
            k = way_of(side)
            own = turn + (0 if side == "L" else math.pi)
            p.leg(side, (k * 0.1, CRANK[0] + 0.17 * math.cos(own), CRANK[1] + 0.17 * math.sin(own)), (k * 0.12, 0.2, 1), 32 + 10 * math.sin(own), 2)
            p.arm(side, (k * 0.25, BAR[0], BAR[1] - 0.05), (k * 1.0, -0.6, -0.2), (-k * 0.1, -0.15, 1.0), (0, -1.0, 0.1))
            p.fingers(side, (28, 44, 30), (8, 20, 24), 3)
        p.face(3, 0, 0, 0.5)
        return p
    return at


def looks(rig: Rig, side: int):
    """The same, and his head comes round to one side (+1 his left), further than it should, 1.2 s."""
    ride = rides(rig)

    def at(t: float) -> Pose:
        p = ride(t % RIDE_SECONDS)
        share = ease(0.1, 1.0, t)
        p.bend("chest", 6, 24 * side * share)
        for hand in SIDES:
            k = way_of(hand)
            p.arm(hand, (k * 0.25, BAR[0], BAR[1] - 0.05), (k * 1.0, -0.6, -0.2), (-k * 0.1, -0.15, 1.0), (0, -1.0, 0.1))
        p.face(3 - 4 * share, 128 * side * share, 12 * side * share, 0.6)
        return p
    return at


# One turn of the cranks (seconds); from the top of the saddle: the axle of the cranks and the bar (up, forward).
RIDE_SECONDS = 0.95
CRANK, BAR = (-0.62, 0.3), (0.12, 0.62)


# From the shoulder on the floor to the wrist (metres), by the time of the clip.
def under(rig: Rig):
    """Flat on its belly under something low, 3 s; only the left arm is ever shown. Out in 0.07 s, it holds an ankle until 0.95, lets go finger by
    finger, and goes back over the boards, slowly."""
    def at(t: float) -> Pose:
        p = Pose(rig)
        p.body((0, 0.16, -0.6), 90)
        p.bend("spine", -4)
        p.bend("chest", -4)
        for side in SIDES:
            k = way_of(side)
            p.leg(side, (k * 0.1, 0.05, -1.5), (0, -1, 0), 85, 4)
        p.arm("R", p.at("upper_arm.R") + (-0.1, -0.05, -0.5), (-1, 0, 0), (0, 0, -1), (0, 1, 0))
        shoulder = p.at("upper_arm.L")
        long = np.linalg.norm(rig.at0("hand.L") - rig.at0("upper_arm.L"))
        out = snap(0.0, 0.07, t, 0.04)
        drag = 0.14 * ease(0.1, 0.5, t)
        back = ease(1.45, 2.9, t)
        reach = long * (0.45 + 0.53 * out) - drag
        reach = reach + (long * 0.25 - reach) * back
        high = 0.3 * out * (1 - ease(1.2, 1.55, t)) + 0.035
        p.arm("L", np.array([shoulder[0] - 0.02, high, shoulder[2] + reach]), (0.5, -0.8 + 1.1 * ease(1.2, 1.55, t), 0), (-0.12, -0.05 - 0.25 * ease(1.2, 1.5, t), 1.0), np.array([-1.0, -0.15, 0]) * (1 - ease(1.1, 1.5, t)) + np.array([0, -1.0, 0]) * ease(1.1, 1.5, t))
        grip = ease(0.03, 0.09, t)
        bends = {}
        for number, digit in enumerate(("little", "ring", "middle", "index")):
            opens = ease(0.95 + 0.1 * number, 1.07 + 0.1 * number, t)
            claw = ease(1.4, 1.6, t)
            a = 6 + 44 * grip * (1 - opens) + 14 * claw
            bends[digit] = (a, a * 1.1 + 12 * claw, a * 0.8 + 14 * claw)
        p.fingers("L", bends, (10 + 20 * grip * (1 - ease(1.2, 1.4, t)), 14, 20), 5)
        return p
    return at


CLIPS = {
    "vet": (("vet_hangs", 4.0, hangs, True), ("vet_grabs", 0.7, grabs, False)),
    "post": (("post_leans", 3.0, leans, True), ("post_greets", 0.7, greets, False)),
    "bride": (("bride_waits", 4.0, waits, True), ("bride_slaps", 0.7, slaps, False)),
    "nobody": (("nobody_stands", 1.0, stands, True), ("nobody_runs", RUN_SECONDS, runs, True),
               ("nobody_covers", 3.6, covers, False), ("nobody_rides", RIDE_SECONDS, rides, True), ("nobody_looks_left", 1.2, lambda rig: looks(rig, 1), False), ("nobody_looks_right", 1.2, lambda rig: looks(rig, -1), False),
               ("nobody_under", 3.0, under, False)),
}


def add_all(glb, name: str) -> None:
    rig = Rig(glb)
    for called, seconds, made, loops in CLIPS[name]:
        add_clip(rig, called, seconds, made(rig), loops)
