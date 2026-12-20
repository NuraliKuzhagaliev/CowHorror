class_name FarmChoke
extends Node3D
## The last time the farmer gets somebody (docs/chapters/ch2_farmstead.md, "The last time"): he turns them round to him,
## takes them by the throat with his left hand, straightens up and lifts them as high as his arm goes; they kick, the
## face goes dark blue, the neck breaks. He still holds them, turns his head to whoever stands near and says one thing,
## then opens the hand. Every peer plays it from one start and its own clock; the host decides when it is over
## (`FarmCarry`). A copy of the victim's model plays, as in the cow's kill (`KillBody`), and stays where it fell.

enum Stage { TURN, SEIZE, LIFT, CHOKE, SNAP, WORDS, FALL }

const TURN_SECONDS: float = 0.8
const SEIZE_SECONDS: float = 0.65
const LIFT_SECONDS: float = 1.9
const CHOKE_SECONDS: float = 5.4
const SNAP_SECONDS: float = 1.3
const WORDS_SECONDS: float = 6.0
const FALL_SECONDS: float = 1.8
## Into SNAP: the bone goes, and from here nobody can save them.
const SNAP_AT: float = 0.22
const JERK_SECONDS: float = 0.09
## Into WORDS: first he turns his head, then he speaks.
const SPEAK_AT: float = 0.7
const OPEN_SECONDS: float = 0.18
## Facing him within this angle needs no turn.
const FACING_LIMIT: float = deg_to_rad(35.0)

## Where they stand when he takes the throat, in his space (-Z forward): on the side of his left arm.
const STAND: Vector3 = Vector3(-0.24, 0.0, -1.2)
## The throat above the feet, and the top of the head above the throat.
const NECK: float = 1.42
const HEAD_ABOVE: float = 0.42
const HEAD_ROOM: float = 0.25
const CEILING_REACH: float = 4.5
## Lower than this over his floor the lantern stays down.
const ROOM_FOR_LIGHT: float = 4.0
const LOW_LIGHT: float = 0.3
## The arm goes up by this angle (from level) and a little outwards.
const ARM_UP: float = deg_to_rad(44.0)
const ARM_OUT: float = deg_to_rad(6.0)
## Whom he speaks to is so far to his right, or so far to his left, where the one in his hand hangs (radians).
const EYES_RIGHT: Vector2 = Vector2(0.25, 0.8)
const EYES_LEFT: Vector2 = Vector2(1.0, 1.08)
## The middle of a body keeps this far from a wall.
const BODY_ROOM: float = 0.28
## Under a ceiling the throat stays at least this high.
const LOWEST: float = 1.6
## They hold on to his arm so far down from the wrist (a share of the way to the shoulder).
const HANDS_DOWN: float = 0.14
const BLUE_FROM: float = 0.12
const CORPSE_LENGTH: float = 2.0
const CORPSE_WIDE: float = 0.35
const GRAVITY: float = 9.8
## The victim sees him with their own eyes until so far into LIFT; then the view leaves them.
const VIEW_LEAVES: float = 0.55
## Dead, they look at their body for so long before they watch the others.
const LINGER_SECONDS: float = 1.2

const FOLDER: String = "res://assets/audio/sfx/farmer/%s.ogg"
## By character: Timur, Alina, Danil, Kira.
const VOICES: Array[String] = ["choke_male", "choke_female", "choke_male", "choke_female"]

var clock: float = 0.0
var victim: Player
var giant: FarmsteadFarmer
var seat: CarrySeat
var body: KillBody
var pose: ChokePose
var camera: KillCamera
## Whom he says it to (a peer), 0 for nobody.
var listener: int = 0
## Names of what has been heard (tests read it).
var heard: Array[String] = []

var _starts: PackedFloat32Array = []
var _ground: Transform3D
var _skins: Array[ShaderMaterial] = []
## Under a ceiling he has no room to hold the lantern up, nor the picture to show it.
var _is_low: bool = false
var _gasp: AudioStreamPlayer3D
var _fall_from: Transform3D
var _floor_y: float = 0.0
var _fall_yaw: float = 0.0
var _last_shot: Vector3 = Vector3.ZERO
## The side the victim's picture is taken from: -1 his right (the lantern), 1 his left.
var _side: float = 0.0
var _falling: bool = false
var _landed: bool = false
var _snapped: bool = false
var _holds: bool = true
var _since_death: float = 0.0
var _head_shown: bool = true


static func begin(level: Node, who: Player, by: FarmsteadFarmer, at_seat: CarrySeat, from: Transform3D, with_turn: bool, skip: float = 0.0) -> FarmChoke:
	var choke: FarmChoke = FarmChoke.new()
	choke.name = "Choke"
	choke.victim = who
	choke.giant = by
	choke.seat = at_seat
	choke._ground = from
	choke.top_level = true
	choke.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	choke._starts = schedule(with_turn)
	choke.clock = skip
	level.add_child(choke, true)
	return choke


## When each stage begins; the last entry is the end.
static func schedule(with_turn: bool) -> PackedFloat32Array:
	var starts: PackedFloat32Array = [0.0]
	for seconds: float in [TURN_SECONDS if with_turn else 0.0, SEIZE_SECONDS, LIFT_SECONDS, CHOKE_SECONDS, SNAP_SECONDS, WORDS_SECONDS, FALL_SECONDS]:
		starts.append(starts[starts.size() - 1] + seconds)
	return starts


static func needs_turn(from: Transform3D, his: Vector3) -> bool:
	var to: Vector3 = (his - from.origin) * Vector3(1.0, 0.0, 1.0)
	return to.length() > 0.01 and (-from.basis.z * Vector3(1.0, 0.0, 1.0)).angle_to(to) > FACING_LIMIT


func _ready() -> void:
	add_to_group(MusicDirector.QUIET)
	_is_low = _ceiling_over(giant.global_position) < _ground.origin.y + ROOM_FOR_LIGHT
	body = KillBody.create(victim.character)
	body.top_level = true
	add_child(body)
	body.global_transform = _ground
	pose = ChokePose.new()
	pose.name = "ChokePose"
	body.skeleton.add_child(pose)
	pose.setup(body.skeleton, body.human)
	pose.phase = float(victim.character) * 1.3
	for mesh: MeshInstance3D in body.meshes():
		if HumanRig.is_head_mesh(mesh.name):
			_skins.append_array(PsxMaterial.drain_skin(mesh))
	(victim.get_node(^"%Body") as Node3D).visible = false
	_show_head(not _is_my_view())
	_gasp = _speaker(VOICES[victim.character], 3.0, 32.0)
	# After his hand is posed: what hangs from it is put there in the same frame.
	giant.rig().stride.get_skeleton().skeleton_updated.connect(_follow_hand)


func has_turn() -> bool:
	return _starts[Stage.SEIZE] > 0.0


func starts_at(stage: Stage) -> float:
	return _starts[stage]


func stage() -> Stage:
	for index: int in range(Stage.FALL, 0, -1):
		if clock >= _starts[index]:
			return index as Stage
	return Stage.TURN


## 0 at the start of a stage, 1 at its end.
func share(of: Stage) -> float:
	var length: float = _starts[of + 1] - _starts[of]
	return clampf((clock - _starts[of]) / length, 0.0, 1.0) if length > 0.0 else float(clock >= _starts[of])


func into(of: Stage) -> float:
	return clock - _starts[of]


## The neck is broken: whatever happens now, they are dead.
func is_committed() -> bool:
	return into(Stage.SNAP) >= SNAP_AT


func is_over() -> bool:
	return clock >= _starts[Stage.FALL + 1]


func wants_words() -> bool:
	return into(Stage.WORDS) >= 0.0


## Every peer: he opens the hand now, if he has not yet. They fall from where they hang: his arm is down the next moment.
func let_fall() -> void:
	if not _snapped:
		# This peer was a moment behind: the break is heard all the same.
		_break_neck()
	clock = maxf(clock, _starts[Stage.FALL] + OPEN_SECONDS)
	if not _falling:
		_start_fall()


## Every peer: somebody made him let go in time. They are themselves again.
func cancel() -> void:
	_holds = false
	if is_instance_valid(victim):
		(victim.get_node(^"%Body") as Node3D).visible = not victim.is_dead
	queue_free()


## His hands are needed elsewhere: from here he moves by himself.
func release_giant() -> void:
	_holds = false


func _exit_tree() -> void:
	if camera != null:
		camera.give_back()
	if _holds and is_instance_valid(victim):
		(victim.get_node(^"%Body") as Node3D).visible = not victim.is_dead


# ---- him ------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	clock += delta
	if _holds and is_instance_valid(giant):
		_drive_giant()
		_turn_eyes(delta)
	_sounds()
	if into(Stage.FALL) >= OPEN_SECONDS and not _falling:
		_start_fall()


func _drive_giant() -> void:
	var rig: GiantRig = giant.rig()
	var lift: float = smoothstep(0.0, 1.0, share(Stage.LIFT))
	var seize: float = smoothstep(0.0, 0.75, share(Stage.SEIZE))
	var open: float = smoothstep(0.0, OPEN_SECONDS, into(Stage.FALL))
	var lower: float = smoothstep(OPEN_SECONDS, FALL_SECONDS * 0.7, into(Stage.FALL))
	# He bends to them, and rises to his full height with them.
	giant.bend = 0.6 * maxf(smoothstep(0.0, 0.6, share(Stage.TURN)), seize) * (1.0 - smoothstep(0.0, 0.6, share(Stage.LIFT)))
	rig.upright = lift * (1.0 - lower)
	rig.one_hand = true
	# The lantern goes up to their face: he wants to see it.
	rig.show_light = smoothstep(0.0, 0.25, share(Stage.CHOKE)) * (1.0 - 0.55 * smoothstep(0.0, 0.12, share(Stage.WORDS))) * (1.0 - smoothstep(0.0, 0.25, share(Stage.FALL))) * (LOW_LIGHT if _is_low else 1.0)
	# Before the throat the hand takes the shoulder and wrenches them round.
	var turning: bool = stage() == Stage.TURN
	rig.reach = smoothstep(0.0, 0.35, share(Stage.TURN)) if turning else 1.0 - seize
	rig.reach_to = stand_place().origin + Vector3.UP * 1.36 + giant.global_basis * Vector3(-0.16, 0.0, 0.08)
	if not turning and _starts[Stage.SEIZE] <= 0.0:
		rig.reach = 0.0
	rig.choke = seize * (1.0 - lower)
	rig.choke_open = maxf(1.0 - smoothstep(0.55, 0.95, share(Stage.SEIZE)), open)
	rig.choke_squeeze = smoothstep(0.0, 1.0, share(Stage.CHOKE)) * (1.0 - open)
	rig.choke_at = _throat_goal(lift) + _tremble()


func _throat_goal(lift: float) -> Vector3:
	var low: Vector3 = stand_place().origin + Vector3.UP * NECK
	if lift <= 0.0:
		return low
	var rig: GiantRig = giant.rig()
	var way: Vector3 = Vector3(-sin(ARM_OUT) * cos(ARM_UP), sin(ARM_UP), -cos(ARM_OUT) * cos(ARM_UP))
	var high: Vector3 = giant.global_transform * (rig.arm_root() + way * rig.arm_length())
	# Neither through a wall behind them nor through the ceiling, but never lower than they stood.
	high = _before_the_wall(high)
	var behind: Vector3 = -giant.global_basis.z * HEAD_ROOM
	var ceiling: float = minf(_ceiling_over(high), minf(_ceiling_over(high + behind), _ceiling_over(high - behind)))
	high.y = clampf(high.y, _ground.origin.y + LOWEST, maxf(ceiling - HEAD_ABOVE, _ground.origin.y + LOWEST))
	# Close to him first, then out and up.
	return low.lerp(high, lift)


## The height of what is over this place; nothing is over it out of doors.
func _ceiling_over(at: Vector3) -> float:
	var from: Vector3 = Vector3(at.x, _ground.origin.y + 1.0, at.z)
	return from.y + _clear_way(from, Vector3.UP, CEILING_REACH) if _clear_way(from, Vector3.UP, CEILING_REACH) < CEILING_REACH else INF


## A place before him, nearer if a wall is in the way.
func _before_the_wall(at: Vector3) -> Vector3:
	var from: Vector3 = Vector3(giant.global_position.x, _ground.origin.y + 1.2, giant.global_position.z)
	var to: Vector3 = Vector3(at.x, from.y, at.z)
	var way: Vector3 = (to - from).normalized()
	var clear: float = _clear_way(from, way, from.distance_to(to) + BODY_ROOM)
	return at if clear >= from.distance_to(to) + BODY_ROOM else Vector3(from.x, at.y, from.z) + way * maxf(clear - BODY_ROOM, 0.45)


## How far it is free from here along `way`, up to `reach`.
func _clear_way(from: Vector3, way: Vector3, reach: float) -> float:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + way * reach, 1, [giant.get_rid()] if is_instance_valid(giant) else [])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	return reach if hit.is_empty() else from.distance_to(hit["position"])


## His grip tightens by jerks; the break is one twist.
func _tremble() -> Vector3:
	var strain: float = share(Stage.CHOKE) * float(stage() == Stage.CHOKE)
	var jerk: float = _jerk()
	return Vector3(sin(clock * 31.0), sin(clock * 27.0 + 1.0), 0.0) * 0.006 * strain + giant.global_basis * Vector3(0.07, -0.05, 0.0) * jerk


func _jerk() -> float:
	var since: float = into(Stage.SNAP) - SNAP_AT
	return smoothstep(-JERK_SECONDS, 0.0, since) * (1.0 - smoothstep(0.0, 0.35, since))


## Where they stand before him, facing him. From where he got them they are pulled there.
func stand_place() -> Transform3D:
	var pulled: float = smoothstep(0.0, 1.0, clampf(clock / (_starts[Stage.LIFT] * 0.85), 0.0, 1.0))
	var turned: float = smoothstep(0.25, 0.95, share(Stage.TURN)) if _starts[Stage.SEIZE] > 0.0 else pulled
	var at: Vector3 = giant.global_transform * STAND
	at = _before_the_wall(at)
	at.y = _ground.origin.y
	var facing: Quaternion = Quaternion(Vector3.UP, giant.global_rotation.y + PI)
	return Transform3D(Basis(_ground.basis.get_rotation_quaternion().slerp(facing, turned)), _ground.origin.lerp(at, pulled))


## Whom he looks at: the one in his hand; when it is done whoever stands near.
func gaze() -> Vector3:
	var other: Player = _listener_player()
	if wants_words() and other != null:
		return other.view_transform().origin
	return throat_place() + Vector3.UP * 0.14


func _listener_player() -> Player:
	if listener == 0 or not is_inside_tree():
		return null
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() == listener:
			return node as Player
	return null


## The way he has to face (the world, flat): to them, or far enough round that his head can reach the one he speaks to.
func front() -> Vector3:
	var other: Player = _listener_player()
	if not wants_words() or other == null:
		return -giant.global_basis.z if wants_words() else _ground.origin - giant.global_position
	var to: Vector3 = (other.global_position - giant.global_position) * Vector3(1.0, 0.0, 1.0)
	var ahead: Vector3 = -giant.global_basis.z
	var off: float = ahead.signed_angle_to(to, Vector3.UP)
	# Past the one in his left hand, not through them.
	var to_the_right: float = clampf(off, -EYES_RIGHT.y, -EYES_RIGHT.x)
	var to_the_left: float = clampf(off, EYES_LEFT.x, EYES_LEFT.y)
	return ahead.rotated(Vector3.UP, off - (to_the_right if absf(off - to_the_right) < absf(off - to_the_left) + 0.2 else to_the_left))


# ---- them -----------------------------------------------------------------------------------------------------

## The throat in the world, as it is drawn.
func throat_place() -> Vector3:
	return body.global_transform * (Vector3.UP * NECK)


## After every pose of his: the body hangs from the hand (or still stands, or falls).
func _follow_hand() -> void:
	if not is_inside_tree() or body == null or not is_instance_valid(giant):
		return
	if not _falling:
		var his: Transform3D = giant.get_global_transform_interpolated()
		var place: Transform3D = stand_place()
		var held: float = smoothstep(0.0, 0.2, share(Stage.LIFT))
		if held > 0.0:
			# They swing under the hand as they kick.
			var live: float = _life()
			var swing: Basis = Basis(Vector3.RIGHT, 0.07 * sin(clock * 3.1) * live) * Basis(Vector3.BACK, (0.09 * sin(clock * 2.3) + 0.1 * _jerk()) * maxf(live, 0.25))
			var hanging: Transform3D = Transform3D(Basis(Vector3.UP, his.basis.get_euler().y + PI) * swing, Vector3.ZERO)
			hanging.origin = his * giant.rig().throat() - hanging.basis.y * NECK
			place = place.interpolate_with(hanging, held)
		body.global_transform = place
		seat.held = place
	_pose_body()


## 1 fighting, 0 still.
func _life() -> float:
	return (1.0 - 0.8 * smoothstep(0.35, 1.0, share(Stage.CHOKE))) * (1.0 - smoothstep(SNAP_AT - JERK_SECONDS, SNAP_AT + 0.1, into(Stage.SNAP)))


func _pose_body() -> void:
	var lifted: float = smoothstep(0.1, 0.45, share(Stage.LIFT))
	var live: float = _life()
	var broken: float = into(Stage.SNAP) - SNAP_AT
	var lying: float = body.pose.limp
	pose.struggle = lifted * live
	pose.grip = smoothstep(0.6, 1.0, share(Stage.SEIZE)) * (1.0 - smoothstep(0.75, 1.0, share(Stage.CHOKE)) * 0.25) * (1.0 - smoothstep(0.0, 0.3, broken))
	pose.grip_at = giant.get_global_transform_interpolated() * giant.rig().wrist().lerp(giant.rig().arm_root(), HANDS_DOWN)
	pose.chin = smoothstep(0.5, 1.0, share(Stage.SEIZE)) * (1.0 - lying)
	var settle: float = 1.0 + 0.35 * sin(clampf(broken / 0.5, 0.0, 1.0) * PI)
	pose.snapped_neck = smoothstep(-JERK_SECONDS, 0.0, broken) * settle
	pose.hang = maxf(smoothstep(0.0, 0.45, broken), lifted * (1.0 - live) * 0.6) * (1.0 - lying)
	var blue: float = smoothstep(BLUE_FROM, 0.9, share(Stage.CHOKE))
	for skin: ShaderMaterial in _skins:
		skin.set_shader_parameter(&"drained", blue)


func _start_fall() -> void:
	_falling = true
	_fall_from = body.global_transform
	var from: Vector3 = _fall_from.origin + Vector3.UP * 0.6
	var down: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 8.0, 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(down)
	_floor_y = (hit["position"] as Vector3).y if not hit.is_empty() else _ground.origin.y
	var at: Vector3 = Vector3(_fall_from.origin.x, _floor_y, _fall_from.origin.z)
	_fall_yaw = _free_way(at, _fall_from.basis.get_euler().y)
	_last_shot = _free_shot(at, at + Vector3.BACK.rotated(Vector3.UP, _fall_yaw) * CORPSE_LENGTH * 0.7)


## From where the last picture is taken: before him and to his right, or where there is the most room.
## The chest of the lying body has to be in sight from there.
func _free_shot(at: Vector3, chest: Vector3) -> Vector3:
	var best: Vector3 = Vector3.ZERO
	var most: float = 0.0
	for turn: float in [-0.8, 0.8, -1.5, 1.5, 0.0, -2.2, 2.2]:
		var way: Vector3 = (_fall_from.basis.z * Vector3(1.0, 0.0, 1.0)).normalized().rotated(Vector3.UP, turn) * 3.0 + Vector3.UP * 0.6
		var clear: float = _clear_way(at + Vector3.UP * 0.5, way.normalized(), way.length())
		var place: Vector3 = way.normalized() * maxf(clear - 0.25, 0.3)
		var eye: Vector3 = at + Vector3.UP * 0.5 + place
		var sight: Vector3 = chest + Vector3.UP * 0.3 - eye
		var room: float = place.length() if _clear_way(eye, sight.normalized(), sight.length()) >= sight.length() else place.length() * 0.3
		if room > most + 0.3:
			most = room
			best = place
	return at + Vector3.UP * 0.5 + best


## They fall on their back, away from him, or beside a wall if there is one.
func _free_way(at: Vector3, yaw: float) -> float:
	var best: float = yaw
	var most: float = 0.0
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.2, -2.2, PI]:
		var back: Vector3 = Vector3.BACK.rotated(Vector3.UP, yaw + turn)
		var aside: Vector3 = back.cross(Vector3.UP) * CORPSE_WIDE
		var clear: float = CORPSE_LENGTH
		for from: Vector3 in [at, at + aside, at - aside]:
			clear = minf(clear, _clear_way(from + Vector3.UP * 0.35, back, CORPSE_LENGTH))
		if clear > most + 0.05:
			most = clear
			best = yaw + turn
	return best


func _process(delta: float) -> void:
	if _falling:
		_fall()
	if is_over() and is_in_group(MusicDirector.QUIET):
		remove_from_group(MusicDirector.QUIET)
	_look(delta)
	if _falling and is_instance_valid(victim):
		if victim.is_dead:
			_since_death += delta
		elif _since_death > 0.0:
			# A checkpoint has raised them.
			queue_free()


func _fall() -> void:
	var since: float = into(Stage.FALL) - OPEN_SECONDS
	var height: float = maxf(_fall_from.origin.y - _floor_y, 0.0)
	var down: float = sqrt(2.0 * height / GRAVITY)
	var lying: float = smoothstep(down * 0.35, down + 0.4, since)
	var yaw: float = lerp_angle(_fall_from.basis.get_euler().y, _fall_yaw, lying)
	body.global_transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(_fall_from.origin.x, maxf(_fall_from.origin.y - GRAVITY * since * since / 2.0, _floor_y), _fall_from.origin.z))
	body.set_lying(lying)
	seat.held = body.global_transform
	if not _landed and since >= down + 0.2:
		_landed = true
		_once("body_drop", body.chest(), 2.0, 40.0)
		if camera != null:
			camera.add_trauma(0.35)


# ---- what is seen and heard ----------------------------------------------------------------------------------

## The eyes of the one in his hand go to his face, whatever they try to look at.
func _turn_eyes(delta: float) -> void:
	if not is_instance_valid(victim) or not victim.is_multiplayer_authority():
		return
	if has_turn() and share(Stage.TURN) < 0.5:
		return
	var to: Vector3 = giant.global_transform * giant.rig().face() - seat.eye_place()
	victim.set_pitch(lerpf(victim.get_pitch(), atan2(to.y, Vector2(to.x, to.z).length()), 1.0 - exp(-5.0 * delta)))
	victim.ease_ride_look(1.0 - exp(-5.0 * delta))


func _show_head(is_shown: bool) -> void:
	_head_shown = is_shown
	for mesh: MeshInstance3D in body.meshes():
		if HumanRig.is_head_mesh(mesh.name):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if is_shown else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## The victim (and whoever is dead and looks through their eyes) sees it from outside once they hang.
func _look(_delta: float) -> void:
	if camera == null:
		var is_mine: bool = _since_death <= 0.0 and _is_my_view()
		if _head_shown == is_mine:
			_show_head(not is_mine)
		if share(Stage.LIFT) < VIEW_LEAVES or not is_mine:
			return
		camera = KillCamera.new()
		camera.name = "ChokeCamera"
		add_child(camera)
		_frame()
		camera.begin(get_viewport().get_camera_3d())
		_show_head(true)
		return
	_frame()
	if _since_death <= 0.0 and is_instance_valid(victim) and not victim.is_dead and not _is_my_view():
		# A dead friend has turned to somebody else.
		_give_back_camera()
		return
	if _since_death > LINGER_SECONDS and is_instance_valid(victim) and (not victim.is_multiplayer_authority() or victim.spectator.target() != null):
		_give_back_camera()


func _give_back_camera() -> void:
	camera.give_back()
	camera.queue_free()
	camera = null


func _is_my_view() -> bool:
	if not is_instance_valid(victim):
		return false
	if victim.is_multiplayer_authority():
		return true
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var me: Player = node as Player
		if me.is_multiplayer_authority():
			return me.is_dead and me.spectator.target() == victim
	return false


func _frame() -> void:
	if _falling:
		# He may walk off: the picture stays with them.
		camera.want_position = _last_shot
		camera.want_focus = Vector3(_fall_from.origin.x, _floor_y + 0.5, _fall_from.origin.z)
		return
	if not is_instance_valid(giant):
		return
	var ahead: Vector3 = -giant.global_basis.z
	var left: Vector3 = -giant.global_basis.x
	var throat: Vector3 = throat_place()
	var face: Vector3 = giant.global_transform * giant.rig().face()
	if _side == 0.0:
		_side = 1.0 if _clear_way(throat, -left, 1.6) < 1.0 and _clear_way(throat, left, 1.6) > 1.0 else -1.0
	camera.want_fov = 58.0
	match stage():
		Stage.TURN, Stage.SEIZE, Stage.LIFT:
			camera.want_position = throat.lerp(face, 0.5) + left * 3.1 * _side + ahead * 0.9 + Vector3.DOWN * 0.5
			camera.want_focus = throat.lerp(face, 0.45) + Vector3.DOWN * 0.3
		Stage.CHOKE, Stage.SNAP:
			# From the side of the lantern into their face, nearer and nearer.
			var near: float = smoothstep(0.1, 0.9, share(Stage.CHOKE))
			camera.want_position = throat + left * lerpf(1.9, 0.95, near) * _side - ahead * lerpf(0.35, 0.3, near) + Vector3.UP * lerpf(0.55, 0.16, near)
			camera.want_focus = throat + Vector3.UP * lerpf(-0.15, 0.1, near)
		_:
			camera.want_position = face + ahead * 2.5 - left * 0.9 + Vector3.DOWN * 0.45
			camera.want_focus = face + left * 0.2 + Vector3.DOWN * 0.12


func _sounds() -> void:
	var now: Stage = stage()
	var chokes: bool = clock >= _starts[Stage.SEIZE] + SEIZE_SECONDS * 0.8 and into(Stage.SNAP) < SNAP_AT - JERK_SECONDS
	_gasp.global_position = throat_place()
	if chokes and not _gasp.playing and not heard.has("choke"):
		heard.append("choke")
		_gasp.play(clampf(clock - _starts[Stage.LIFT], 0.0, 5.0))
	elif not chokes and _gasp.playing:
		_gasp.stop()
	if not _snapped and into(Stage.SNAP) >= SNAP_AT - 0.03:
		if now == Stage.SNAP:
			_break_neck()
		_snapped = true


func _break_neck() -> void:
	_snapped = true
	_once("neck_snap", throat_place(), 8.0, 45.0)
	if camera != null:
		camera.add_trauma(0.6)


func _once(sound: String, at: Vector3, level: float, reach: float) -> void:
	heard.append(sound)
	var speaker: AudioStreamPlayer3D = _speaker(sound, level, reach)
	speaker.global_position = at
	speaker.finished.connect(speaker.queue_free)
	speaker.play()


func _speaker(sound: String, level: float, reach: float) -> AudioStreamPlayer3D:
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = load(FOLDER % sound) as AudioStream
	speaker.volume_db = level
	speaker.max_distance = reach
	speaker.unit_size = 4.0
	speaker.bus = Settings.BUS_SFX
	add_child(speaker)
	return speaker
