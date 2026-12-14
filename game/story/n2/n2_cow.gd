class_name N2Cow
extends Zorka
## Zorka of chapter 2. She is a real `Zorka` for the kill (`scripted_charge`: bell, bellow wind-up, straight charge,
## `script_reached`, hold, `release_script`: WP-D, M8.6), but never a free hunter here: she is out of the `monsters`
## group, her AI never runs, and between scripted moves she is a puppet. The puppet parts are only these: appear at the
## north fence, be driven along the car's trail by `CarPursuit`, walk off when she gives up, and vanish. Her voice, walk
## animation and remote interpolation are the ones of `Zorka` (`_process`, `_apply_pose`).

## What she is doing now (the real script of `Zorka` is `is_scripted()`).
enum Mode { OFF, WAIT, SCRIPT, DRIVEN, WALK }

const WALK_AWAY_SPEED: float = 4.0
const ARRIVE_DISTANCE: float = 0.6

var mode: Mode = Mode.OFF
## Set by the chapter: the pursuit that drives her (shots and flares reach it).
var pursuit: CarPursuit
var zorka_filmable: Filmable
var attack_filmable: Filmable

var _point: Vector3 = Vector3.ZERO


func _ready() -> void:
	super._ready()
	remove_from_group(&"monsters")
	remove_from_group(&"stateful")
	zorka_filmable = _make_filmable(Filmable.Category.ZORKA, 2.2)
	attack_filmable = _make_filmable(Filmable.Category.ZORKA_ATTACK, 2.2)
	attack_filmable.active = false
	hide_now()


func _make_filmable(category: Filmable.Category, height: float) -> Filmable:
	var made: Filmable = Filmable.new()
	made.name = "Filmable%s" % Filmable.category_name(category).to_pascal_case()
	made.category = category
	made.height = height
	made.position.y = height / 2.0
	add_child(made)
	return made


# ---- the script (host) --------------------------------------------------------------------------

## She appears at `at`, looking along `facing`, standing still.
func appear_at(at: Vector3, facing: Vector3) -> void:
	if not multiplayer.is_server():
		return
	global_position = at
	var flat: Vector3 = Vector3(facing.x, 0.0, facing.z)
	if flat.length() > 0.01:
		rotation.y = yaw_for(flat)
	visible = true
	collision_layer = 1 << 3
	mode = Mode.WAIT
	state = State.PATROL
	bell_ringing = false
	zorka_filmable.active = true
	_push_pose()


## She is gone (hidden, no collision, nothing to film).
func hide_now() -> void:
	mode = Mode.OFF
	visible = false
	collision_layer = 0
	bell_ringing = false
	state = State.BACKSTAGE
	if zorka_filmable != null:
		zorka_filmable.active = false
		attack_filmable.active = false
	if multiplayer.is_server() and is_inside_tree():
		_push_pose()


## The real scripted charge of WP-D; the chapter only keeps track that the script owns her.
func scripted_charge(point: Vector3, speed: float, ignore_players: bool) -> void:
	if not multiplayer.is_server():
		return
	mode = Mode.SCRIPT
	super.scripted_charge(point, speed, ignore_players)


## The script is over and she stands where she is: no AI follows (the chapter decides what she does next).
func release_script() -> void:
	if not multiplayer.is_server():
		return
	super.release_script()
	mode = Mode.WAIT
	bell_ringing = false
	state = State.RECOVER
	_push_pose()


## The pursuit moves her now (CarPursuit sets her transform); she only shows it.
func drive(pursuit_node: CarPursuit) -> void:
	if not multiplayer.is_server():
		return
	pursuit = pursuit_node
	mode = Mode.DRIVEN
	state = State.CHASE
	bell_ringing = true
	visible = true
	collision_layer = 1 << 3


## She walks off to `point` (a chase that she gave up) and is gone on arrival.
func walk_away(point: Vector3) -> void:
	if not multiplayer.is_server():
		return
	_point = Vector3(point.x, global_position.y, point.z)
	mode = Mode.WALK
	state = State.PATROL
	bell_ringing = true


## The kill is filmable as an attack for a few seconds (docs M2.2).
func mark_action(seconds: float) -> void:
	attack_filmable.active = true
	attack_filmable.action_until = Time.get_ticks_msec() / 1000.0 + seconds
	get_tree().create_timer(seconds + 0.5).timeout.connect(_end_action)


func _end_action() -> void:
	if is_instance_valid(attack_filmable):
		attack_filmable.active = false


## A shotgun hit: while the pursuit drives her she falls back 15 m (`CarPursuit.shot_hit`); otherwise WP-D's reaction.
func on_shot(from: Vector3) -> void:
	if not multiplayer.is_server():
		return
	if mode == Mode.DRIVEN and pursuit != null:
		pursuit.shot_hit()
	else:
		super.on_shot(from)


## A flare while the pursuit drives her: she falls back (the pursuit notices a stun only on a real hunter's state).
func on_stunned(seconds: float) -> void:
	if mode == Mode.DRIVEN and pursuit != null:
		pursuit.flare_hit()
	else:
		super.on_stunned(seconds)


func _on_noise(_at: Vector3, _radius: float, _kind: int, _source_peer: int) -> void:
	pass


func _physics_process(delta: float) -> void:
	if mode == Mode.SCRIPT:
		super._physics_process(delta)
		return
	_clock += delta
	if not multiplayer.is_server():
		return
	if mode == Mode.WALK:
		_step_walk(delta)
	_ticks += 1
	if mode != Mode.OFF and _ticks % SEND_EVERY_TICKS == 0:
		_push_pose()


func _step_walk(delta: float) -> void:
	var to_point: Vector3 = _point - global_position
	to_point.y = 0.0
	var step: float = WALK_AWAY_SPEED * delta
	if to_point.length() <= maxf(step, ARRIVE_DISTANCE):
		hide_now()
		script_reached.emit()
		return
	rotation.y = yaw_for(to_point)
	global_position += to_point.normalized() * step


func _push_pose() -> void:
	_apply_pose.rpc(global_transform, state, bell_ringing)


## Pure: the yaw that makes -Z look along a flat direction.
static func yaw_for(direction: Vector3) -> float:
	return atan2(-direction.x, -direction.z)
