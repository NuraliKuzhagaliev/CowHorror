class_name CowFarmerBeats
extends RefCounted
## The choreography of the end of chapter 2 in full (`FarmFinaleShow` plays its best seconds live): the cow on her long flesh legs walks
## into the farm, the farmer fights her, she wraps him, lifts him, swallows him feet first and turns into her last body.
## Pure numbers of the scene's clock in the stage's own space (origin in the gate on the ground, -Z out of the farm,
## +Z into the yard), so every peer and every test gets the same pose for the same second. `CowFarmerFight` draws it.

## When each part of the scene starts (seconds).
const APPROACH: float = 3.0
const OVER_FENCE: float = 8.0
const FACE_OFF: float = 10.0
const GRAB: float = 10.5
const WHIP: float = 12.45
const UP_AGAIN: float = 13.4
const WRAP: float = 14.3
const LIFT: float = 15.0
const SWALLOW: float = 17.5
const GONE: float = 22.0
const CHANGE: float = 23.0
const NEW_BODY: float = 25.0
const END: float = 33.5

## Her body is this many times as big as in the game: she has to take a man of three metres whole.
const COW_SCALE: float = 2.0
## Her last body after the meal (the owner may want 1.0, the size she has in the chapters after).
const S4_SCALE: float = 1.3
## The legs: four, each this long at least, stepping in diagonal pairs.
const LEG_LENGTH: float = 11.0
const ARM_LENGTH: float = 12.0
const STEP_SECONDS: float = 1.1
const SWING_SHARE: float = 0.45
## Where a foot stands from the middle of her body (on the ground, her space: -Z forward).
const FEET: Array[Vector3] = [Vector3(-4.2, 0.0, -3.4), Vector3(4.2, 0.0, -3.4), Vector3(-4.2, 0.0, 3.6), Vector3(4.2, 0.0, 3.6)]
## Which pair a leg steps with (front left with rear right).
const PAIR: Array[int] = [0, 1, 1, 0]
## The hips and the roots of the two arms on the body (the form's space, unscaled model metres).
const HIPS: Array[Vector3] = [Vector3(-0.4, 1.15, -0.55), Vector3(0.4, 1.15, -0.55), Vector3(-0.4, 1.15, 0.75), Vector3(0.4, 1.15, 0.75)]
const ARM_ROOTS: Array[Vector3] = [Vector3(-0.25, 1.6, -0.2), Vector3(0.25, 1.6, 0.25)]
## Where her mouth is on the model (the open front of the skull, the form's space, unscaled).
const MOUTH: Vector3 = Vector3(0.0, 1.18, -1.42)
## The body is turned about this point when she lifts her nose to swallow (the form's space, unscaled).
const PIVOT: Vector3 = Vector3(0.0, 1.3, 0.0)
## Her mouth points up so far while she swallows (radians).
const NOSE_UP: float = 1.15
## How far he goes into her: his height with the hat and a little more.
const SINK: float = 3.6

## [time, value] keys, smoothed between: where the middle of her body stands on the ground.
const COW_AT: Array = [
	[0.0, Vector3(-30.0, 0.0, -21.0)], [APPROACH, Vector3(-30.0, 0.0, -21.0)], [OVER_FENCE, Vector3(-9.5, 0.0, -5.5)],
	[9.6, Vector3(-6.5, 0.0, 2.5)], [FACE_OFF + 0.6, Vector3(-5.5, 0.0, 7.0)], [11.4, Vector3(-5.5, 0.0, 7.0)],
	[12.1, Vector3(-4.4, 0.0, 6.0)], [12.7, Vector3(-5.2, 0.0, 6.8)], [CHANGE, Vector3(-5.2, 0.0, 6.8)],
	[NEW_BODY + 1.5, Vector3(-5.2, 0.0, 6.8)], [30.0, Vector3(-0.8, 0.0, 1.4)], [END, Vector3(-0.8, 0.0, 1.4)],
]
## Which way she faces (yaw of her -Z).
const COW_YAW: Array = [
	[0.0, -2.2], [OVER_FENCE, -2.2], [9.6, -2.75], [FACE_OFF + 0.6, -1.6], [11.6, -0.9], [CHANGE, -0.9],
	[NEW_BODY + 1.5, -0.6], [29.0, 0.0], [END, 0.0],
]
## How high the bottom of her model is above the ground (her body rides on the legs).
const COW_LIFT: Array = [
	[0.0, 3.0], [11.5, 3.0], [12.1, 2.4], [12.7, 3.0], [CHANGE, 3.0], [NEW_BODY - 0.3, 0.0], [END, 0.0],
]
const COW_PITCH: Array = [
	[0.0, 0.0], [LIFT + 1.2, 0.0], [SWALLOW, NOSE_UP], [GONE + 0.3, NOSE_UP], [CHANGE + 0.6, 0.0], [END, 0.0],
]
## The farmer on the ground (his feet): in the gate, the run, the drag, thrown back, up again and the second run.
const FARMER_AT: Array = [
	[0.0, Vector3(0.0, 0.0, 0.6)], [GRAB, Vector3(0.0, 0.0, 0.6)], [11.3, Vector3(-1.6, 0.0, 3.6)],
	[12.3, Vector3(-0.6, 0.0, 2.6)], [WHIP, Vector3(-0.6, 0.0, 2.6)], [12.95, Vector3(3.4, 0.0, -0.6)],
	[13.9, Vector3(3.4, 0.0, -0.6)], [WRAP + 0.2, Vector3(-1.4, 0.0, 3.4)], [END, Vector3(-1.4, 0.0, 3.4)],
]
## Thrown on his back and up again (radians about his own X).
const FARMER_TILT: Array = [[0.0, 0.0], [WHIP, 0.0], [12.95, -1.35], [UP_AGAIN, -1.35], [13.9, 0.0], [END, 0.0]]
## 0 on the ground, 1 held in front of her mouth: the arms lift him.
const FARMER_LIFT: Array = [[0.0, 0.0], [LIFT, 0.0], [SWALLOW - 0.3, 1.0], [END, 1.0]]
## How far he is inside her (metres below her mouth), in gulps.
const FARMER_SINK: Array = [
	[0.0, 0.0], [SWALLOW, 0.0], [18.4, 1.0], [18.9, 1.0], [19.6, 2.0], [20.1, 2.0], [20.8, 2.9], [21.3, 2.9], [GONE, SINK],
	[END, SINK],
]
## The two arms coil round him (0 none, 1 all the way) and let go of him once he is in.
const COIL: Array = [[0.0, 0.0], [WRAP, 0.0], [LIFT, 1.0], [19.4, 1.0], [20.6, 0.0], [END, 0.0]]
## The legs and the arms go back into her body.
const RETRACT: Array = [[0.0, 0.0], [CHANGE, 0.0], [NEW_BODY - 0.2, 1.0], [END, 1.0]]

## The sounds of the scene: [time, source, place ("cow", "farmer", "mouth", "gate" or "lantern"), dB, pitch].
## None of them was heard by whoever wrote the scene; they need the owner's ear (docs/CUTSCENES.md).
const SOUNDS: Array = [
	[0.3, "res://assets/audio/sfx/ai/cow_bell_2.ogg", "gate", -4.0, 0.8],
	[6.4, "res://assets/audio/sfx/ai/cow_roar_1.ogg", "cow", 6.0, 0.72],
	[9.2, "res://assets/audio/sfx/lib/hit_wood_2.ogg", "gate", 2.0, 0.6],
	[9.35, "res://assets/audio/sfx/lib/slam_wood.ogg", "gate", 0.0, 0.7],
	[FACE_OFF, "res://assets/audio/sfx/farmer/roar_1.ogg", "farmer", 6.0, 0.9],
	[11.35, "res://assets/audio/sfx/farmer/grunt.ogg", "farmer", 4.0, 0.85],
	[11.8, "res://assets/audio/sfx/ai/cow_growl_2.ogg", "cow", 4.0, 0.7],
	[WHIP, "res://assets/audio/sfx/cow/cow_kill_hit_1.wav", "farmer", 6.0, 0.7],
	[12.95, "res://assets/audio/sfx/farmer/body_drop.ogg", "farmer", 4.0, 0.7],
	[13.05, "res://assets/audio/sfx/lib/hit_metal_2.ogg", "lantern", -2.0, 1.1],
	[13.9, "res://assets/audio/sfx/farmer/roar_2.ogg", "farmer", 6.0, 0.85],
	[WRAP + 0.2, "res://assets/audio/sfx/ai/drag_1.ogg", "farmer", 2.0, 0.6],
	[LIFT + 0.2, "res://assets/audio/sfx/ai/cow_roar_2.ogg", "cow", 6.0, 0.62],
	[LIFT + 1.0, "res://assets/audio/sfx/farmer/choke_male.ogg", "farmer", 2.0, 0.7],
	[SWALLOW + 0.1, "res://assets/audio/sfx/lib/monster_snarl_3.ogg", "mouth", 4.0, 0.55],
	[18.4, "res://assets/audio/sfx/farmer/body_drop.ogg", "mouth", 2.0, 0.5],
	[18.6, "res://assets/audio/sfx/farmer/roar_2.ogg", "mouth", -4.0, 0.8],
	[19.6, "res://assets/audio/sfx/farmer/body_drop.ogg", "mouth", 2.0, 0.45],
	[19.7, "res://assets/audio/sfx/lib/monster_snarl_5.ogg", "mouth", 0.0, 0.5],
	[20.8, "res://assets/audio/sfx/farmer/body_drop.ogg", "mouth", 2.0, 0.42],
	[21.7, "res://assets/audio/sfx/farmer/neck_snap.ogg", "mouth", 2.0, 0.8],
	[CHANGE + 0.2, "res://assets/audio/sfx/cow/cow_transform_1.wav", "cow", 4.0, 0.8],
	[CHANGE + 1.3, "res://assets/audio/sfx/cow/cow_transform_2.wav", "cow", 4.0, 0.75],
	[NEW_BODY, "res://assets/audio/sfx/cow/cow_roar_3.wav", "cow", 8.0, 0.7],
	[28.0, "res://assets/audio/sfx/ai/cow_bell_3.ogg", "cow", 0.0, 0.7],
]
const STEP_SOUND: String = "res://assets/audio/sfx/ai/cow_step_%d.ogg"


## A value of `keys` at `t`: eased between the two keys around it, the first or last outside them.
static func sample(keys: Array, t: float) -> Variant:
	if t <= float(keys[0][0]):
		return keys[0][1]
	for index: int in range(1, keys.size()):
		var after: Array = keys[index]
		if t <= float(after[0]):
			var before: Array = keys[index - 1]
			var span: float = float(after[0]) - float(before[0])
			var share: float = smoothstep(0.0, 1.0, (t - float(before[0])) / span) if span > 0.0 else 1.0
			if before[1] is Vector3:
				return (before[1] as Vector3).lerp(after[1] as Vector3, share)
			return lerpf(float(before[1]), float(after[1]), share)
	return keys[keys.size() - 1][1]


static func number(keys: Array, t: float) -> float:
	return float(sample(keys, t))


static func point(keys: Array, t: float) -> Vector3:
	return sample(keys, t) as Vector3


## Where she stands and which way she faces (the stage's space, on the ground).
static func cow_frame(t: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, number(COW_YAW, t)), point(COW_AT, t))


## Where the foot of leg `leg` stands at `t` (the stage's space): it steps with its pair while she goes, a long arc
## over what is in the way, and stays put while she stands.
static func foot(leg: int, t: float) -> Vector3:
	var offset: float = STEP_SECONDS * 0.5 * float(PAIR[leg])
	var cycle: float = (t - offset) / STEP_SECONDS
	var step: int = floori(cycle)
	var into: float = cycle - float(step)
	var to: Vector3 = _plant(leg, step, offset)
	if into >= SWING_SHARE:
		return to
	var from: Vector3 = _plant(leg, step - 1, offset)
	var share: float = smoothstep(0.0, 1.0, into / SWING_SHARE)
	# A foot that does not go anywhere is not lifted: standing, she does not tap.
	var way: float = from.distance_to(to)
	var lift: float = (0.6 + 0.35 * way) * clampf(way / 0.4, 0.0, 1.0) * sin(PI * into / SWING_SHARE)
	return from.lerp(to, share) + Vector3.UP * lift


## Where the foot is put down at the end of the swing of step `step`: a little ahead of where she will be.
static func _plant(leg: int, step: int, offset: float) -> Vector3:
	var lands: float = float(step) * STEP_SECONDS + offset + STEP_SECONDS * SWING_SHARE
	return cow_frame(maxf(lands, 0.0) + STEP_SECONDS * 0.4) * FEET[leg]


## Every moment a foot comes down while she walks, with the place: [time, Vector3]. Standing feet are not heard.
static func touchdowns(until: float) -> Array:
	var out: Array = []
	for leg: int in FEET.size():
		var offset: float = STEP_SECONDS * 0.5 * float(PAIR[leg])
		var step: int = 0
		while true:
			var lands: float = float(step) * STEP_SECONDS + offset + STEP_SECONDS * SWING_SHARE
			if lands > until:
				break
			var to: Vector3 = _plant(leg, step, offset)
			if lands > 0.0 and _plant(leg, step - 1, offset).distance_to(to) > 0.3:
				out.append([lands, to])
			step += 1
	out.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	return out


## The farmer on the ground before the arms take him (the stage's space, his feet).
static func farmer_ground(t: float) -> Vector3:
	return point(FARMER_AT, t)


## Which way he faces: out at the truck, round to her when she comes, at her body from then on.
static func farmer_yaw(t: float) -> float:
	var out: float = 0.0
	var to_her: Vector3 = cow_frame(t).origin - farmer_ground(t)
	var at_her: float = atan2(-to_her.x, -to_her.z)
	var share: float = smoothstep(FACE_OFF - 1.0, FACE_OFF, t)
	# Thrown back he lies facing her; the turn takes the short way.
	return out + wrapf(at_her - out, -PI, PI) * share


## Where he looks with his head: the truck, then the noise of her, then her.
static func farmer_look(t: float) -> Vector3:
	if t < APPROACH:
		return Vector3(0.0, 2.5, -30.0)
	return cow_frame(t).origin + Vector3.UP * 6.0


## The scene's state at a second, as a name (tests and the debug view).
static func part_at(t: float) -> StringName:
	var parts: Array = [
		[APPROACH, &"gate"], [OVER_FENCE, &"approach"], [FACE_OFF, &"fence"], [WHIP, &"grab"], [WRAP, &"thrown"],
		[LIFT, &"wrap"], [SWALLOW, &"lift"], [GONE, &"swallow"], [CHANGE, &"eaten"], [NEW_BODY, &"change"], [END, &"stage4"],
	]
	for part: Array in parts:
		if t < float(part[0]):
			return part[1]
	return &"over"


## The points of a coil round a man standing at `feet` (world), from `from_height` to `to_height` above his feet,
## the first point at the top: an arm wound round him. `turns` times round, `radius` from his middle.
static func coil(feet: Vector3, from_height: float, to_height: float, turns: float, radius: float, start_angle: float) -> PackedVector3Array:
	var points: PackedVector3Array = []
	var count: int = 18
	for index: int in count:
		var share: float = float(index) / float(count - 1)
		var angle: float = start_angle + TAU * turns * share
		var height: float = lerpf(from_height, to_height, share)
		points.append(feet + Vector3(cos(angle) * radius, height, sin(angle) * radius))
	return points


## A smooth line through `points` (Catmull-Rom), `per` points between two of them.
static func smooth(points: PackedVector3Array, per: int = 4) -> PackedVector3Array:
	if points.size() < 3:
		return points
	var out: PackedVector3Array = []
	for index: int in points.size() - 1:
		var p0: Vector3 = points[maxi(index - 1, 0)]
		var p1: Vector3 = points[index]
		var p2: Vector3 = points[index + 1]
		var p3: Vector3 = points[mini(index + 2, points.size() - 1)]
		for part: int in per:
			var s: float = float(part) / float(per)
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * s + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * s * s + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * s * s * s))
	out.append(points[points.size() - 1])
	return out


## From the stage's space to the world: the stage stands at `origin` turned by `yaw`.
static func to_world(origin: Vector3, yaw: float, local: Vector3) -> Vector3:
	return origin + Basis(Vector3.UP, yaw) * local
