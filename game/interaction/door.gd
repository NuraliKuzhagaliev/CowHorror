class_name Door
extends Node3D
## A hinged door: E opens and closes it, sprinting into it slams it open.
## The node's origin is the hinge; the panel extends along +X.
## The host decides; every peer plays the same swing. A locked one gives a little under the hand and rattles, and says why
## it stays shut; one that somebody stands behind bumps against them. An old wooden one can also be eased open (DoorEase).

## Every peer: it has been locked or opened.
signal locked_changed(locked: bool)
## Host: somebody has knocked at it (`knocks_with`).
signal knocked(player: Player)

enum Leaf { WOOD, GLASS, FRIDGE, CAGE }

const OPEN_ANGLE: float = deg_to_rad(100.0)
const OPEN_SECONDS: float = 0.5
const SLAM_SECONDS: float = 0.15
## The farmer who hunts nobody opens it like anybody would, only heavier.
const CALM_SECONDS: float = 0.9
## A hand needs this long to take the handle before the door moves.
const HAND_SECONDS: float = 0.16
## A door worked by hand: how long it swings, and how far it has come (shares) after the slow part, while the hand is on
## the handle. The rest, where nobody standing there could reach the handle, goes by itself and faster.
const BY_HAND_SECONDS: float = 0.66
const HAND_SHARE: float = 0.22
const HAND_TIME: float = 0.52
## The middle of a handle's bar from the door's free edge, and its height.
const HANDLE_IN: float = 0.14
const HANDLE_HEIGHT: float = 1.0
## A locked leaf gives so much under the hand (radians), and one with somebody behind it comes so much of its way.
const JOLT: float = deg_to_rad(1.6)
const JOLT_SECONDS: float = 0.07
const BUMP_SHARE: float = 0.16
const BUMP_SECONDS: float = 0.16
const MSG_LOCKED: String = "MSG_LOCKED"
const MSG_IN_THE_WAY: String = "MSG_DOOR_IN_THE_WAY"
## What a leaf sounds like: when it gives, when it stands open, when it starts to shut, when it is shut.
const SOUNDS: Dictionary[Leaf, Array] = {
	Leaf.WOOD: ["lib:door_open", "", "lib:door_creak_close", "lib:door_close"], Leaf.GLASS: ["glass_door_open", "", "", "glass_door_shut"],
	Leaf.FRIDGE: ["fridge_open", "", "", "fridge_shut"], Leaf.CAGE: ["cage_swing", "", "cage_swing", "lib:slam_metal"],
}
## The thud in the recording of a shut wooden door comes this late: it is started so much before the end of the swing.
const THUD_LATE: float = 0.14
const SOUND_REACH: float = 35.0
## Speed towards the door needed to slam it.
const SLAM_SPEED: float = 3.0
const PANEL_LENGTH: float = 0.98
const PLAYER_RADIUS: float = 0.3
## A slam request from further away than this is ignored.
const MAX_SLAM_DISTANCE: float = 3.0

## A leaf that a hand has left this far off its frame stands open; from here on wide enough for a body (radians).
const AJAR_FROM: float = deg_to_rad(8.0)
const WIDE_FROM: float = deg_to_rad(60.0)

const GROUP: StringName = &"doors"

@export var is_locked: bool = false
## Why it stays shut, for whoever tries it (a translation key).
@export var locked_message: String = MSG_LOCKED
@export var leaf: Leaf = Leaf.WOOD
## Whether a monster that walks into this door when it is locked may break it. False for puzzle,
## code-lock and key doors: the farmer must not bypass a puzzle (docs/MECHANICS_AUDIT.md MA-19).
@export var breakable_by_monsters: bool = true

## What a hand takes this door by. Doors hung from a map get theirs from MapDoors.
@export var handles: DoorHandle.Kind = DoorHandle.Kind.LEVER

## A door that swings only one way, wherever one stands (a fridge): 1 to the side of its -Z, -1 to its +Z, 0 away from
## whoever opens it. Nobody runs such a door open.
@export_range(-1, 1) var swings_only: int = 0

var is_open: bool = false
## A hand has left it standing at a crack: too narrow for a body, and the next tap swings it the rest of the way.
var is_ajar: bool = false
## Whether it glows under the eyes; not while its glass has something to show.
var glows: bool = true
## Every peer: the prompt for knocking at it, while that is all one can do with it; "": it is a door like any other.
var knocks_with: String = "":
	set(value):
		knocks_with = value
		if _interactable != null:
			# With the knuckles where one looks, not by the handle.
			_interactable.eases = easing != null and value == ""
			_interactable.hand = &"interact" if value != "" else &""
		_update_prompt()
## Every peer: nothing is offered here now, though it can be touched.
var says_nothing: bool = false:
	set(value):
		says_nothing = value
		_update_prompt()
## Null for what is only swung (glass, a fridge, a cage).
var easing: DoorEase

var _tween: Tween
var _closed_angle: float = 0.0
var _target_angle: float = 0.0

@onready var _interactable: Interactable = %Interactable
@onready var _slam_zone: Area3D = %SlamZone


func _ready() -> void:
	_closed_angle = rotation.y
	_target_angle = _closed_angle
	add_to_group(&"stateful")
	add_to_group(GROUP)
	_interactable.interacted.connect(_on_interacted)
	if find_children("*", "DoorHandle", true, false).is_empty():
		var half: float = ((get_node(^"Panel/CollisionShape3D") as CollisionShape3D).shape as BoxShape3D).size.z / 2.0
		add_handles(Vector3(PANEL_LENGTH - HANDLE_IN, HANDLE_HEIGHT, 0.0), half, half)
	if leaf == Leaf.WOOD and swings_only == 0:
		easing = DoorEase.create(self, _interactable)
		add_child(easing)
	_update_prompt()
	multiplayer.peer_connected.connect(_send_state)


## A handle on each side of the panel: `at` in the door's own space (x from the hinge), the panel's faces `front` (+Z) and
## `back` (-Z) of it.
func add_handles(at: Vector3, front: float, back: float) -> void:
	var panel: Node3D = get_node(^"Panel") as Node3D
	var off: float = DoorHandle.STAND_OFF if handles != DoorHandle.Kind.BAR else 0.0
	for way: float in [1.0, -1.0]:
		# The hinge lies towards -X of the door: on the far side, turned about, towards the handle's +X.
		var handle: DoorHandle = DoorHandle.make(handles, -way)
		handle.name = "HandleFront" if way > 0.0 else "HandleBack"
		var out: float = front + off if way > 0.0 else -back - off
		handle.transform = Transform3D(Basis(Vector3.UP, 0.0 if way > 0.0 else PI), at + Vector3(0.0, 0.0, out) - panel.position)
		panel.add_child(handle)
		PsxMaterial.apply_to(handle)


func _physics_process(_delta: float) -> void:
	if is_wide() or is_locked or swings_only != 0 or (_tween != null and _tween.is_running()):
		return
	for body: Node3D in _slam_zone.get_overlapping_bodies():
		var player: Player = body as Player
		# Each peer watches its own player, so a slam does not wait for the network.
		if player == null or not player.is_multiplayer_authority():
			continue
		if player.is_sprinting and _gives_way_to(player) and _is_running_at_door(player):
			if multiplayer.is_server():
				_set_open(player, SLAM_SECONDS)
			else:
				_request_slam.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _request_slam() -> void:
	if not multiplayer.is_server() or is_wide() or is_locked:
		return
	var sender: int = multiplayer.get_remote_sender_id()
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player == null or player.get_multiplayer_authority() != sender:
			continue
		if may_slam(player) and _gives_way_to(player):
			_set_open(player, SLAM_SECONDS)


## Host: whether this player may slam this door now (MA-38): alive, really sprinting (the host copy
## of the player carries the replicated flag), on foot and within reach of the door. Pure of RPC.
func may_slam(player: Player) -> bool:
	if player.is_dead or not player.is_sprinting or player.vehicle != null or player.hiding.is_in_spot():
		return false
	return player.global_position.distance_to(_slam_zone.global_position) <= MAX_SLAM_DISTANCE


## Open, and wide enough for a body.
func is_wide() -> bool:
	return is_open and not is_ajar


## A leaf that stands at a crack towards somebody cannot be run open by them.
func _gives_way_to(player: Player) -> bool:
	return not is_ajar or signf(lean()) == side_of(player.global_position)


## How far the leaf stands off its frame (radians, signed).
func lean() -> float:
	return angle_difference(_closed_angle, rotation.y)


## The side of the shut door a place is on: 1 before its +Z, -1 before its -Z. Pushed from there it swings that way.
func side_of(point: Vector3) -> float:
	return 1.0 if _to_closed_space(point).z >= 0.0 else -1.0


## Every peer: whatever swing goes on ends where it is.
func halt() -> void:
	if _tween != null:
		_tween.kill()


## Every peer: a hand has the leaf so far off its frame (DoorEase); `shake` is only seen.
func hold_leaf(off: float, shake: float = 0.0) -> void:
	_target_angle = _closed_angle + off
	rotation.y = _target_angle + shake
	is_open = absf(off) >= AJAR_FROM
	is_ajar = is_open and absf(off) < WIDE_FROM
	_update_prompt()


func get_state() -> Dictionary:
	return {"open": is_open, "locked": is_locked, "angle": _target_angle}


## Host only: every peer sets the door as the snapshot had it.
func set_state(state: Dictionary) -> void:
	_apply_locked_quietly.rpc(str(state.get("locked", is_locked)) == "true")
	_apply_state.rpc(str(state.get("open", false)) == "true", (float(state["angle"]) if state.get("angle") is float or state.get("angle") is int else _closed_angle), 0.0)


## A restored save puts the lock back without the click of a key turning.
@rpc("authority", "call_local", "reliable")
func _apply_locked_quietly(locked: bool) -> void:
	is_locked = locked
	locked_changed.emit(locked)


@rpc("authority", "call_local", "reliable")
func _apply_locked(locked: bool) -> void:
	if is_locked and not locked:
		Sfx.play_at(self, "door_unlock", _slam_zone.global_position, 0.0, 1.0, 20.0)
	is_locked = locked
	locked_changed.emit(locked)


## Brings a newly connected peer up to date.
func _send_state(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply_locked_quietly.rpc_id(peer_id, is_locked)
		_apply_state.rpc_id(peer_id, is_open, _target_angle, 0.0)
		if easing != null:
			easing.send_state(peer_id)


@rpc("authority", "call_local", "reliable")
func _apply_state(open: bool, angle: float, seconds: float, by_hand: bool = false, hand_wait: float = HAND_SECONDS) -> void:
	if easing != null:
		easing.drop()
	is_open = open
	_target_angle = angle
	is_ajar = open and easing != null and is_zero_approx(seconds) and absf(angle_difference(_closed_angle, angle)) < WIDE_FROM
	_update_prompt()
	halt()
	if is_zero_approx(seconds):
		rotation.y = angle
		return
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var is_slam: bool = is_equal_approx(seconds, SLAM_SECONDS)
	var length: float = BY_HAND_SECONDS if by_hand else seconds
	if by_hand and hand_wait > 0.0:
		_tween.tween_interval(minf(hand_wait, HAND_SECONDS))
	_tween.tween_callback(_play_start.bind(open, is_slam))
	var from: float = rotation.y
	var way: Callable = func(time: float) -> void: rotation.y = lerpf(from, angle, time if is_slam else swing_share(time, open))
	_tween.tween_method(way, 0.0, 1.0, length)
	if not open and not is_slam:
		_tween.parallel().tween_callback(_hear.bind(3)).set_delay(maxf(length - THUD_LATE, 0.0))


## How far a door worked by hand has swung (0 to 1) at a share of its time: pushed slowly and then let go when it opens;
## when it shuts it comes quickly to where the hand catches it and is drawn shut slowly.
static func swing_share(time: float, opening: bool) -> float:
	if not opening:
		return 1.0 - swing_share(1.0 - time, true)
	if time <= HAND_TIME:
		return HAND_SHARE * pow(time / HAND_TIME, 2.0)
	# On at the same speed, to a soft stop.
	var rest: float = 1.0 - HAND_TIME
	var speed: float = 2.0 * HAND_SHARE / HAND_TIME * rest
	var part: float = (time - HAND_TIME) / rest
	return hermite(HAND_SHARE, speed, 1.0, 0.0, part)


## A curve from `a` to `b` with the slopes `out` and `into` at its ends.
static func hermite(a: float, out: float, b: float, into: float, t: float) -> float:
	var t2: float = t * t
	var t3: float = t2 * t
	return a * (2.0 * t3 - 3.0 * t2 + 1.0) + out * (t3 - 2.0 * t2 + t) + b * (3.0 * t2 - 2.0 * t3) + into * (t3 - t2)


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
	if knocks_with != "":
		knocked.emit(player)
		return
	if is_locked:
		refuse(player)
		return
	if is_wide():
		if _is_swing_blocked():
			player.show_message(MSG_IN_THE_WAY)
			_apply_refused.rpc(lerp_angle(rotation.y, _closed_angle, BUMP_SHARE), BUMP_SECONDS, true)
			return
		_apply_state.rpc(false, _closed_angle, OPEN_SECONDS, true, _hand_wait())
		_make_noise(NoiseSystem.DOOR_RADIUS)
	else:
		_open_away_from(player.global_position, OPEN_SECONDS, true)


## The hand may have been on its way since the button went down.
func _hand_wait() -> float:
	return maxf(HAND_SECONDS - _interactable.head_start, 0.0)


## Host: it is locked: it gives a little under this player's hand, and says why.
func refuse(player: Player) -> void:
	player.show_message(locked_message)
	_apply_refused.rpc(rotation.y + JOLT * (signf(_to_closed_space(player.global_position).z) if swings_only == 0 else float(swings_only)), JOLT_SECONDS, false)


## Every peer: it does not give way: it goes a little and comes back. `bumps`: against somebody, else against its lock.
@rpc("authority", "call_local", "reliable")
func _apply_refused(as_far_as: float, seconds: float, bumps: bool) -> void:
	if _tween != null and _tween.is_running():
		return
	var from: float = rotation.y
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_interval(HAND_SECONDS)
	if not bumps:
		var rattle: String = "door_shove" if leaf == Leaf.WOOD else "lib:door_locked"
		_tween.tween_callback(func() -> void: WorldSfx.play_at(self, rattle, _slam_zone.global_position, -4.0, 1.0, 14.0))
	_tween.tween_property(self, "rotation:y", as_far_as, seconds)
	if bumps:
		_tween.tween_callback(func() -> void: WorldSfx.play_at(self, "body_thud", _slam_zone.global_position, -6.0, 1.0, 14.0))
	_tween.tween_property(self, "rotation:y", from, seconds * 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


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


## Whether a leaf that goes from one place to the next (radians off its frame) comes against a player.
func leaf_meets_somebody(from: float, to: float) -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var local: Vector3 = _to_closed_space((node as Node3D).global_position)
		var distance: float = Vector2(local.x, local.z).length()
		if distance > PANEL_LENGTH + PLAYER_RADIUS or absf(local.y) > HANDLE_HEIGHT:
			continue
		var stands: float = atan2(-local.z, local.x)
		var gap: float = absf(angle_difference(to, stands))
		if gap < asin(minf(PLAYER_RADIUS / maxf(distance, 0.001), 1.0)) and gap < absf(angle_difference(from, stands)):
			return true
	return false


## Host only: a story opens or shuts the door, swinging away from `from`.
func swing(open: bool, from: Vector3, seconds: float = OPEN_SECONDS) -> void:
	if not multiplayer.is_server() or (is_wide() if open else not is_open):
		return
	if open:
		_open_away_from(from, seconds)
	else:
		_apply_state.rpc(false, _closed_angle, seconds)


## Host only: an open door is drawn to, or thrown wide, on the side it stands open to: this share (0 to 1) of all the way.
func hold_at(share: float, seconds: float) -> void:
	if multiplayer.is_server() and is_open:
		var side: float = signf(angle_difference(_closed_angle, _target_angle))
		_apply_state.rpc(true, _closed_angle + side * OPEN_ANGLE * clampf(share, 0.0, 1.0), seconds)


## Host only: a shut door comes open by itself, this share (0 to 1) of all the way, away from a place.
func come_open(share: float, from: Vector3, seconds: float) -> void:
	if multiplayer.is_server() and not is_open:
		var side: float = signf(_to_closed_space(from).z)
		_apply_state.rpc(true, _closed_angle + OPEN_ANGLE * (side if side != 0.0 else 1.0) * clampf(share, 0.0, 1.0), seconds)


## The middle of the way through it, at the height of its handle (world).
func middle() -> Vector3:
	return _slam_zone.global_position


## Host only: a story locks the door against the players, or lets them in again.
func lock(on: bool) -> void:
	if multiplayer.is_server():
		_apply_locked_quietly.rpc(on)


## Host only: a monster pushes the door open from where it stands. A locked door gives way only
## to one that breaks doors, loudly. `calmly`: by its handle, not thrown. Returns whether the door is now open.
func monster_open(from: Vector3, breaks: bool, calmly: bool = false) -> bool:
	if not multiplayer.is_server():
		return false
	if is_wide():
		return true
	if is_locked and not breaks:
		return false
	var is_calm: bool = calmly and not is_locked
	if is_locked:
		_apply_locked.rpc(false)
	_open_away_from(from, CALM_SECONDS if is_calm else SLAM_SECONDS)
	return true


## Opens away from the player.
func _set_open(player: Player, seconds: float) -> void:
	_open_away_from(player.global_position, seconds)


func _open_away_from(point: Vector3, seconds: float, by_hand: bool = false) -> void:
	var side: float = signf(_to_closed_space(point).z)
	if swings_only != 0:
		side = swings_only
	elif is_ajar:
		# On the way it stands already.
		side = signf(lean())
	var angle: float = _closed_angle + OPEN_ANGLE * (side if side != 0.0 else 1.0)
	_apply_state.rpc(true, angle, seconds, by_hand, _hand_wait())
	var is_slam: bool = is_equal_approx(seconds, SLAM_SECONDS)
	_make_noise(NoiseSystem.SLAM_RADIUS if is_slam else NoiseSystem.DOOR_RADIUS)


## The crash of a door that is thrown, else what its leaf sounds like when it gives; the thud comes at the end.
func _play_start(opening: bool, is_slam: bool) -> void:
	if is_slam:
		Sfx.play_at(self, "slam_metal" if leaf == Leaf.CAGE else "slam_wood", _slam_zone.global_position, 0.0, 1.0, SOUND_REACH)
	elif opening and leaf == Leaf.WOOD and randf() < 0.5:
		Sfx.play_at(self, "door_creak_open", _slam_zone.global_position, 0.0, 1.0, SOUND_REACH)
	else:
		_hear(0 if opening else 2)


func _hear(which: int) -> void:
	WorldSfx.play_at(self, str(SOUNDS[leaf][which]), _slam_zone.global_position, -8.0 if which == 2 else 0.0, 1.0, SOUND_REACH)


func _make_noise(radius: float) -> void:
	NoiseSystem.report(_slam_zone.global_position, radius, NoiseSystem.Kind.DOOR)


func _update_prompt() -> void:
	if _interactable == null:
		return
	if says_nothing:
		_interactable.prompt_key = ""
	else:
		_interactable.prompt_key = knocks_with if knocks_with != "" else "PROMPT_CLOSE" if is_wide() else "PROMPT_OPEN"
