class_name GaitPose
extends SkeletonModifier3D
## How people move on their own feet: the legs, the sway of the trunk and the swing of the arms are worked out from the
## ground really covered (GaitClock), so a planted shoe stays where it came down, forwards, backwards, aside and round on
## the spot, at any speed. The clip under it only breathes and moves the fingers. It runs before the feet are fitted to
## stairs (FootPlanter) and before the hands are put on things (InteractionPose). Everything is in the rig's canonical
## space (RigMeasure): forward -Z, right +X.

const LEFT: int = RigMeasure.LEFT
const RIGHT: int = RigMeasure.RIGHT
## How a person goes, by character (PlayerRegistry; the last one is Arman): the turn of the chest, the drop of the pelvis,
## the arms out (radians), steps a minute against everybody's.
const STYLES: Array[Vector4] = [
	Vector4(0.16, 0.07, 0.22, 0.98), Vector4(0.12, 0.05, 0.14, 1.03), Vector4(0.10, 0.06, 0.30, 0.95),
	Vector4(0.13, 0.05, 0.10, 1.05), Vector4(0.12, 0.06, 0.20, 1.0),
]
## A planted foot goes back under the body from so far ahead to so far behind (metres, scale 1): walk, run, sprint, crouch.
const FRONT: Vector4 = Vector4(0.36, 0.28, 0.30, 0.31)
const BACK: Vector4 = Vector4(0.46, 0.48, 0.60, 0.31)
const ASIDE_CONTACT: float = 0.68
const BACK_CONTACT: float = 0.85
## Down stairs a foot is picked up soon after the body has passed over it, or the leg would trail on the steps above.
const DOWN_TRAILS: float = 0.4
## No more than this share of the cycle on the ground: a slow walk makes small steps.
const MOST_CONTACT: float = 0.62
## Between these speeds the walk becomes a run, and the run a sprint (m/s).
const RUN_FROM: float = 2.0
const RUN_FULL: float = 2.9
const SPRINT_FROM: float = 3.9
const SPRINT_FULL: float = 5.0
## The knees are never quite straight: the hips are so much lower (walk, run, sprint) and dip so much with each step.
const HIPS_LOW: Vector3 = Vector3(0.02, 0.055, 0.085)
const BOB_WALK: float = 0.012
const BOB_RUN: float = 0.028
const SWAY_WALK: float = 0.028
const SWAY_RUN: float = 0.012
const REACH: float = 0.985
const MOST_SUNK: float = 0.24
## A swinging foot comes this much higher than its shoe needs (metres).
const LIFT: Vector4 = Vector4(0.035, 0.15, 0.24, 0.05)
## The shoe: the heel meets the ground with the toes up, and leaves it over the ball (radians; toes down above 0).
const HEEL_FIRST: Vector3 = Vector3(-0.30, -0.16, -0.06)
const TOE_OFF: Vector3 = Vector3(0.62, 0.78, 0.88)
## Where the shoe turns: the ball ahead of the ankle, the heel behind it (metres, scale 1).
const BALL: float = 0.12
const HEEL: float = 0.075
## The older model has no foot of its own, the shoe turns with the shin: it rolls over a point nearer to its tip.
const STIFF_BALL: float = 0.165
const STIFF_HEEL: float = 0.1
const FEET_APART: Vector2 = Vector2(0.085, 0.055)
## Going back or aside: past this angle from straight ahead the steps run backwards (radians), with a little give so that
## it does not flicker; the hips turn to the way no further than HIPS_TURN, this quickly (a share a second).
const BACKWARD: float = deg_to_rad(100.0)
const BACKWARD_GIVE: float = deg_to_rad(6.0)
const HIPS_TURN: float = deg_to_rad(50.0)
const TURN_RATE: float = 9.0
const PELVIS_TURN: Vector2 = Vector2(0.10, 0.16)
## The arms: the swing of the upper arm and the bend of the elbow (radians), walking, running, sprinting.
const ARM_SWING: Vector3 = Vector3(0.35, 0.5, 0.78)
const ELBOW: Vector3 = Vector3(0.28, 1.4, 1.7)
## Running the elbows are held back, and the hands half closed (radians).
const ARMS_BACK: float = 0.28
const HALF_FIST: float = 0.95
## From standing into the walk (a share a second).
const SET_OFF: float = 7.0
## Standing: the feet keep their place in the world. One is set round when the body has turned so far from it or is so far
## away (radians, metres), so high, in so many seconds; the other follows if it is off by more than the smaller numbers.
const LOOSE_TURN: float = deg_to_rad(40.0)
const LOOSE_AWAY: float = 0.17
const CLOSE_TURN: float = deg_to_rad(10.0)
const CLOSE_AWAY: float = 0.045
const SET_SECONDS: float = 0.22
const SET_HIGH: float = 0.06
## Off the ground longer than this it is a jump, not a kerb (seconds); then the knees come up and the arms go out.
const AIR_AFTER: float = 0.12
const KNEES_UP: float = 0.18
const AIR_RATE: float = 7.0
## A landing: the hips go down by so much for each m/s, at least and at most (metres), in one time and up in another.
const LAND_PER_SPEED: float = 0.045
const LAND_LEAST: float = 0.04
const LAND_MOST: float = 0.28
const LAND_DOWN: float = 0.07
const LAND_UP: float = 0.35
## Further from its feet than this the body was put somewhere else (metres).
const PUT_ELSEWHERE: float = 1.2
const FADE_RATE: float = 8.0
## Afraid (GaitClock.fear, from FEARFUL on) one goes bent, the knees soft, the elbows at the ribs and the hands before the
## chest: by how much of it at each level, and how quickly it comes (a share a second).
const FEAR_SHOWN: Array[float] = [0.0, 0.0, 0.65, 1.0]
const FEAR_RATE: float = 1.6
const FEAR_BENT: float = 0.17
const FEAR_LOW: float = 0.04

var rig: RigMeasure
var clock: GaitClock
var style: Vector4 = STYLES[1]
## On its own feet: not in a seat, not hiding, climbing, carried or lying. Fades by itself.
var on_foot: bool = false
## The arms swing with the steps (a clip may want them for itself).
var arms_go: bool = true
var weight: float = 0.0
## Which way the body goes, seen from its own front (radians, to the right above 0).
var way: float = 0.0
## The model is drawn so far from the body (world): the own body sits a little behind the eyes. The feet go with that.
var shift: Vector3 = Vector3.ZERO
## On hands and knees, and flat after a fall; how far the viewer's own eyes are ahead of the model (INF: seen by others).
var crawl: CrawlPose = CrawlPose.new()
var eyes_at: float = INF

## After the last pose: the ankles (canonical), whether each shoe stands on the ground, how far the hips are down (metres).
var ankle_out: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var is_planted: Array[bool] = [true, true]
var hips_down: float = 0.0

## 0 stands, 1 goes; how much of the going is backwards; the hips turned to the way; how much is a run, a sprint, a crouch.
var _go: float = 0.0
var _went: bool = false
var _back: float = 0.0
var _is_back: bool = false
var _hips_yaw: float = 0.0
var _run: float = 0.0
var _sprint: float = 0.0
var _crouch: float = 0.0
var _air: float = 0.0
var _fear: float = 0.0
## Standing: where each foot is (world, without `shift`), how it is turned, how high it was and how long it is on its way.
var _spot: Array[Vector3] = [Vector3.INF, Vector3.INF]
var _spot_yaw: Array[float] = [0.0, 0.0]
var _spot_high: Array[float] = [0.0, 0.0]
var _from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _from_yaw: Array[float] = [0.0, 0.0]
var _setting: Array[float] = [-1.0, -1.0]
## Both feet are to be put right once one of them was.
var _is_loose: bool = false
var _from_high: Array[float] = [0.0, 0.0]
var _toe: Array[int] = [-1, -1]
## How high the ankle is over the sole of a flat shoe (metres of this body).
var _ankle_high: float = -1.0


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or rig == null or not rig.valid or clock == null:
		return
	if weight <= 0.0 and on_foot:
		_forget()
	weight = move_toward(weight, 1.0 if on_foot else 0.0, delta * FADE_RATE)
	if weight <= 0.0:
		return
	if _ankle_high < 0.0:
		_toe = [skeleton.find_bone(&"toe.L"), skeleton.find_bone(&"toe.R")]
		_ankle_high = (skeleton.get_bone_global_rest(rig.shin[LEFT]) * rig.shin_vec[LEFT]).y
	_follow_the_clock(delta)
	_pose(skeleton, delta)


## Starts afresh, for a body that was put somewhere else.
func _forget() -> void:
	_spot = [Vector3.INF, Vector3.INF]
	_setting = [-1.0, -1.0]
	_go = 0.0
	_went = false
	_air = 0.0


func _follow_the_clock(delta: float) -> void:
	var speed: float = clock.speed
	_run = smoothstep(RUN_FROM, RUN_FULL, speed) * (1.0 - _crouch)
	_sprint = smoothstep(SPRINT_FROM, SPRINT_FULL, speed) * (1.0 - _crouch)
	_crouch = move_toward(_crouch, 1.0 if clock.crouched else 0.0, delta * 5.0)
	_air = move_toward(_air, 1.0 if clock.air_for > AIR_AFTER else 0.0, delta * AIR_RATE * (1.0 if clock.air_for > 0.0 else 2.5))
	_fear = move_toward(_fear, FEAR_SHOWN[clampi(clock.fear, 0, 3)], delta * FEAR_RATE)
	var limit: float = BACKWARD + (-BACKWARD_GIVE if _is_back else BACKWARD_GIVE)
	if clock.is_going:
		_is_back = absf(way) > limit
	_back = move_toward(_back, 1.0 if _is_back else 0.0, delta * TURN_RATE)
	var turned: float = wrapf(way + PI, -PI, PI) if _is_back else way
	var goal: float = clampf(turned, -HIPS_TURN, HIPS_TURN) if clock.is_going else 0.0
	_hips_yaw = lerpf(_hips_yaw, goal, 1.0 - exp(-TURN_RATE * delta))
	_go = move_toward(_go, 1.0, delta * SET_OFF) if clock.is_going else 0.0


# ---- the pose --------------------------------------------------------------------------------------------------------

func _pose(skeleton: Skeleton3D, delta: float) -> void:
	var going: float = smoothstep(0.0, 1.0, _go)
	var phase: float = clock.shown_phase()
	var share: float = contact_share()
	# What the clip has: the hips, the trunk and the head as they are turned, the ankles.
	var trunk_was: Basis = skeleton.get_bone_global_pose(rig.spine).basis
	var head_was: Basis = skeleton.get_bone_global_pose(rig.head).basis
	var hips_was: Transform3D = skeleton.get_bone_global_pose(rig.hips)
	var home: Array[Vector3] = [_ankle(skeleton, LEFT), _ankle(skeleton, RIGHT)]
	var foot_was: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]
	if rig.human:
		for side: int in 2:
			foot_was[side] = skeleton.get_bone_global_pose(rig.foot[side]).basis
	var to_world: Transform3D = RigMeasure.shown(skeleton) * Transform3D(rig.canon.inverse(), Vector3.ZERO)
	to_world.origin -= shift
	_pose_hips(skeleton, hips_was, going, phase, share)
	var goals: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var tips: Array[float] = [0.0, 0.0]
	var yaws: Array[float] = [0.0, 0.0]
	var bears: Array[float] = [1.0, 1.0]
	if not clock.is_going:
		_stand(to_world, home, delta)
	for side: int in 2:
		var place: Vector3 = _standing(to_world, side, home[side])
		yaws[side] = _yaw_of(to_world, _spot_yaw[side])
		var lifted: float = _spot_high[side]
		if going > 0.0:
			var walked: Array = _walking(side, phase, share)
			place = place.lerp(walked[0] as Vector3, going)
			yaws[side] = lerp_angle(yaws[side], _hips_yaw, going)
			tips[side] = float(walked[1]) * going
			lifted = lerpf(lifted, float(walked[2]), going)
			bears[side] = lerpf(1.0, float(walked[3]), going)
		is_planted[side] = bears[side] >= 1.0 and lifted < 0.005 and _air <= 0.0
		if _air > 0.0:
			var tucked: Vector3 = home[side] + Vector3(0.0, KNEES_UP * (1.0 if side == LEFT else 0.7), -0.10 if side == LEFT else 0.12) * rig.scale
			place = place.lerp(tucked, _air)
			tips[side] = lerpf(tips[side], 0.35, _air)
			bears[side] *= 1.0 - _air
		goals[side] = place
	if clock.is_going:
		_remember(to_world, goals, yaws, tips)
	_sink(skeleton, goals, yaws, tips, bears, going)
	for side: int in 2:
		_pose_leg(skeleton, side, goals[side], yaws[side], tips[side], foot_was[side], going)
	_pose_trunk(skeleton, trunk_was, head_was, going, phase, share)
	for side: int in 2:
		_pose_arm(skeleton, side, going, phase)
	var low: float = smoothstep(0.0, 1.0, maxf(clock.crawl, clock.flat)) * weight
	if low <= 0.0 and crawl.arms != null:
		crawl.arms.own_shoulder = InteractionPose.OWN_SHOULDER
	if low > 0.0:
		crawl.rig = rig
		crawl.apply(skeleton, low, smoothstep(0.0, 1.0, clock.flat), phase, going, way, eyes_at)
		is_planted = [false, false]
		if not rig.human:
			# The shoes of a shin that lies on the ground point down.
			for side: int in 2:
				_turn_stiff_shoe(skeleton, side, 0.0, low)


func _pose_hips(skeleton: Skeleton3D, was: Transform3D, going: float, phase: float, share: float) -> void:
	# The middle of the left foot's time on the ground: the body is over that leg.
	var over_left: float = TAU * (phase - share / 2.0)
	var low: float = lerpf(lerpf(HIPS_LOW.x, HIPS_LOW.y, _run), HIPS_LOW.z, _sprint) * (1.0 - _crouch)
	# Walking it is highest over the planted leg, running it is lowest there.
	var bob: float = cos(2.0 * over_left) * lerpf(BOB_WALK, -BOB_RUN, _run)
	var sway: float = -cos(over_left) * lerpf(SWAY_WALK, SWAY_RUN, _run)
	var facing: float = cos(way)
	var turn: float = -cos(TAU * phase) * lerpf(PELVIS_TURN.x, PELVIS_TURN.y, _run) * facing
	var drop: float = -cos(over_left) * style.y * lerpf(1.0, 0.7, _run)
	var bent: float = landing() + FEAR_LOW * _fear * (1.0 - _crouch)
	hips_down = low * going + bent + _air * -0.02
	var off: Vector3 = Vector3(sway, bob - low, 0.0) * going - Vector3(0.0, bent, 0.0)
	var turned: Basis = Basis(Vector3.UP, (_hips_yaw + turn * going)) * Basis(Vector3.BACK, drop * going)
	var pose: Transform3D = was
	pose.origin += rig.to_skeleton(off * rig.scale) * weight
	pose.basis = _share(rig.basis_to_skeleton(turned), weight) * was.basis
	skeleton.set_bone_global_pose(rig.hips, pose)


## How far the hips are down after a landing now (metres).
func landing() -> float:
	var since: float = clock.landed_for
	if since > LAND_DOWN + LAND_UP:
		return 0.0
	var most: float = clampf(clock.landed_at * LAND_PER_SPEED, LAND_LEAST, LAND_MOST)
	return most * (since / LAND_DOWN if since < LAND_DOWN else 1.0 - smoothstep(0.0, LAND_UP, since - LAND_DOWN))


## A leg that would not reach the ground it stands on lets the hips down.
func _sink(skeleton: Skeleton3D, goals: Array[Vector3], yaws: Array[float], tips: Array[float], bears: Array[float], going: float) -> void:
	var sunk: float = 0.0
	for side: int in 2:
		if bears[side] <= 0.0:
			continue
		var joint: Vector3 = rig.to_canon(skeleton.get_bone_global_pose(rig.thigh[side]).origin)
		var ankle: Vector3 = goals[side] + _tipped(tips[side], yaws[side])
		if not rig.human:
			ankle = _stiff_shoe(side, joint + Vector3.DOWN * sunk, goals[side], yaws[side], going)
		var flat: float = Vector2(joint.x - ankle.x, joint.z - ankle.z).length()
		var reach: float = rig.leg_length(side) * REACH
		var most: float = sqrt(maxf(reach * reach - flat * flat, 0.0))
		sunk = maxf(sunk, (joint.y - ankle.y - most) * smoothstep(0.0, 1.0, bears[side]))
	sunk = clampf(sunk, 0.0, MOST_SUNK * rig.scale) * weight
	if sunk <= 0.0:
		return
	hips_down += sunk
	var pose: Transform3D = skeleton.get_bone_global_pose(rig.hips)
	pose.origin += rig.to_skeleton(Vector3.DOWN * sunk)
	skeleton.set_bone_global_pose(rig.hips, pose)


func _pose_leg(skeleton: Skeleton3D, side: int, goal: Vector3, yaw: float, tip: float, was: Basis, going: float) -> void:
	var ankle: Vector3 = goal + _tipped(tip, yaw)
	if not rig.human:
		var joint: Vector3 = rig.to_canon(skeleton.get_bone_global_pose(rig.thigh[side]).origin)
		ankle = _stiff_shoe(side, joint, goal, yaw, going)
	ankle_out[side] = ankle
	InteractionPose.solve_limb(
		skeleton, rig.thigh[side], rig.shin[side], rig.thigh_vec[side], rig.shin_vec[side],
		rig.to_skeleton(ankle), rig.to_skeleton(_knee_way(side, yaw)), weight
	)
	if not rig.human:
		_turn_stiff_shoe(skeleton, side, yaw, 0.0)
		return
	var rest: Basis = skeleton.get_bone_global_rest(rig.foot[side]).basis
	var turned: Basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -tip)
	# Standing the shoe is as the clip has it, going it is flat.
	var under: Basis = Basis(was.get_rotation_quaternion().slerp(rest.get_rotation_quaternion(), going))
	var pose: Transform3D = skeleton.get_bone_global_pose(rig.foot[side])
	pose.basis = Basis(pose.basis.get_rotation_quaternion().slerp((rig.basis_to_skeleton(turned) * under).get_rotation_quaternion(), weight))
	skeleton.set_bone_global_pose(rig.foot[side], pose)
	if _toe[side] >= 0 and tip > 0.0:
		# The toes stay on the ground while the heel leaves it.
		var toes: Transform3D = skeleton.get_bone_global_pose(_toe[side])
		toes.basis = _share(rig.basis_to_skeleton(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tip) * Basis(Vector3.UP, -yaw)), weight * 0.9) * toes.basis
		skeleton.set_bone_global_pose(_toe[side], toes)


## Knees bend the way the shoe points, a little out.
func _knee_way(side: int, yaw: float) -> Vector3:
	return (Basis(Vector3.UP, yaw) * Vector3(0.12 if side == RIGHT else -0.12, 0.0, -1.0)).normalized()


## The older model's shoe is one piece with its shin: the shin says how it is tipped, and the ankle is where such a shoe
## rolls over its ball or its heel without leaving the spot it stands on.
func _stiff_shoe(side: int, joint: Vector3, goal: Vector3, yaw: float, going: float) -> Vector3:
	var ankle: Vector3 = goal
	var high: float = maxf(goal.y - _ankle_high, 0.0)
	var rolls: float = maxf(going, _crouch)
	var ahead: Vector3 = Basis(Vector3.UP, yaw) * Vector3.FORWARD
	for _again: int in 5:
		var solution: TwoBoneIk.Solution = TwoBoneIk.solve(joint, ankle, rig.thigh_vec[side].length(), rig.shin_vec[side].length(), _knee_way(side, yaw))
		var shoe: Basis = _stiff_basis(solution.joint - solution.end, ahead)
		var ball: Vector3 = shoe * Vector3(0.0, -_ankle_high, -STIFF_BALL * rig.scale)
		var heel: Vector3 = shoe * Vector3(0.0, -_ankle_high, STIFF_HEEL * rig.scale)
		# The lower end is the one it stands on.
		var from_flat: Vector3 = ahead * STIFF_BALL * rig.scale - ball if ball.y < heel.y else -ahead * STIFF_HEEL * rig.scale - heel
		from_flat.y -= _ankle_high
		# In the air it hangs as it is; near the ground its lowest edge must not go into it.
		from_flat.y = maxf(from_flat.y - high, 0.0)
		ankle = ankle.lerp(goal + from_flat * Vector3(rolls, 1.0, rolls), 0.8)
	return ankle


## A shoe on a shin that points up along `shin` (canonical), its toes as nearly `ahead` as that leaves them.
static func _stiff_basis(shin: Vector3, ahead: Vector3) -> Basis:
	var up: Vector3 = shin.normalized()
	var back: Vector3 = -(ahead - up * ahead.dot(up)).normalized()
	return Basis(up.cross(back), up, back)


func _turn_stiff_shoe(skeleton: Skeleton3D, side: int, yaw: float, down: float) -> void:
	var pose: Transform3D = skeleton.get_bone_global_pose(rig.shin[side])
	var shin: Vector3 = rig.to_canon(pose.origin - pose * rig.shin_vec[side])
	var toes: Vector3 = (Basis(Vector3.UP, yaw) * Vector3.FORWARD).lerp(Vector3.DOWN, down)
	var wanted: Basis = rig.basis_to_skeleton(_stiff_basis(shin, toes)) * skeleton.get_bone_global_rest(rig.shin[side]).basis
	pose.basis = Basis(pose.basis.get_rotation_quaternion().slerp(wanted.get_rotation_quaternion(), weight))
	skeleton.set_bone_global_pose(rig.shin[side], pose)


## How far the ankle is from its place over a flat shoe when the shoe is tipped over its ball (above 0) or its heel.
func _tipped(tip: float, yaw: float) -> Vector3:
	if is_zero_approx(tip) or not rig.human:
		return Vector3.ZERO
	return _roll(tip, BALL * rig.scale, HEEL * rig.scale, _ankle_high, Basis(Vector3.UP, yaw) * Vector3.FORWARD)


static func _roll(tip: float, ball: float, heel: float, high: float, ahead: Vector3) -> Vector3:
	var c: float = cos(tip)
	var s: float = sin(absf(tip))
	if tip >= 0.0:
		return ahead * (ball - ball * c + high * s) + Vector3.UP * (ball * s + high * c - high)
	return ahead * (heel * c - heel - high * s) + Vector3.UP * (heel * s + high * c - high)


# ---- going -----------------------------------------------------------------------------------------------------------

## How far a planted foot goes under the body: ahead (x) and behind (y), metres of this body.
func contact() -> Vector2:
	var front: float = lerpf(lerpf(lerpf(FRONT.x, FRONT.y, _run), FRONT.z, _sprint), FRONT.w, _crouch)
	var back: float = lerpf(lerpf(lerpf(BACK.x, BACK.y, _run), BACK.z, _sprint), BACK.w, _crouch)
	back *= lerpf(1.0, DOWN_TRAILS, clock.steepness() if clock.slope < 0.0 else 0.0)
	var most: float = MOST_CONTACT * clock.stride()
	# Aside and back nobody reaches as far as ahead.
	var whole: Vector2 = Vector2(front, back) * rig.scale * lerpf(1.0, ASIDE_CONTACT, absf(sin(way))) * lerpf(1.0, BACK_CONTACT, _back)
	return whole * minf(1.0, most / (whole.x + whole.y))


## The share of a cycle a foot is on the ground: over a half the body walks, under a half it flies between the steps.
func contact_share() -> float:
	var ground: Vector2 = contact()
	return clampf((ground.x + ground.y) / maxf(clock.stride(), 0.01), 0.15, MOST_CONTACT)


## A walking foot now: where its ankle is over a flat shoe (canonical), how the shoe is tipped, how high it is over the
## ground, how much of the body it bears.
func _walking(side: int, phase: float, share: float) -> Array:
	var out: float = 1.0 if side == RIGHT else -1.0
	var part: float = fposmod(phase + (0.5 if side == RIGHT else 0.0), 1.0)
	var ground: Vector2 = contact()
	var ahead: Vector3 = path(part, share, ground)
	if _back > 0.0:
		# The same step seen from its end: the toes come down first, behind, and the heel leaves last, ahead.
		var turned: Vector3 = path(fposmod(share - part, 1.0), share, Vector2(ground.y, ground.x))
		ahead = ahead.lerp(Vector3(-turned.x, turned.y, turned.z), _back)
	var along: Vector3 = Vector3(sin(way), 0.0, -cos(way))
	var aside: Vector3 = Basis(Vector3.UP, _hips_yaw) * Vector3.RIGHT * out * lerpf(FEET_APART.x, FEET_APART.y, _run) * rig.scale
	if _crouch > 0.0:
		aside *= 1.0 + 0.5 * _crouch
	var bears: float = 1.0
	if part > share:
		var swing: float = (part - share) / (1.0 - share)
		bears = maxf(1.0 - swing * 5.0, swing * 5.0 - 4.0)
	var place: Vector3 = along * ahead.x + aside + Vector3.UP * (_ankle_high + ahead.y)
	var rolls: float = lerpf(0.55, 1.0, absf(cos(way - _hips_yaw))) * lerpf(1.0, 0.6, _crouch)
	return [place, ahead.z * rolls, ahead.y, maxf(bears, 0.0)]


## The way of a foot through its cycle: ahead of the body (x), over the ground (y), and how the shoe is tipped (z). On the
## ground it goes back under the body at the body's own speed, then it swings through.
func path(part: float, share: float, ground: Vector2) -> Vector3:
	var heel: float = lerpf(lerpf(HEEL_FIRST.x, HEEL_FIRST.y, _run), HEEL_FIRST.z, _sprint)
	var toe: float = lerpf(lerpf(TOE_OFF.x, TOE_OFF.y, _run), TOE_OFF.z, _sprint)
	if part <= share:
		var done: float = part / share
		var tip: float = heel * (1.0 - smoothstep(0.0, 0.2, done)) + toe * smoothstep(0.55, 1.0, done)
		return Vector3(lerpf(ground.x, -ground.y, done), 0.0, tip)
	var swing: float = (part - share) / (1.0 - share)
	# It leaves and meets the ground moving back with it.
	var drift: float = -clock.stride() * (1.0 - share) * lerpf(0.3, 0.45, _run)
	var ahead: float = Door.hermite(-ground.y, drift, ground.x, drift * 0.6, swing)
	var high: float = lerpf(lerpf(lerpf(LIFT.x, LIFT.y, _run), LIFT.z, _sprint), LIFT.w, _crouch) * rig.scale
	var lift: float = sin(PI * pow(swing, lerpf(0.85, 0.72, _run))) * high
	var tipped: float = lerpf(toe + 0.3 * _run * sin(PI * minf(swing * 2.5, 1.0)), heel, smoothstep(0.1, 0.85, swing))
	return Vector3(ahead, lift, tipped)


# ---- standing --------------------------------------------------------------------------------------------------------

## While it goes: where the feet are now is where they stay if the body stops.
func _remember(to_world: Transform3D, goals: Array[Vector3], yaws: Array[float], tips: Array[float]) -> void:
	_went = true
	for side: int in 2:
		var at: Vector3 = to_world * goals[side]
		_spot[side] = at
		_spot_yaw[side] = _world_yaw(to_world, yaws[side])
		_spot_high[side] = maxf(goals[side].y - _ankle_high, 0.0) + maxf(_tipped(tips[side], 0.0).y, 0.0) * 0.5
		_setting[side] = -1.0


## The feet stand where they came down; one after the other is set right when the body has turned or gone away from them.
func _stand(to_world: Transform3D, home: Array[Vector3], delta: float) -> void:
	if not _spot[LEFT].is_finite() or _air > 0.5 or _spot[LEFT].distance_to(to_world * home[LEFT]) > PUT_ELSEWHERE:
		for side: int in 2:
			_put(to_world, side, home[side])
		_went = false
		return
	if _went:
		# It has just stopped: the foot in the air comes down first, then the other one closes up.
		_went = false
		_is_loose = true
		var first: int = LEFT if _spot_high[LEFT] >= _spot_high[RIGHT] else RIGHT
		_set_off(first)
	var is_busy: bool = _setting[LEFT] >= 0.0 or _setting[RIGHT] >= 0.0
	for side: int in 2:
		if _setting[side] < 0.0:
			continue
		_setting[side] += delta / SET_SECONDS
		var done: float = minf(_setting[side], 1.0)
		var goal: Vector3 = to_world * home[side]
		var eased: float = smoothstep(0.0, 1.0, done)
		_spot[side] = _from[side].lerp(goal, eased)
		_spot_yaw[side] = lerp_angle(_from_yaw[side], _world_yaw(to_world, 0.0), eased)
		_spot_high[side] = _from_high[side] * (1.0 - eased) + sin(PI * done) * SET_HIGH * rig.scale
		if done >= 1.0:
			_setting[side] = -1.0
			_spot_high[side] = 0.0
			clock.scuff(side)
	if is_busy:
		return
	var turn: float = CLOSE_TURN if _is_loose else LOOSE_TURN
	var away: float = CLOSE_AWAY if _is_loose else LOOSE_AWAY
	var worst: int = -1
	var most: float = 1.0
	for side: int in 2:
		var off: Vector3 = _spot[side] - to_world * home[side]
		var by_turn: float = absf(angle_difference(_spot_yaw[side], _world_yaw(to_world, 0.0))) / turn
		var by_way: float = Vector2(off.x, off.z).length() / (away * rig.scale)
		var is_off: float = maxf(by_turn, by_way)
		if is_off > most:
			most = is_off
			worst = side
	_is_loose = worst >= 0
	if worst >= 0:
		_set_off(worst)


func _set_off(side: int) -> void:
	_setting[side] = 0.0
	_from[side] = _spot[side]
	_from_yaw[side] = _spot_yaw[side]
	_from_high[side] = _spot_high[side]


func _put(to_world: Transform3D, side: int, home: Vector3) -> void:
	_spot[side] = to_world * home
	_spot_yaw[side] = _world_yaw(to_world, 0.0)
	_spot_high[side] = 0.0
	_setting[side] = -1.0


## Where a standing foot's ankle is, canonical.
func _standing(to_world: Transform3D, side: int, home: Vector3) -> Vector3:
	if not _spot[side].is_finite():
		return home
	var here: Vector3 = to_world.affine_inverse() * _spot[side]
	return Vector3(here.x, home.y + _spot_high[side], here.z)


func _world_yaw(to_world: Transform3D, yaw: float) -> float:
	var ahead: Vector3 = to_world.basis * (Basis(Vector3.UP, yaw) * Vector3.FORWARD)
	return atan2(-ahead.x, -ahead.z)


func _yaw_of(to_world: Transform3D, world_yaw: float) -> float:
	return angle_difference(_world_yaw(to_world, 0.0), world_yaw)


# ---- the trunk and the arms ------------------------------------------------------------------------------------------

## The chest stays with the look while the hips go with the way, and turns against the step; the head keeps still.
func _pose_trunk(skeleton: Skeleton3D, was: Basis, head_was: Basis, going: float, phase: float, share: float) -> void:
	var over_left: float = TAU * (phase - share / 2.0)
	var counter: float = cos(TAU * phase) * style.x * lerpf(0.8, 1.2, _run) * cos(way) * going
	var level: float = cos(over_left) * style.y * 0.35 * going
	var bent: float = -landing() * 1.1 - _air * 0.12 - FEAR_BENT * _fear
	var turned: Basis = Basis(Vector3.UP, counter) * Basis(Vector3.BACK, level) * Basis(Vector3.RIGHT, bent)
	var spine: Transform3D = skeleton.get_bone_global_pose(rig.spine)
	spine.basis = Basis(spine.basis.get_rotation_quaternion().slerp((rig.basis_to_skeleton(turned) * was).get_rotation_quaternion(), weight))
	skeleton.set_bone_global_pose(rig.spine, spine)
	var head: Transform3D = skeleton.get_bone_global_pose(rig.head)
	head.basis = Basis(head.basis.get_rotation_quaternion().slerp((rig.basis_to_skeleton(Basis(Vector3.RIGHT, bent * 0.4)) * head_was).get_rotation_quaternion(), weight))
	skeleton.set_bone_global_pose(rig.head, head)


func _pose_arm(skeleton: Skeleton3D, side: int, going: float, phase: float) -> void:
	var out: float = 1.0 if side == RIGHT else -1.0
	# The shared rig has a clip for a frightened stand; the older one gets the arms from here.
	var share: float = maxf(maxf(going * (1.0 - 0.45 * _crouch), _air), 0.0 if rig.human else _fear * 0.9) * weight
	if crawl.arms != null and crawl.arms.hands != null:
		# An arm that holds something is not swung: the hand would keep its place and the sleeve turn round it at each step.
		share *= 1.0 - clampf(crawl.arms.hands.weight[side], 0.0, 1.0)
	if share <= 0.0 or not arms_go:
		return
	var facing: float = cos(way)
	# Against the leg of the same side, a moment late.
	var beat: float = -cos(TAU * (phase - 0.04) + (0.0 if side == LEFT else PI)) * (signf(facing) * maxf(absf(facing), 0.35))
	var swing: float = beat * lerpf(lerpf(ARM_SWING.x, ARM_SWING.y, _run), ARM_SWING.z, _sprint) - ARMS_BACK * _run
	var bend: float = lerpf(lerpf(ELBOW.x, ELBOW.y, _run), ELBOW.z, _sprint) + beat * lerpf(0.12, 0.3, _run)
	var wide: float = lerpf(style.z, -0.04, _fear)
	swing = lerpf(swing, 0.12 + swing * 0.4 * going, _fear)
	bend = lerpf(bend, maxf(bend, 1.95), _fear)
	if _air > 0.0:
		swing = lerpf(swing, 0.35 - 0.2 * out, _air)
		bend = lerpf(bend, 0.7, _air)
		wide = lerpf(wide, 0.75, _air)
	var chest: Basis = _chest_turn(skeleton)
	var upper_way: Vector3 = chest * (Basis(Vector3.RIGHT, swing) * Vector3(out * wide, -1.0, 0.0).normalized())
	var fore_way: Vector3 = chest * (Basis(Vector3.RIGHT, swing + bend) * Vector3(out * wide * 0.15 - out * maxf(0.18 * _run, 0.5 * _fear), -1.0, 0.0).normalized())
	_aim(skeleton, rig.upper_arm[side], rig.upper_arm_vec[side], upper_way, share)
	_aim(skeleton, rig.forearm[side], rig.forearm_vec[side], fore_way, share)
	if rig.digits[side] != null:
		rig.digits[side].close(skeleton, HALF_FIST * maxf(_run, _fear) * share)


## How the chest is turned from its rest, round the upright only.
func _chest_turn(skeleton: Skeleton3D) -> Basis:
	var turned: Basis = skeleton.get_bone_global_pose(rig.torso).basis * rig.torso_rest.basis.inverse()
	var ahead: Vector3 = rig.canon * (turned * (rig.canon.inverse() * Vector3.FORWARD))
	return Basis(Vector3.UP, atan2(-ahead.x, -ahead.z))


## Turns a bone by the shortest way so that its segment points along `to` (canonical), a share of the way.
func _aim(skeleton: Skeleton3D, bone: int, segment: Vector3, to: Vector3, share: float) -> void:
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	var have: Vector3 = (pose.basis * segment).normalized()
	var wanted: Vector3 = rig.to_skeleton(to).normalized()
	if have.dot(wanted) < -0.999:
		return
	pose.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(have, wanted), share)) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)


static func _share(turned: Basis, share: float) -> Basis:
	return Basis(Quaternion.IDENTITY.slerp(turned.get_rotation_quaternion(), share)) if share < 1.0 else turned


func _ankle(skeleton: Skeleton3D, side: int) -> Vector3:
	return rig.to_canon(skeleton.get_bone_global_pose(rig.shin[side]) * rig.shin_vec[side])
