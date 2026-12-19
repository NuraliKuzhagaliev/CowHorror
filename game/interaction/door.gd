class_name Door
extends Node3D
## A hinged door: E opens and closes it, sprinting into it slams it open.
## The node's origin is the hinge; the panel extends along +X.
## The host decides; every peer plays the same swing.

const OPEN_ANGLE: float = deg_to_rad(100.0)
const OPEN_SECONDS: float = 0.5
const SLAM_SECONDS: float = 0.15
## Speed towards the door needed to slam it.
const SLAM_SPEED: float = 3.0
const PANEL_LENGTH: float = 0.98
const PLAYER_RADIUS: float = 0.3
## A slam request from further away than this is ignored.
const MAX_SLAM_DISTANCE: float = 3.0

const GROUP: StringName = &"doors"

@export var is_locked: bool = false
## Whether a monster that walks into this door when it is locked may break it. False for puzzle,
## code-lock and key doors: the farmer must not bypass a puzzle (docs/MECHANICS_AUDIT.md MA-19).
@export var breakable_by_monsters: bool = true

var is_open: bool = false

var _tween: Tween
var _closed_angle: float = 0.0
var _target_angle: float = 0.0

@onready var _interactable: Interactable = %Interactable
@onready var _slam_zone: Area3D = %SlamZone


func _ready() -> void:
	_closed_angle = rotation.y
	add_to_group(&"stateful")
	add_to_group(GROUP)
	_interactable.interacted.connect(_on_interacted)
	_update_prompt()
	multiplayer.peer_connected.connect(_send_state)


func _physics_process(_delta: float) -> void:
	if is_open or is_locked or (_tween != null and _tween.is_running()):
		return
	for body: Node3D in _slam_zone.get_overlapping_bodies():
		var player: Player = body as Player
		# Each peer watches its own player, so a slam does not wait for the network.
		if player == null or not player.is_multiplayer_authority():
			continue
		if player.is_sprinting and _is_running_at_door(player):
			if multiplayer.is_server():
				_set_open(player, SLAM_SECONDS)
			else:
				_request_slam.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _request_slam() -> void:
	if not multiplayer.is_server() or is_open or is_locked:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player == null or player.get_multiplayer_authority() != sender:
			continue
		if may_slam(player):
			_set_open(player, SLAM_SECONDS)


## Host: whether this player may slam this door now (MA-38): alive, really sprinting (the host copy
## of the player carries the replicated flag), on foot and within reach of the door. Pure of RPC.
func may_slam(player: Player) -> bool:
	if player.is_dead or not player.is_sprinting or player.vehicle != null or player.hiding.is_in_spot():
		return false
	return player.global_position.distance_to(_slam_zone.global_position) <= MAX_SLAM_DISTANCE


func get_state() -> Dictionary:
	return {"open": is_open, "locked": is_locked, "angle": _target_angle if is_open else _closed_angle}


## Host only: every peer sets the door as the snapshot had it.
func set_state(state: Dictionary) -> void:
	_apply_locked_quietly.rpc(str(state.get("locked", is_locked)) == "true")
	_apply_state.rpc(str(state.get("open", false)) == "true", (float(state["angle"]) if state.get("angle") is float or state.get("angle") is int else _closed_angle), 0.0)


## A restored save puts the lock back without the click of a key turning.
@rpc("authority", "call_local", "reliable")
func _apply_locked_quietly(locked: bool) -> void:
	is_locked = locked


@rpc("authority", "call_local", "reliable")
func _apply_locked(locked: bool) -> void:
	if is_locked and not locked:
		Sfx.play_at(self, "door_unlock", _slam_zone.global_position, 0.0, 1.0, 20.0)
	is_locked = locked


## Brings a newly connected peer up to date.
func _send_state(peer_id: int) -> void:
	if multiplayer.is_server():
		var angle: float = _target_angle if is_open else _closed_angle
		_apply_locked_quietly.rpc_id(peer_id, is_locked)
		_apply_state.rpc_id(peer_id, is_open, angle, 0.0)


@rpc("authority", "call_local", "reliable")
func _apply_state(open: bool, angle: float, seconds: float) -> void:
	is_open = open
	_target_angle = angle
	_update_prompt()
	if _tween != null:
		_tween.kill()
	if is_zero_approx(seconds):
		rotation.y = angle
		return
	_play_sound(open, seconds)
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(self, "rotation:y", angle, seconds)


## Host: closes the door and bolts it (a cage).
func shut() -> void:
	if multiplayer.is_server():
		_apply_state.rpc(false, _closed_angle, OPEN_SECONDS if is_open else 0.0)
		_apply_locked.rpc(true)


## Host: draws the bolt and swings the door open towards its +Z side.
func unbolt() -> void:
	if multiplayer.is_server():
		_apply_locked.rpc(false)
		_apply_state.rpc(true, _closed_angle - OPEN_ANGLE, OPEN_SECONDS)


func _on_interacted(player: Player) -> void:
	if is_locked:
		player.show_message("MSG_LOCKED")
		Sfx.play_at(self, "door_locked", _slam_zone.global_position, -4.0, 1.0, 14.0)
		return
	if is_open:
		if _is_swing_blocked():
			return
		_apply_state.rpc(false, _closed_angle, OPEN_SECONDS)
		_make_noise(NoiseSystem.DOOR_RADIUS)
	else:
		_set_open(player, OPEN_SECONDS)


## A point in the closed door's own space: x along the panel, z through it.
func _to_closed_space(point: Vector3) -> Vector3:
	var closed: Transform3D = Transform3D(Basis(Vector3.UP, _closed_angle), position)
	return closed.affine_inverse() * (get_parent() as Node3D).to_local(point)


func _is_running_at_door(player: Player) -> bool:
	var side: float = signf(_to_closed_space(player.global_position).z)
	var through: Vector3 = Basis(Vector3.UP, _closed_angle) * Vector3.BACK
	var normal: Vector3 = (get_parent() as Node3D).global_basis * through
	return player.velocity.dot(-normal * side) > SLAM_SPEED


## True if a player stands where the panel would sweep while closing.
func _is_swing_blocked() -> bool:
	var swung: float = angle_difference(_closed_angle, rotation.y)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var local: Vector3 = _to_closed_space((node as Node3D).global_position)
		var distance: float = Vector2(local.x, local.z).length()
		if distance > PANEL_LENGTH + PLAYER_RADIUS:
			continue
		var margin: float = asin(minf(PLAYER_RADIUS / maxf(distance, 0.001), 1.0))
		var angle: float = atan2(-local.z, local.x)
		if angle >= minf(swung, 0.0) - margin and angle <= maxf(swung, 0.0) + margin:
			return true
	return false


## Host only: a story opens or shuts the door, swinging away from `from`.
func swing(open: bool, from: Vector3, seconds: float = OPEN_SECONDS) -> void:
	if not multiplayer.is_server() or open == is_open:
		return
	if open:
		_open_away_from(from, seconds)
	else:
		_apply_state.rpc(false, _closed_angle, seconds)


## Host only: a story locks the door against the players, or lets them in again.
func lock(on: bool) -> void:
	if multiplayer.is_server():
		_apply_locked_quietly.rpc(on)


## Host only: a monster pushes the door open from where it stands. A locked door gives way only
## to one that breaks doors, loudly. Returns whether the door is now open.
func monster_open(from: Vector3, breaks: bool) -> bool:
	if not multiplayer.is_server():
		return false
	if is_open:
		return true
	if is_locked and not breaks:
		return false
	if is_locked:
		_apply_locked.rpc(false)
	_open_away_from(from, SLAM_SECONDS)
	return true


## Opens away from the player.
func _set_open(player: Player, seconds: float) -> void:
	_open_away_from(player.global_position, seconds)


func _open_away_from(point: Vector3, seconds: float) -> void:
	var side: float = signf(_to_closed_space(point).z)
	var angle: float = _closed_angle + OPEN_ANGLE * (side if side != 0.0 else 1.0)
	_apply_state.rpc(true, angle, seconds)
	var is_slam: bool = is_equal_approx(seconds, SLAM_SECONDS)
	_make_noise(NoiseSystem.SLAM_RADIUS if is_slam else NoiseSystem.DOOR_RADIUS)


## The creak of a door that opens slowly, the crash of one that is thrown, the thud of a shut one.
func _play_sound(opening: bool, seconds: float) -> void:
	var sound: String = "door_close"
	if is_equal_approx(seconds, SLAM_SECONDS):
		sound = "slam_wood"
	elif opening:
		sound = "door_creak_open" if randf() < 0.5 else "door_open"
	Sfx.play_at(self, sound, _slam_zone.global_position, 0.0, 1.0, 35.0)


func _make_noise(radius: float) -> void:
	NoiseSystem.report(_slam_zone.global_position, radius, NoiseSystem.Kind.DOOR)


func _update_prompt() -> void:
	_interactable.prompt_key = "PROMPT_CLOSE" if is_open else "PROMPT_OPEN"
