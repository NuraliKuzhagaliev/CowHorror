class_name TreeTaking
extends Node3D
## How the friend is lost behind the lone tree (chapter 1, the owner's request of 2026-12-19). Out of a thicket full of
## mist, a stone's throw to the side of the tree, comes a flesh limb like the cow's own, as long as that distance. It
## creeps up behind him, tears an arm off him (that stays there, with the blood), and when he runs to the others it has
## him by the leg and drags him across their view into the mist, screaming for help until he is in it.
##
## The host says `begin`, and every peer plays the same seconds from the same numbers (nothing else is sent). Nobody can
## stop it: it is faster than any player. The camera is never taken from anyone; the friend's camcorder lamp, the cold
## light in the mist and his voice are what makes people look. `TreeTakingStage` builds what is seen and leaves the traces.

signal finished

## The clock of the scene (seconds).
const CREEP_FROM: float = 0.5
const NOTICE_AT: float = 4.6
const REAR_AT: float = 5.4
const LASH_AT: float = 6.3
const HIT_AT: float = 6.45
const RUN_AT: float = 7.2
const GRAB_AT: float = 8.8
const FALL_SECONDS: float = 0.45
const TUG_AT: float = 9.5
const DRAG_AT: float = 10.7
## He is pulled off at a speed nobody runs or rides, after a start just long enough to be seen.
const DRAG_SPEED: float = 19.0
const DRAG_GAIN: float = 14.0
const TUG_LENGTH: float = 0.7
## After he is in the mist: it closes, and then it is quiet.
const QUIET_SECONDS: float = 1.6

## The limb stops this far behind him before it rears up, and how much of it leaves the ground.
const BEHIND: float = 2.6
const LIFT: float = 3.2
const GROUND_STEP: float = 0.5
## Lying, his middle is this high over the ground, and the held ankle this high.
const LIE_HEIGHT: float = 0.14
const ANKLE_HEIGHT: float = 0.3
const COIL_RADIUS: float = 0.13
const COIL_TURNS: float = 1.35
const COIL_ALONG: float = 0.5

var is_running: bool = false
var is_done: bool = false
var clock: float = 0.0
## When he is inside the mist, and when the scene is over.
var swallowed_at: float = 0.0
var total: float = 0.0

var friend: RoadFriend
## Where the limb comes out, and where he stands when it comes (world, on the ground).
var mouth: Vector3
var spot: Vector3
## His few steps towards the others.
var run_way: PackedVector3Array = []
## The trunk: the camcorder never falls so that it stands in the picture.
var trunk: Vector3 = Vector3.INF
var stage: TreeTakingStage

var _tentacle: FleshTentacle
var _pose: TakenPose
var _drag_way: PackedVector3Array = []
var _drag_length: float = 0.0
var _said: Dictionary[StringName, bool] = {}
var _stand: Transform3D
## Host: those who came in the middle of it. They get what is left of it when it is over.
var _late: Array[int] = []


static func create(level: Node3D, of_friend: RoadFriend, out_of: Vector3, at: Vector3, to_the_others: PackedVector3Array, tree: Vector3 = Vector3.INF) -> TreeTaking:
	var made: TreeTaking = TreeTaking.new()
	made.name = "TreeTaking"
	made.friend = of_friend
	made.mouth = out_of
	made.spot = at
	made.run_way = to_the_others
	made.trunk = tree
	level.add_child(made)
	return made


## Everything heavy is made with the level, while the screen is still black: the scene itself loads nothing.
func _ready() -> void:
	_drag_way = [run_way[run_way.size() - 1], mouth]
	_drag_length = PathWalker.length(_drag_way)
	_tentacle = FleshTentacle.create(_drag_length + 9.0)
	add_child(_tentacle)
	FigureLight.mark(_tentacle)
	var skeleton: Skeleton3D = friend.body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_pose = TakenPose.new()
	_pose.name = "TakenPose"
	_pose.active = false
	skeleton.add_child(_pose)
	_pose.setup(skeleton, true)
	stage = TreeTakingStage.create(self, _pose)
	# He speeds up evenly from a standstill to DRAG_SPEED and then goes at that.
	var ramp: float = DRAG_SPEED / DRAG_GAIN
	swallowed_at = DRAG_AT + ramp + maxf(_drag_length - TUG_LENGTH - 0.5 * DRAG_SPEED * ramp, 0.0) / DRAG_SPEED
	total = swallowed_at + QUIET_SECONDS
	set_process(false)


# ---- the host -------------------------------------------------------------------------------------------------------

func begin() -> void:
	if multiplayer.is_server() and not is_running and not is_done:
		_apply_begin.rpc()


## The friend's camcorder lamp: on from the moment he walks off into the dark, off when the camcorder is picked up.
func set_lamp(on: bool) -> void:
	_apply_lamp.rpc(on)


## He calls the others over, in his own voice.
func call_out() -> void:
	_apply_call.rpc()


## Gone already, he answers those who shout after him, from out in the thorns.
func answer_from(at: Vector3, line: String) -> void:
	_apply_answer.rpc(at, line)


@rpc("authority", "call_local", "reliable")
func _apply_answer(at: Vector3, line: String) -> void:
	if at.is_finite():
		stage.shout_from(at, line)


## A checkpoint after the scene: only what is left of it.
func skip_to_end() -> void:
	_apply_done.rpc()


func send_state(peer_id: int) -> void:
	if is_done:
		_apply_done.rpc_id(peer_id)
	elif is_running:
		_late.append(peer_id)
	_apply_lamp.rpc_id(peer_id, stage.lamp_on)


@rpc("authority", "call_local", "reliable")
func _apply_lamp(on: bool) -> void:
	stage.set_lamp(on)


@rpc("authority", "call_local", "reliable")
func _apply_call() -> void:
	stage.shout("arman_take_call", 5.0)


@rpc("authority", "call_local", "reliable")
func _apply_begin() -> void:
	if is_running or is_done:
		return
	stage.measure_ground()
	is_running = true
	clock = 0.0
	_stand = friend.global_transform
	friend.give_to_scene()
	stage.set_lamp(true)
	stage.play(AiSfx.file("corn_stalker"), mouth + Vector3.UP, 4.0, 12.0)
	set_process(true)


@rpc("authority", "call_local", "reliable")
func _apply_done() -> void:
	if is_done:
		return
	stage.leave_remains(false)
	stage.stain_to(_drag_way, _drag_length)
	stage.rest_lamp()
	_end()


# ---- every peer -----------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if is_running:
		advance(delta)


## Plays `delta` seconds of it (tests call this themselves).
func advance(delta: float) -> void:
	clock += delta
	_pose.clock = clock
	_tentacle.clock = clock
	_cues()
	_move_friend()
	stage.move_lamp()
	stage.move_arm(clock - HIT_AT)
	_tentacle.lay(_line())
	stage.mist.stir(maxf(_bump(0.0, 2.5), _bump(swallowed_at - 1.0, 2.6)))
	stage.move_fill(_ease((clock - NOTICE_AT) / 1.5) * (1.0 - _ease((clock - swallowed_at) / 0.6)))
	if clock >= total:
		_end()


func _end() -> void:
	is_running = false
	is_done = true
	set_process(false)
	_tentacle.visible = false
	stage.mist.stir(0.0)
	stage.end_sounds()
	friend.give_to_scene()
	friend.visible = false
	(friend.get_node(^"Solid") as AnimatableBody3D).collision_layer = 0
	for peer_id: int in _late:
		if multiplayer.get_peers().has(peer_id):
			_apply_done.rpc_id(peer_id)
	_late.clear()
	finished.emit()


## What is heard and left behind, each at its moment.
func _cues() -> void:
	if _once(&"notice", NOTICE_AT):
		stage.shout("arman_take_notice", 0.0)
	if _once(&"rear", REAR_AT):
		stage.play(AiSfx.path("cow_growl"), mouth + Vector3.UP, 2.0, 14.0)
	if _once(&"hit", HIT_AT):
		stage.shout("arman_take_hit", 4.0)
		stage.play(TreeTakingStage.HIT_SOUND % 1, spot + Vector3.UP, 4.0, 10.0)
		_pose.active = true
		stage.tear_arm()
	if _once(&"run", RUN_AT + 0.2):
		stage.shout("arman_take_run", 5.0)
	if _once(&"grab", GRAB_AT):
		stage.play(TreeTakingStage.HIT_SOUND % 2, friend.global_position, 2.0, 10.0)
	if _once(&"drag", TUG_AT):
		stage.shout("arman_take_drag", 5.0)
		stage.start_scrape()
	if _once(&"swallowed", swallowed_at):
		friend.visible = false
		stage.cut_voice()
		stage.play(TreeTakingStage.HIT_SOUND % 3, mouth, 2.0, 12.0)
	if clock >= DRAG_AT:
		stage.stain_to(_drag_way, dragged())


## True once, the first time the clock has passed `at`.
func _once(what: StringName, at: float) -> bool:
	if _said.has(what) or clock < at:
		return false
	_said[what] = true
	return true


## 0 to 1 and back to 0 over `seconds` from `at`.
func _bump(at: float, seconds: float) -> float:
	var t: float = (clock - at) / seconds
	return sin(t * PI) if t > 0.0 and t < 1.0 else 0.0


static func _ease(t: float) -> float:
	return smoothstep(0.0, 1.0, clampf(t, 0.0, 1.0))


static func flat(way: Vector3) -> Vector3:
	return (way * Vector3(1.0, 0.0, 1.0)).normalized()


# ---- him ------------------------------------------------------------------------------------------------------------

## How far he has been dragged by now (metres).
func dragged() -> float:
	if clock < TUG_AT:
		return 0.0
	if clock < DRAG_AT:
		return TUG_LENGTH * _ease((clock - TUG_AT) / (DRAG_AT - TUG_AT) * 1.3)
	var t: float = clock - DRAG_AT
	var ramp: float = DRAG_SPEED / DRAG_GAIN
	var gone: float = 0.5 * DRAG_GAIN * t * t if t < ramp else 0.5 * DRAG_SPEED * ramp + DRAG_SPEED * (t - ramp)
	return minf(TUG_LENGTH + gone, _drag_length)


func _move_friend() -> void:
	if clock < NOTICE_AT + 0.3:
		friend.global_transform = _stand
	elif clock < RUN_AT:
		_stand_and_be_hit()
	elif clock < GRAB_AT:
		friend.body.play(ArmanNpc.CLIP_PANIC)
		_pose.arch = 0.0
		_pose.curl = 0.25
		_pose.flail = 0.0
		var along: float = _ease((clock - RUN_AT) / (GRAB_AT - RUN_AT)) * PathWalker.length(run_way)
		var yaw: float = PathWalker.yaw_of(PathWalker.heading_at(run_way, along))
		friend.global_transform = Transform3D(Basis(Vector3.UP, yaw), stage.grounded(PathWalker.point_at(run_way, along)))
	else:
		_lie()


## He turns to the noise and sees it; the blow throws him half round.
func _stand_and_be_hit() -> void:
	var to_mouth: Vector3 = flat(mouth - spot)
	friend.body.play(&"idle_scared")
	_pose.active = true
	var yaw: float = lerp_angle(_stand.basis.get_euler().y, PathWalker.yaw_of(to_mouth), _ease((clock - NOTICE_AT - 0.3) / 0.6))
	var struck: float = _ease((clock - HIT_AT) / 0.25)
	yaw = lerp_angle(yaw, PathWalker.yaw_of(to_mouth) + 1.9, struck)
	_pose.arch = _bump(HIT_AT, 0.7)
	_pose.curl = 0.8 * struck
	_pose.flail = 0.5 * struck
	friend.global_transform = Transform3D(Basis(Vector3.UP, yaw), _stand.origin - to_mouth * 0.35 * struck)


## On his belly, feet to the mist, head to the others: falling onto it, then dragged.
func _lie() -> void:
	friend.body.play(&"idle_scared")
	var down: float = clampf((clock - GRAB_AT) / FALL_SECONDS, 0.0, 1.0)
	down *= down
	var gone: float = dragged()
	var feet: Vector3 = stage.grounded(PathWalker.point_at(_drag_way, gone))
	var pull: Vector3 = flat(mouth - _drag_way[0])
	var up_body: Vector3 = (stage.grounded(feet - pull * 1.6) - feet).normalized()
	var normal: Vector3 = (Vector3.UP - up_body * Vector3.UP.dot(up_body)).normalized()
	# Rolled from side to side by the ground, more the faster he goes.
	var speed_share: float = clampf((clock - DRAG_AT) / 1.5, 0.0, 1.0)
	normal = normal.rotated(up_body, 0.28 * sin(clock * 7.3) * speed_share)
	var lying: Basis = Basis(up_body.cross(normal), up_body, normal)
	var standing: Basis = Basis(Vector3.UP, PathWalker.yaw_of(run_way[run_way.size() - 1] - run_way[run_way.size() - 2]))
	var bump: float = absf(sin(clock * 9.1)) * 0.06 * speed_share
	var turned: Basis = Basis(standing.get_rotation_quaternion().slerp(lying.get_rotation_quaternion(), down))
	friend.global_transform = Transform3D(turned, feet + Vector3.UP * (LIE_HEIGHT + bump) * down)
	_pose.curl = 0.0
	_pose.arch = 0.0
	_pose.flail = 0.15 * down
	_pose.claw = down
	_pose.hold = _ease((clock - GRAB_AT) / 0.25)
	_pose.hold_toward = (_pull_point() - _pose.joint(&"thigh.r")).normalized()


## Where the held foot is being pulled to: a step ahead of it on the way to the mist, a little off the ground.
func _pull_point() -> Vector3:
	var pull: Vector3 = flat(mouth - _drag_way[0])
	return stage.grounded(PathWalker.point_at(_drag_way, dragged()) + pull * 2.2) + Vector3.UP * ANKLE_HEIGHT


# ---- the limb -------------------------------------------------------------------------------------------------------

## The limb's centre line now, root first.
func _line() -> PackedVector3Array:
	var way: Vector3 = flat(spot - mouth)
	var behind_him: Vector3 = stage.grounded(spot - way * BEHIND)
	if clock < REAR_AT:
		return _creep(way, behind_him)
	var high: Vector3 = behind_him + way * 0.4 + Vector3.UP * 2.5
	if clock < LASH_AT:
		var rise: float = _ease((clock - REAR_AT) / 0.7)
		var sway: Vector3 = way.cross(Vector3.UP) * 0.15 * sin(clock * 9.0)
		var bent: Vector3 = way.lerp((way - Vector3.UP * 0.9).normalized(), rise)
		return _spine((behind_him + Vector3.UP * 0.3).lerp(high, rise) + sway, bent, lerpf(1.6, LIFT, rise), 0.5)
	if clock < RUN_AT + 0.2:
		# The blow goes through his shoulder, and back.
		var strike: float = _ease((clock - LASH_AT) / (HIT_AT - LASH_AT)) - _ease((clock - HIT_AT - 0.1) / 0.5)
		var through: Vector3 = spot + Vector3.UP * 1.3 + way * 0.55
		return _spine(high.lerp(through, strike), (way - Vector3.UP * lerpf(0.9, 0.25, strike)).normalized(), LIFT, 0.4)
	var ankle: Vector3 = _pose.joint(&"foot.r")
	var chase: float = clampf((clock - RUN_AT - 0.2) / (GRAB_AT - RUN_AT - 0.2), 0.0, 1.0)
	if chase < 1.0:
		var after: Vector3 = high.lerp(ankle + flat(mouth - ankle) * 0.35, chase * chase) + Vector3.UP * 0.5 * sin(chase * PI)
		return _spine(after, (flat(ankle - mouth) - Vector3.UP * 0.5 * (1.0 - chase)).normalized(), lerpf(LIFT, 1.8, chase), 0.3)
	return _held(ankle)


## Quick over the open ground, slower and slower the nearer it is to him.
func _creep(way: Vector3, behind_him: Vector3) -> PackedVector3Array:
	var there: float = 1.0 - pow(1.0 - clampf((clock - CREEP_FROM) / (REAR_AT - CREEP_FROM), 0.0, 1.0), 1.7)
	var tip: Vector3 = stage.grounded((mouth + way * 0.6).lerp(behind_him, there)) + Vector3.UP * (0.3 + 0.12 * sin(clock * 4.0))
	# It feels its way from side to side, and no longer does when it has him.
	tip += way.cross(Vector3.UP) * 0.35 * sin(clock * 2.6) * (1.0 - there)
	return _spine(tip, (way + Vector3.UP * 0.15).normalized(), 1.6, 0.55)


## Round his ankle and up the shin, the rest of the limb tight on the ground behind it.
func _held(ankle: Vector3) -> PackedVector3Array:
	var pull: Vector3 = (_pull_point() - ankle).normalized()
	var wound: float = _ease((clock - GRAB_AT) / 0.3)
	var line: PackedVector3Array = _spine(ankle + pull * 0.35, -pull, 1.8, lerpf(0.3, 0.05, _ease(clock - TUG_AT)))
	var side: Vector3 = pull.cross(Vector3.UP).normalized()
	var over: Vector3 = side.cross(pull)
	for step: int in range(1, 19):
		var t: float = float(step) / 18.0 * wound
		var angle: float = t * COIL_TURNS * TAU
		# It comes in along the leg and opens into the coil.
		var radius: float = COIL_RADIUS * smoothstep(0.0, 0.15, t)
		line.append(ankle + pull * (0.35 - COIL_ALONG * t) + (side * cos(angle) + over * sin(angle)) * radius)
	return line


## Along the ground from the mouth, up over the last `lift` metres to `tip`, arriving along `heading`. `wave` is how far
## it slithers to the sides.
func _spine(tip: Vector3, heading: Vector3, lift: float, wave: float) -> PackedVector3Array:
	# Everything that is not out yet is straight down in the ground under the thicket.
	var line: PackedVector3Array = [mouth + Vector3.DOWN * 60.0, mouth + Vector3.DOWN * 0.9]
	var way: Vector3 = flat(tip - mouth)
	var side: Vector3 = way.cross(Vector3.UP)
	var reach: float = Vector2(tip.x - mouth.x, tip.z - mouth.z).length()
	var lying: float = maxf(reach - lift * 0.8, 0.3)
	var along: float = 0.3
	while along < lying:
		var loose: float = sqrt(maxf(sin(along / lying * PI), 0.0))
		var at: Vector3 = mouth + way * along + side * wave * loose * sin(along * 0.85 - clock * 2.4)
		var arch: float = 0.22 * wave * loose * maxf(sin(along * 1.3 - clock * 3.1), 0.0)
		line.append(stage.grounded(at) + Vector3.UP * (0.14 + arch))
		along += GROUND_STEP
	var leave: Vector3 = stage.grounded(mouth + way * lying) + Vector3.UP * 0.14
	for step: int in 13:
		line.append(leave.bezier_interpolate(leave + way * lift * 0.45, tip - heading * lift * 0.45, tip, float(step) / 12.0))
	return line
