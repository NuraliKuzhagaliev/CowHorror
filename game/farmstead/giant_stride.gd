class_name GiantStride
extends SkeletonModifier3D
## How the giant of chapter 2 moves: the whole pose is worked out from his real ground speed, so a planted foot stays
## where it was put down at any pace. A slow heavy walk turns into long bounding strides with both feet off the ground;
## under a ceiling he folds (knees, hips, back) and keeps his face forward. The arms swing against the legs, hold the
## lantern, take somebody and keep him on the left shoulder. Everything is in the skeleton's space: metres of the
## unscaled model, +Z forward, +X his left.

## A foot came down: 0 the left one, 1 the right one.
signal foot_down(side: int)

const LEFT: int = 0
const RIGHT: int = 1
const SIDES: Array[String] = ["L", "R"]
## Length of one full cycle (two steps) by speed, and its cap.
const STRIDE_BASE: float = 0.86
const STRIDE_PER_SPEED: float = 0.65
const STRIDE_MAX: float = 4.6
## How far a planted foot travels under him.
const CONTACT_WALK: float = 1.02
const CONTACT_RUN: float = 0.98
## Between these speeds the walk becomes a run.
const RUN_FROM: float = 2.0
const RUN_FULL: float = 3.2
const HIPS_STAND: float = 1.1
const HIPS_WALK: float = 1.0
const HIPS_RUN: float = 0.94
const HIPS_FOLDED: float = 0.6
## Sitting: the hips are so high and so far back, the feet so far ahead.
const HIPS_SIT: float = 0.43
const SITS_BACK: float = 0.22
const FEET_AHEAD: float = 0.3
## On all fours: the knees and the hands on the ground, the back flat under a ceiling of 1.1 m (0.73 of the model).
const HIPS_CRAWL: float = 0.46
const CRAWL_BACK: float = -0.34
const CRAWL_LEAN: float = 1.58
## ... and wherever he looks and however his head is thrown, his nose does not come up further than this: the hat would go
## through the ceiling (radians down from level).
const CRAWL_NOSE: float = 0.85
## Looking in under something: so much further down goes the chest, and so far over his head lies.
const PEER_LEAN: float = 0.32
const PEER_ROLL: float = 0.75
const CRAWL_STEP: float = 0.2
const CRAWL_SHARE: float = 0.6
const CRAWL_LIFT: float = 0.07
const KNEE: float = 0.07
const PALM: float = 0.05
## Starved, his head is thrown this far at the most: up or down, round, onto the shoulder (radians).
const JERKS: Vector3 = Vector3(0.3, 0.6, 0.5)
## Stairs: his steps get so much shorter on them, and a foot comes so much higher than the edge it goes over.
const STAIR_STRIDE: float = 0.62
const STAIR_LIFT: float = 0.1
## Standing or folding down, a foot finds the ground this fast (metres a second), and the hips come up again so fast.
const FEELS_FOR: float = 1.6
const HIPS_COME_UP: float = 1.2
## A leg is never pulled straighter than this.
const LEG_REACH: float = 0.985
const FOOT_APART: float = 0.1
const ANKLE: float = 0.088
## The middle of the shoulder somebody lies on, above the joint.
const SEAT_ABOVE: Vector3 = Vector3(-0.02, 0.15, -0.02)
## A throat in his left hand: this far from the wrist, along the fingers and out of the palm.
const THROAT_ALONG: float = 0.1
const THROAT_OUT: float = 0.045
## The hand round it: where the fingers and the thumb point (his left, up, away from him). The palm looks to his right.
## The hand with the lantern held up, from its shoulder.
const LIGHT_AT: Vector3 = Vector3(-0.2, 0.42, 0.42)
const GRIP_FINGERS: Vector3 = Vector3(0.1, 0.25, 1.0)
const GRIP_THUMB: Vector3 = Vector3(-0.45, 1.0, -0.2)

var speed: float = 0.0
## 0 upright, 1 folded as low as he goes.
var stoop: float = 0.0
## 0 on his feet, 1 on all fours.
var crawl: float = 0.0
## Down there he puts his head to the ground, on its side, to look in under something: the brim would hide his face.
var peer: float = 0.0
## 0 to 1: starved and bent, and something pulls at him now and then.
var gaunt: float = 0.0
## 0 to 1: the left arm lies over somebody on the shoulder.
var carry: float = 0.0
## 0 to 1: the hands are at `reach_at` (both, or only the left one).
var reach: float = 0.0
var reach_at: Vector3 = Vector3(0.0, 1.0, 0.6)
var one_hand: bool = false
## 0 to 1: the left hand is round a throat at `choke_at`; 1 open fingers; 1 pressed shut.
var choke: float = 0.0
var choke_at: Vector3 = Vector3(0.2, 2.0, 0.6)
var choke_open: float = 0.0
var choke_squeeze: float = 0.0
## 0 to 1: he holds the lantern up to whoever is in his left hand.
var show_light: float = 0.0
## 0 to 1: he stands as tall as he is, the left shoulder goes up with the arm.
var upright: float = 0.0
## 0 to 1: he sits on something that is as high as `HIPS_SIT`.
var sit: float = 0.0
## His back bent forward by so much more (radians), below 0 leaned back: at once, for a blow.
var bow: float = 0.0
## Where he looks, away from straight ahead (radians).
var look_yaw: float = 0.0
var look_pitch: float = 0.0
## 0 calm, 1 panting.
var effort: float = 0.0
## Where in the cycle he is, 0 to 1; the left foot comes down at 0, the right one at 0.5.
var phase: float = 0.0
## The height of the ground (world) under a point of the world: his feet stand on it, each for itself. Without it the
## ground is as high as the model's own.
var ground: Callable
## 0 on the level to 1 on stairs.
var steep: float = 0.0
## Where the sole of each foot is (world height), and how far the hips are let down for the lower one.
var sole: Array[float] = [NAN, NAN]
var sunk: float = 0.0

## After the last pose, in the skeleton's space: the hips, the shoulder, the hands, the head.
var hips_out: Vector3 = Vector3(0.0, 1.1, 0.0)
var seat_out: Vector3 = Vector3(0.15, 1.85, 0.0)
var hand_out: Array[Vector3] = [Vector3(0.42, 1.05, 0.02), Vector3(-0.42, 1.05, 0.02)]
var head_out: Vector3 = Vector3(0.0, 1.93, 0.0)
## The left arm's joint and wrist, and the throat its hand closes round.
var arm_out: Vector3 = Vector3(0.18, 1.68, 0.0)
var wrist_out: Vector3 = Vector3(0.42, 1.1, 0.02)
var throat_out: Vector3 = Vector3(0.42, 1.0, 0.1)

var _time: float = 0.0
## The height each foot left when it was lifted, and whether it is in the air.
var _left_at: Array[float] = [0.0, 0.0]
var _is_up: Array[bool] = [false, false]
## The ground of each foot against the model's (skeleton space).
var _raised: Array[float] = [0.0, 0.0]
## A twitch of the head and shoulders: how it is turned, how long it lasts, when the next one comes.
var _twitch: Vector3 = Vector3.ZERO
var _twitch_left: float = 0.0
var _twitch_in: float = 0.5
var _bones: Dictionary[StringName, int] = {}
var _rest: Array[Transform3D] = []
var _parents: PackedInt32Array = []
## For each bone: how it is turned away from its rest, and where its joint is.
var _turn: Array[Basis] = []
var _at: PackedVector3Array = []


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null:
		return
	if _rest.is_empty():
		_read(skeleton)
	_time += delta
	_advance(delta)
	_jerk(delta)
	_feel_the_ground(skeleton, delta)
	_pose(delta)
	for index: int in _rest.size():
		skeleton.set_bone_global_pose(index, Transform3D(_turn[index] * _rest[index].basis, _at[index]))


func _read(skeleton: Skeleton3D) -> void:
	for index: int in skeleton.get_bone_count():
		_bones[StringName(skeleton.get_bone_name(index))] = index
		_rest.append(skeleton.get_bone_global_rest(index))
		_parents.append(skeleton.get_bone_parent(index))
		_turn.append(Basis.IDENTITY)
		_at.append(_rest[index].origin)


## How much of the pose is a run.
func run_share() -> float:
	return smoothstep(RUN_FROM, RUN_FULL, speed)


func stride_length() -> float:
	var upright_one: float = minf(STRIDE_BASE + STRIDE_PER_SPEED * speed, STRIDE_MAX) * lerpf(1.0, 0.8, stoop) * lerpf(1.0, STAIR_STRIDE, steep)
	return lerpf(upright_one, 2.0 * CRAWL_STEP / CRAWL_SHARE, crawl)


## The share of a cycle a foot is on the ground: over a half he walks, under a half he flies between the steps.
func contact_share() -> float:
	var contact: float = lerpf(CONTACT_WALK, CONTACT_RUN, run_share()) * lerpf(1.0, 0.8, stoop) * lerpf(1.0, STAIR_STRIDE, steep)
	return clampf(contact / stride_length(), 0.2, 0.68)


func _advance(delta: float) -> void:
	if speed < 0.05:
		return
	var before: float = phase
	phase = fposmod(phase + speed * delta / stride_length(), 1.0)
	if phase < before:
		foot_down.emit(LEFT)
	elif before < 0.5 and phase >= 0.5:
		foot_down.emit(RIGHT)


## A foot that is down stays at the height it came down at, whatever the body does; one in the air goes to the height of the
## place it will come down on: up before the edge, down after it.
func _feel_the_ground(skeleton: Skeleton3D, delta: float) -> void:
	if not ground.is_valid():
		return
	var shown: Transform3D = RigMeasure.shown(skeleton)
	var share: float = contact_share()
	var half: float = stride_length() * share / 2.0
	var going: float = smoothstep(0.05, 0.7, speed)
	var scale_y: float = shown.basis.y.length()
	for side: int in 2:
		var out: float = 1.0 if side == LEFT else -1.0
		var part: float = fposmod(phase + (0.0 if side == LEFT else 0.5), 1.0)
		var is_up: bool = going > 0.5 and part >= share
		var ahead: float = lerpf(0.05 * out, half - part / share * 2.0 * half, going)
		if is_up:
			ahead = half + (1.0 - part) * stride_length()
		var there: float = float(ground.call(shown * Vector3(out * FOOT_APART, 0.0, ahead)))
		if is_nan(sole[side]) or absf(sole[side] - there) > 2.0:
			sole[side] = there
			_left_at[side] = there
		elif is_up:
			if not _is_up[side]:
				_left_at[side] = sole[side]
			var swing: float = (part - share) / (1.0 - share)
			var goes_up: bool = there > _left_at[side]
			var climb: float = smoothstep(0.0, 0.55, swing) if goes_up else smoothstep(0.35, 0.95, swing)
			var over: float = sin(PI * swing) * STAIR_LIFT * scale_y * clampf(absf(there - _left_at[side]) / 0.15, 0.0, 1.0)
			sole[side] = lerpf(_left_at[side], there, climb) + over
		elif _is_up[side]:
			sole[side] = there
		elif going < 0.5:
			sole[side] = move_toward(sole[side], there, FEELS_FOR * delta)
		_is_up[side] = is_up
		_raised[side] = (sole[side] - shown.origin.y) / scale_y * (1.0 - crawl) * (1.0 - sit)


## The hips go down until the lower foot is reached: at once down, slowly up again.
func _sink(delta: float, going: float, run: float, share: float) -> void:
	var most: float = 0.0
	for side: int in 2:
		if _is_up[side] or not ground.is_valid() or crawl > 0.5:
			continue
		var thigh: int = _bones[StringName("thigh." + SIDES[side])]
		_follow(thigh)
		var ankle: Vector3 = _ankle_goal(side, going, run, share)
		var foot: int = _bones[StringName("foot." + SIDES[side])]
		var shin: int = _bones[StringName("shin." + SIDES[side])]
		var reach: float = (_length(thigh, shin) + _length(shin, foot)) * LEG_REACH
		var flat: float = Vector2(ankle.x - _at[thigh].x, ankle.z - _at[thigh].z).length()
		most = maxf(most, _at[thigh].y - ankle.y - sqrt(maxf(reach * reach - flat * flat, 0.0)))
	sunk = maxf(most, move_toward(sunk, 0.0, HIPS_COME_UP * delta)) if ground.is_valid() else 0.0
	for bone: StringName in [&"hips", &"spine", &"chest", &"neck", &"head"] as Array[StringName]:
		_at[_bones[bone]].y -= sunk


## Starved, he does not move evenly: the head and the shoulders are thrown aside for a moment and are back at once.
func _jerk(delta: float) -> void:
	_twitch_left -= delta
	_twitch_in -= delta * gaunt
	if _twitch_in <= 0.0:
		_twitch_in = randf_range(0.25, 1.9)
		_twitch_left = randf_range(0.05, 0.13)
		_twitch = Vector3(randf_range(-JERKS.x, JERKS.x), randf_range(-JERKS.y, JERKS.y), randf_range(-JERKS.z, JERKS.z))
	elif _twitch_left <= 0.0:
		_twitch = Vector3.ZERO


# ---- the pose ------------------------------------------------------------------------------------------------

func _pose(delta: float) -> void:
	var going: float = smoothstep(0.05, 0.7, speed)
	var run: float = run_share()
	var share: float = contact_share()
	# The middle of the left foot's contact: the body is over that leg.
	var over_left: float = TAU * (phase - share / 2.0)
	var breath: float = sin(_time * lerpf(1.5, 4.6, effort))
	_turn[0] = Basis.IDENTITY
	_at[0] = _rest[0].origin
	_pose_trunk(going, run, over_left, breath)
	_sink(delta, going, run, share)
	for side: int in 2:
		_pose_leg(side, going, run, share)
	for side: int in 2:
		_pose_arm(side, going, run, breath)
	seat_out = _joint("upper_arm.L") + _turn[_bones[&"chest"]] * SEAT_ABOVE
	head_out = _joint("head")
	hips_out = _joint("hips")


func _pose_trunk(going: float, run: float, over_left: float, breath: float) -> void:
	var height: float = lerpf(HIPS_STAND, lerpf(HIPS_WALK, HIPS_RUN, run), going)
	# Walking he is highest over the planted leg, running he is lowest there.
	var bob: float = cos(2.0 * over_left) * lerpf(0.02, -0.055, run) * going
	height = lerpf(height, HIPS_FOLDED, stoop) + bob * lerpf(1.0, 0.5, stoop) + breath * 0.004
	var sway: float = cos(over_left) * lerpf(0.045, 0.02, run) * going + sin(_time * 0.55) * 0.02 * (1.0 - going)
	var step: float = cos(TAU * phase) * going
	var hip_turn: float = -step * lerpf(0.14, 0.2, run)
	var hip_drop: float = -cos(over_left) * lerpf(0.055, 0.04, run) * going
	var lean: float = lerpf(0.02, lerpf(0.05, 0.25, run), going) + stoop * 0.42 + gaunt * 0.1
	var on_feet: Vector3 = Vector3(sway * (1.0 - sit), lerpf(height, HIPS_SIT, sit), _rest[_bones[&"hips"]].origin.z - stoop * 0.16 - lean * 0.12 - sit * SITS_BACK)
	var on_knees: Vector3 = Vector3(sway * 0.6, HIPS_CRAWL + absf(step) * 0.015 + breath * 0.004, CRAWL_BACK)
	_set_hips(
		on_feet.lerp(on_knees, crawl),
		Basis(Vector3.UP, hip_turn) * Basis(Vector3.BACK, hip_drop) * Basis(Vector3.RIGHT, lerpf(lean, CRAWL_LEAN + PEER_LEAN * peer, crawl))
	)
	# He walks hunched; the shoulders turn against the hips.
	var hunch: float = (lerpf(0.1, 0.13, run) + effort * 0.05 + reach * 0.08 + gaunt * 0.13) * (1.0 - upright) - 0.05 * upright + bow * 0.5
	# On all fours the back is level and winds from side to side.
	var level: float = 1.0 - crawl
	var counter: float = step * lerpf(0.13, 0.2, run) + step * 0.14 * run
	_bend("spine", Basis(Vector3.UP, counter * 0.5) * Basis(Vector3.BACK, -hip_drop * 0.6 + step * 0.14 * crawl) * Basis(Vector3.RIGHT, (hunch + stoop * 0.42) * level + 0.05 * crawl))
	_bend("chest", Basis(Vector3.UP, counter * 0.6 - carry * 0.1) * Basis(Vector3.BACK, -hip_drop * 0.6 - carry * 0.07 + step * 0.14 * crawl + _twitch.z * 0.3) * Basis(Vector3.RIGHT, (hunch + stoop * 0.4) * level + breath * 0.025 * (1.0 + effort)))
	# The face stays where he goes, whatever the trunk does; a little to one side, as if he listened.
	var trunk: Basis = _turn[_bones[&"chest"]]
	var nose: float = 0.12 - look_pitch + _twitch.x + 0.8 * crawl * (1.0 - peer)
	nose = lerpf(nose, maxf(nose, CRAWL_NOSE), crawl * (1.0 - peer))
	var ahead: Basis = Basis(Vector3.UP, look_yaw + _twitch.y) * Basis(Vector3.RIGHT, nose)
	ahead *= Basis(Vector3.BACK, 0.09 + 0.12 * gaunt + 0.03 * sin(_time * 0.8) + _twitch.z + PEER_ROLL * peer)
	var neck: Basis = Basis(trunk.get_rotation_quaternion().slerp(ahead.get_rotation_quaternion(), 0.45))
	_set_turn("neck", neck)
	_set_turn("head", Basis(trunk.get_rotation_quaternion().slerp(ahead.get_rotation_quaternion(), 0.9)))


## `at` is his height, sway and depth; `turned` how the pelvis is turned.
func _set_hips(at: Vector3, turned: Basis) -> void:
	var index: int = _bones[&"hips"]
	_at[index] = at
	_turn[index] = turned


## Where a foot is in its cycle: on the ground it goes back under him at his own speed, then it swings through. Returns
## the ankle (x 0, height, ahead) and, as w, how the foot is tipped (toes down above 0).
func foot_path(part: float, share: float, run: float) -> Vector4:
	var half: float = stride_length() * share / 2.0
	if part < share:
		var along: float = part / share
		var heel: float = 1.0 - smoothstep(0.0, 0.2, along)
		var toe: float = smoothstep(0.55, 1.0, along)
		var lift: float = heel * 0.03 * (1.0 - run) + toe * lerpf(0.1, 0.12, run)
		return Vector4(0.0, ANKLE + lift, lerpf(half, -half, along) + toe * 0.05, -heel * lerpf(0.32, 0.1, run) + toe * lerpf(0.65, 0.85, run))
	var swing: float = (part - share) / (1.0 - share)
	# It leaves and meets the ground moving back with it.
	var drift: float = -stride_length() * (1.0 - share) * lerpf(0.35, 0.5, run)
	var ahead: float = Door.hermite(-half + 0.05, drift, half, drift * 0.6, swing)
	var high: float = sin(PI * pow(swing, lerpf(0.8, 0.72, run))) * lerpf(0.12, 0.42, run)
	var left_over: float = lerpf(0.1, 0.12, run) * (1.0 - smoothstep(0.0, 0.3, swing)) + 0.03 * (1.0 - run) * smoothstep(0.8, 1.0, swing)
	var tip: float = lerpf(lerpf(0.65, 1.0, run), -lerpf(0.32, 0.1, run), smoothstep(0.1, 0.85, swing))
	return Vector4(0.0, ANKLE + high + left_over, ahead, tip)


func _ankle_goal(side: int, going: float, run: float, share: float) -> Vector3:
	var out: float = 1.0 if side == LEFT else -1.0
	var path: Vector4 = foot_path(fposmod(phase + (0.0 if side == LEFT else 0.5), 1.0), share, run)
	var apart: float = lerpf(FOOT_APART + 0.05, lerpf(FOOT_APART, 0.07, run), going) + stoop * 0.09
	# Standing, one foot a little ahead.
	var stand: Vector3 = Vector3(out * apart, ANKLE, lerpf(0.05 * out, FEET_AHEAD, sit))
	return stand.lerp(Vector3(out * apart, path.y, path.z), going) + Vector3.UP * _raised[side]


func _pose_leg(side: int, going: float, run: float, share: float) -> void:
	var out: float = 1.0 if side == LEFT else -1.0
	var tag: String = SIDES[side]
	var thigh: int = _bones[StringName("thigh." + tag)]
	var foot: int = _bones[StringName("foot." + tag)]
	_follow(thigh)
	var path: Vector4 = foot_path(fposmod(phase + (0.0 if side == LEFT else 0.5), 1.0), share, run)
	var ankle: Vector3 = _ankle_goal(side, going, run, share)
	var knees_out: float = 0.12 + stoop * 0.35
	var knee: Vector3 = solve(_at[thigh], ankle, Vector3(out * knees_out, 0.0, 1.0), _length(thigh, _bones[StringName("shin." + tag)]), _length(_bones[StringName("shin." + tag)], foot))
	if crawl > 0.0:
		var low: Vector3 = _knee_on_ground(side, going)
		knee = knee.lerp(low, crawl)
		ankle = ankle.lerp(low + Vector3(-out * 0.12, 0.02, -0.48), crawl)
	_aim(thigh, _bones[StringName("shin." + tag)], knee)
	_aim(_bones[StringName("shin." + tag)], foot, ankle)
	_follow(foot)
	# On all fours the soles look back.
	_turn[foot] = Basis(Vector3.UP, out * 0.12) * Basis(Vector3.RIGHT, lerpf(path.w * going, 1.35, crawl))


## Along his way and over the ground of a knee or a hand at this part of its cycle (x along, y up).
static func creep(part: float) -> Vector2:
	if part < CRAWL_SHARE:
		return Vector2(lerpf(CRAWL_STEP, -CRAWL_STEP, part / CRAWL_SHARE), 0.0)
	var swing: float = (part - CRAWL_SHARE) / (1.0 - CRAWL_SHARE)
	return Vector2(lerpf(-CRAWL_STEP, CRAWL_STEP, smoothstep(0.0, 1.0, swing)), sin(PI * swing) * CRAWL_LIFT)


## The knee lies on the ground, as far out as the length of the thigh wants it.
func _knee_on_ground(side: int, going: float) -> Vector3:
	var out: float = 1.0 if side == LEFT else -1.0
	var hip: Vector3 = _at[_bones[StringName("thigh." + SIDES[side])]]
	var step: Vector2 = creep(fposmod(phase + (0.0 if side == LEFT else 0.5), 1.0)) * going
	var high: float = KNEE + step.y
	var thigh: float = _length(_bones[&"thigh.L"], _bones[&"shin.L"])
	var flat: float = sqrt(maxf(thigh * thigh - (hip.y - high) * (hip.y - high), 0.0))
	return Vector3(hip.x + out * sqrt(maxf(flat * flat - step.x * step.x, 0.0)), high, hip.z + step.x)


func _pose_arm(side: int, going: float, run: float, breath: float) -> void:
	var out: float = 1.0 if side == LEFT else -1.0
	var tag: String = SIDES[side]
	var shoulder: int = _bones[StringName("shoulder." + tag)]
	var upper: int = _bones[StringName("upper_arm." + tag)]
	var fore: int = _bones[StringName("forearm." + tag)]
	var hand: int = _bones[StringName("hand." + tag)]
	_follow(shoulder)
	_turn[shoulder] = Basis(Vector3.BACK, out * (0.05 + breath * 0.02 + (carry * 0.12 + upright * 0.3 if side == LEFT else 0.0))) * _turn[shoulder]
	_follow(upper)
	var chest: Basis = _turn[_bones[&"chest"]]
	# Against the leg of the same side, a moment late.
	var beat: float = -cos(TAU * (phase - 0.04) + (0.0 if side == LEFT else PI)) * going
	# Starved he throws them.
	beat = lerpf(beat, signf(beat) * sqrt(absf(beat)), gaunt * 0.6)
	var swing: float = beat * lerpf(0.36, 0.85, run) + lerpf(0.06, -0.05, run)
	var bend: float = lerpf(0.28, 1.35, run) + beat * lerpf(0.12, 0.35, run)
	var wide: float = lerpf(0.2, 0.3, run) + stoop * 0.12
	if side == RIGHT:
		# The lantern hand moves less and goes ahead of him.
		swing = swing * lerpf(0.45, 0.6, run) + 0.16 + stoop * 0.35
		bend = lerpf(0.5, 1.0, run) + stoop * 0.3
	# The arms hang from the trunk but feel the ground: under a ceiling they do not stick out behind him.
	var frame: Basis = Basis(chest.get_rotation_quaternion().slerp(Basis(Vector3.UP, chest.get_euler().y).get_rotation_quaternion(), 0.75))
	var upper_way: Vector3 = frame * Basis(Vector3.RIGHT, -swing) * Vector3(out * wide, -1.0, 0.0).normalized()
	var fore_way: Vector3 = frame * Basis(Vector3.RIGHT, -swing - bend) * Vector3(out * wide * 0.35, -1.0, 0.0).normalized()
	var elbow: Vector3 = _at[upper] + upper_way * _length(upper, fore)
	var wrist: Vector3 = elbow + fore_way * _length(fore, hand)
	if side == LEFT and carry > 0.0:
		# Over the knees of whoever lies on the shoulder.
		wrist = wrist.lerp(_at[upper] + chest * Vector3(-0.06, 0.02, 0.36), carry)
		elbow = elbow.lerp(_at[upper] + chest * Vector3(0.2, -0.22, 0.2), carry)
	if reach > 0.0 and (side == LEFT or not one_hand):
		wrist = wrist.lerp(reach_at + Vector3(out * 0.12, 0.0, 0.0), reach)
		elbow = elbow.lerp(_at[upper].lerp(reach_at, 0.5) + Vector3(out * 0.2, -0.15, 0.0), reach)
	if side == RIGHT and show_light > 0.0:
		wrist = wrist.lerp(_at[upper] + LIGHT_AT, show_light)
		elbow = elbow.lerp(_at[upper] + Vector3(-0.2, -0.25, 0.1), show_light)
	if crawl > 0.0:
		# Against the knee of the same side; the elbows stand out like a spider's.
		var step: Vector2 = creep(fposmod(phase + (0.5 if side == LEFT else 0.0), 1.0)) * going
		var palm: Vector3 = Vector3(_at[upper].x + out * 0.1, PALM + step.y, _at[upper].z + 0.12 + step.x)
		wrist = wrist.lerp(palm, crawl)
		elbow = elbow.lerp(_at[upper].lerp(palm, 0.5) + Vector3(out * 0.3, 0.2, -0.1), crawl)
	var throttles: bool = side == LEFT and choke > 0.0
	var grip: Basis = _grip_basis() if throttles else Basis.IDENTITY
	if throttles:
		wrist = wrist.lerp(choke_at - grip * _throat_in_hand(), choke)
		elbow = elbow.lerp(_at[upper].lerp(wrist, 0.5) + Vector3(0.22, -0.2, 0.0), choke)
	var joint: Vector3 = solve(_at[upper], wrist, elbow - (_at[upper] + wrist) / 2.0, _length(upper, fore), _length(fore, hand))
	_aim(upper, fore, joint)
	_aim(fore, hand, wrist)
	_follow(hand)
	# The wrist trails; big hands half open, the one with the lantern shut.
	_turn[hand] = Basis(_turn[fore].x.normalized(), -0.15 * beat) * _turn[fore]
	if throttles:
		_turn[hand] = Basis(_turn[hand].get_rotation_quaternion().slerp((grip * _hand_rest().transposed()).get_rotation_quaternion(), choke))
	if crawl > 0.0:
		var flat: Basis = _hand_axes(Vector3(-out * 0.2, -0.1, 1.0).normalized(), Vector3(-out, 0.0, 0.0))
		var rest: Basis = _hand_axes((_rest[_bones[StringName("fingers." + tag)]].origin - _rest[hand].origin).normalized(), Vector3.BACK)
		_turn[hand] = Basis(_turn[hand].get_rotation_quaternion().slerp((flat * rest.transposed()).get_rotation_quaternion(), crawl))
	var curl: float = 1.15 if side == RIGHT else lerpf(0.5, 0.9, maxf(maxf(reach, carry), run))
	curl = lerpf(curl, 0.35, crawl)
	if throttles:
		curl = lerpf(curl, lerpf(1.35 + 0.25 * choke_squeeze, 0.1, choke_open), choke)
	for finger: String in ["fingers.", "thumb."]:
		var index: int = _bones[StringName(finger + tag)]
		_follow(index)
		var axis: Vector3 = _turn[hand] * Vector3.BACK
		_turn[index] = Basis(axis.normalized(), -out * curl * (1.0 if finger == "fingers." else -0.35)) * _turn[hand]
	if side == LEFT:
		arm_out = _at[upper]
		wrist_out = _at[hand]
		throat_out = _at[hand] + _turn[hand] * _hand_rest() * _throat_in_hand()
	hand_out[side] = _at[hand].lerp(_at[_bones[StringName("fingers." + tag)]], 1.2)


## How far from the arm's joint a throat can be held.
func throat_reach() -> float:
	if _rest.is_empty():
		return 0.8
	return _length(_bones[&"upper_arm.L"], _bones[&"forearm.L"]) + _length(_bones[&"forearm.L"], _bones[&"hand.L"]) + THROAT_ALONG * 0.9


## A hand as three axes: x out of the palm, y along the fingers, z to the thumb. The left one at rest, and round a throat.
func _hand_rest() -> Basis:
	var along: Vector3 = (_rest[_bones[&"fingers.L"]].origin - _rest[_bones[&"hand.L"]].origin).normalized()
	return _hand_axes(along, Vector3.BACK)


func _grip_basis() -> Basis:
	var ahead: Vector3 = ((choke_at - _joint("upper_arm.L")) * Vector3(1.0, 0.0, 1.0)).normalized()
	var arm: Basis = Basis(Vector3.UP.cross(ahead), Vector3.UP, ahead)
	return _hand_axes((arm * GRIP_FINGERS).normalized(), arm * GRIP_THUMB)


static func _hand_axes(along: Vector3, to_thumb: Vector3) -> Basis:
	var palm: Vector3 = along.cross(to_thumb).normalized()
	return Basis(palm, along, palm.cross(along))


static func _throat_in_hand() -> Vector3:
	return Vector3(THROAT_OUT, THROAT_ALONG, 0.0)


# ---- bones -----------------------------------------------------------------------------------------------------

func _joint(bone: String) -> Vector3:
	return _at[_bones[StringName(bone)]]


func _length(from: int, to: int) -> float:
	return _rest[from].origin.distance_to(_rest[to].origin)


## The bone goes with its parent, not turned itself.
func _follow(index: int) -> void:
	var parent: int = _parents[index]
	_turn[index] = _turn[parent]
	_at[index] = _at[parent] + _turn[parent] * (_rest[index].origin - _rest[parent].origin)


func _bend(bone: String, by: Basis) -> void:
	var index: int = _bones[StringName(bone)]
	_follow(index)
	_turn[index] = _turn[index] * by


func _set_turn(bone: String, turned: Basis) -> void:
	var index: int = _bones[StringName(bone)]
	_follow(index)
	_turn[index] = turned


## Turns a bone, as little as it takes, so that its child lies at `goal`.
func _aim(index: int, child: int, goal: Vector3) -> void:
	_follow(index)
	var now: Vector3 = _turn[index] * (_rest[child].origin - _rest[index].origin)
	var wanted: Vector3 = goal - _at[index]
	if wanted.length() > 0.001:
		_turn[index] = Basis(Quaternion(now.normalized(), wanted.normalized())) * _turn[index]


## The middle joint of a limb from `root` to `goal`, bent towards `pole`. A goal out of reach straightens the limb.
static func solve(root: Vector3, goal: Vector3, pole: Vector3, first: float, second: float) -> Vector3:
	var line: Vector3 = goal - root
	var far: float = clampf(line.length(), absf(first - second) + 0.01, (first + second) * 0.998)
	var way: Vector3 = line.normalized() if line.length() > 0.001 else Vector3.DOWN
	var along: float = (first * first - second * second + far * far) / (2.0 * far)
	var off: float = sqrt(maxf(first * first - along * along, 0.0))
	var side: Vector3 = pole - way * pole.dot(way)
	side = side.normalized() if side.length() > 0.001 else Vector3.BACK
	return root + way * along + side * off
