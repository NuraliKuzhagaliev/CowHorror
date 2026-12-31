class_name HangPose
extends RefCounted
## Somebody whose ground has gone from under them: they fall on their belly over an edge, slide down, hang there and climb out.
## Pure arithmetic over an edge in the world: `Edge` +Z runs in over the solid ground, -Z out over the drop, +X is the right of
## somebody who stands on it and looks out. Works for every body with a RigMeasure, a player's or Arman's: it says where the
## body's root is and what its limbs do; whose hand holds them is WristClasp's.

## Where the chest is over the seconds: z over the solid ground, y over its edge (metres), how far the trunk is tipped (radians).
const FALLS: Array[Array] = [
	[0.26, Vector3(0.34, 0.20, 1.40)], [0.50, Vector3(0.26, 0.17, 1.28)], [0.95, Vector3(0.04, 0.03, 0.80)], [1.35, Vector3(-0.27, -0.40, 0.16)],
]
const CLIMBS: Array[Array] = [
	[0.0, Vector3(-0.27, -0.40, 0.16)], [0.55, Vector3(-0.14, -0.05, 0.38)], [1.0, Vector3(0.24, 0.22, 1.10)],
	[1.45, Vector3(0.62, 0.46, 1.10)], [2.1, Vector3(1.0, 1.25, 0.04)],
]
const FALL_SECONDS: float = 1.35
const CLIMB_SECONDS: float = 2.1
## The chest is so high over the soles of somebody who stands (metres, scale 1).
const CHEST: float = 1.25
## The one who hangs is so far to the right of the middle: his right arm goes up beside his face, not before it. Climbing out
## he goes on to the right, past whoever is there (metres).
const ASIDE: float = 0.08
const CLIMBS_PAST: float = 0.34
## Hanging, the body swings so far, so often (metres, radians a second); while it slides the legs run in the air.
const SWINGS: float = 0.022
const SWING_RATE: float = 2.3
const KICKS: Vector2 = Vector2(0.75, 0.13)
const KICK_RATE: Vector2 = Vector2(13.0, 3.1)
## The hands on the concrete: so far to each side, so far in over it, and a palm's thickness up.
const HAND_ASIDE: float = 0.27
const HAND_IN: float = 0.15
const HAND_UP: float = 0.012
## The free right hand is held up to whoever may take it.
const ASKS: Vector3 = Vector3(-0.2, 0.34, 0.26)
const ASKS_ON_ROAD: Vector3 = Vector3(-0.27, 0.4, 0.74)

## Flat on the road instead of over an edge (ArmanSpill): forward over the handlebar, then up again.
const SPILLS: Array[Array] = [[0.3, Vector3(0.22, 0.42, 1.15)], [0.46, Vector3(0.34, 0.17, 1.5)]]
const GETS_UP: Array[Array] = [
	[0.0, Vector3(0.34, 0.17, 1.5)], [0.45, Vector3(0.42, 0.42, 1.0)], [0.8, Vector3(0.46, 0.7, 0.7)], [UP_SECONDS, Vector3(0.5, 1.25, 0.04)],
]
const UP_SECONDS: float = 1.2
## The limbs go through the same as at the edge from the knees on: that is so far into the climb, and so much of it a second.
const FROM_KNEES: Vector2 = Vector2(0.75, 1.13)

var is_on_road: bool = false
var edge: Transform3D
var rig: RigMeasure
## Where the body stood when the ground went (its root, the world).
var from: Transform3D


func _init(over: Transform3D, of: RigMeasure, stood: Transform3D) -> void:
	edge = over
	rig = of
	from = stood


## The chest (x aside, y up, z in) and the tip of the trunk, `seconds` after the ground went and `climbing` seconds after they
## began to climb (below 0: not yet).
func chest_at(seconds: float, climbing: float) -> Vector4:
	var place: Vector3
	if climbing >= 0.0:
		place = _along(GETS_UP if is_on_road else CLIMBS, climbing)
	else:
		place = _along(SPILLS if is_on_road else FALLS, seconds)
	var hangs: float = 0.0 if is_on_road else smoothstep(0.9, 1.4, seconds) * (1.0 - smoothstep(0.0, 0.8, climbing))
	var aside: float = 0.0 if is_on_road else ASIDE + (CLIMBS_PAST - ASIDE) * smoothstep(0.35, 1.2, climbing)
	return Vector4(aside + sin(seconds * SWING_RATE) * SWINGS * hangs, place.y, place.x, place.z + sin(seconds * SWING_RATE * 0.8) * 0.03 * hangs)


## The root of the body (the world): the soles of somebody who stands.
func root_at(seconds: float, climbing: float) -> Transform3D:
	var chest: Vector4 = chest_at(seconds, climbing)
	var turned: Basis = edge.basis * Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -chest.w)
	var root: Transform3D = Transform3D(turned, edge * Vector3(chest.x, chest.y, chest.z) - turned.y * CHEST * rig.scale)
	var first: float = ((SPILLS if is_on_road else FALLS)[0] as Array)[0]
	if climbing < 0.0 and seconds < first:
		return from.interpolate_with(root, ease(clampf(seconds / first, 0.0, 1.0), 1.6))
	return root


## The legs, and the hands on the concrete. `asks`: how far the right hand is held up (0: it lies on the edge as well).
func fill(out: PoseTargets, to_canon: Transform3D, seconds: float, climbing: float, asks: float) -> void:
	var chest: Vector4 = chest_at(seconds, climbing)
	if is_on_road and climbing >= 0.0:
		climbing = FROM_KNEES.x + climbing * FROM_KNEES.y
	_legs(out, to_canon, seconds, climbing, chest)
	var there: float = smoothstep(0.02, 0.24, seconds) * (1.0 - smoothstep(1.35, 1.8, climbing))
	if there <= 0.0:
		return
	var in_at: float = maxf(HAND_IN, chest.z + 0.24 * smoothstep(0.1, 0.4, chest.y + 0.35))
	for side: int in 2:
		# His left is the right of whoever stands before him.
		var aside: float = HAND_ASIDE if side == RigMeasure.LEFT else -HAND_ASIDE
		var lies: Vector3 = Vector3(chest.x + aside, HAND_UP, in_at)
		var hold: HandHold = HandHold.flat_on(side, edge * lies, edge.basis.z, there)
		hold.elbow = HeldPose.side_point(Vector3(0.9, -0.5, 0.2), side)
		hold.put(out, to_canon)
	if asks > 0.0:
		var up: Vector3 = edge * ((ASKS_ON_ROAD if is_on_road else ASKS) + Vector3(sin(seconds * 9.0) * 0.012, sin(seconds * 7.0) * 0.015, 0.0))
		var asking: HandHold = HandHold.make(RigMeasure.RIGHT, up, edge.basis * Vector3(0.8, -0.2, 0.5).normalized(), edge.basis * Vector3(0.0, 1.0, 0.3).normalized(), HandRig.open_palm(), asks * there)
		asking.put(out, to_canon)


func _legs(out: PoseTargets, to_canon: Transform3D, seconds: float, climbing: float, chest: Vector4) -> void:
	var long: float = rig.leg_length()
	var slides: float = 1.0 - smoothstep(0.7, 1.5, seconds)
	var works: float = maxf(slides, smoothstep(0.0, 0.3, climbing) * (1.0 - smoothstep(0.9, 1.2, climbing)))
	var stands: float = smoothstep(1.45, 2.05, climbing)
	var kneels: float = smoothstep(0.75, 1.2, climbing)
	for side: int in 2:
		var turn: float = seconds * lerpf(KICK_RATE.y, KICK_RATE.x, works) + (PI if side == RigMeasure.RIGHT else 0.0)
		var swing: float = sin(turn) * lerpf(KICKS.y, KICKS.x, works) + 0.06
		var hip: Vector3 = rig.hip_joint_rest[side]
		var bent: float = lerpf(0.97, 0.86, works * (0.5 + 0.5 * cos(turn)))
		var ankle: Vector3 = hip + Vector3(0.0, -cos(swing), -sin(swing)) * long * bent
		if is_on_road:
			# Behind him on the road, the toes down.
			var aside: float = 0.14 if side == RigMeasure.LEFT else -0.14
			ankle = to_canon * (edge * Vector3(aside, 0.1, chest.z - 0.3 - long * 0.93))
		if kneels > 0.0:
			# The right knee comes up over the edge first, the left foot after it.
			var on_top: Vector3 = Vector3(-0.13 if side == RigMeasure.RIGHT else 0.13, rig.ankle_drop(), 0.32 if side == RigMeasure.RIGHT else -0.02)
			ankle = ankle.lerp(to_canon * (edge * (on_top + Vector3(chest.x, 0.0, 0.2 if is_on_road else 0.0))), kneels * (1.0 if side == RigMeasure.RIGHT else smoothstep(1.2, 1.5, climbing)))
		var rest: Vector3 = Vector3(hip.x, rig.ankle_drop(), 0.0)
		out.leg_target[side] = ankle.lerp(rest, stands)
		out.leg_weight[side] = smoothstep(0.0, 0.2, seconds) * (1.0 - smoothstep(1.9, 2.1, climbing))


static func _along(keys: Array[Array], at: float) -> Vector3:
	var before: Array = keys[0]
	for key: Array in keys:
		if at < float(key[0]):
			var share: float = (at - float(before[0])) / maxf(float(key[0]) - float(before[0]), 0.001)
			return (before[1] as Vector3).lerp(key[1], smoothstep(0.0, 1.0, share))
		before = key
	return before[1]
