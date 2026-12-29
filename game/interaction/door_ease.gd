class_name DoorEase
extends Node
## A door opened with the breath held: the use button is kept down, the hand stays on the handle, and the leaf comes a
## finger at a time without a sound that anybody hunts by. Let go and it stays where it is, and one looks through the
## crack. Every old door has one place, always the same, where it wants to cry: before it the wood tightens and trembles
## in the hand. Let go there for a moment, go on, and it stays silent, and from then on for good; pull it through and the
## house hears it. The host moves the leaf and sends where it is; the others glide after it. A child of its Door.

## What the hand does: lets go, goes on as it went (a shut door opens, a wide one is drawn to), pushes the leaf away from
## the body, draws it towards the body.
enum Way { LET_GO, ON, PUSH, DRAW }

## Radians a second: a body gets through after a second and a half. Low down on one's knees it goes a little better.
const SPEED: float = 0.55
const SPEED_CROUCHED: float = 0.72
## Where it wants to cry (shares of the whole way), how long before that it tightens (radians), and how much slower the
## leaf comes there: that leaves some 0.6 seconds to let go.
const CRIES_FROM: float = 0.24
const CRIES_TO: float = 0.6
const TIGHT: float = deg_to_rad(6.0)
const TIGHT_PACE: float = 0.3
## The hand has to rest so long before the wood gives in (seconds).
const REST: float = 0.25
## How far the leaf trembles in the hand (radians).
const TREMBLE: float = deg_to_rad(0.5)
## How far hunters hear it (metres): coming slowly, and crying.
const NOISE: float = 1.5
const NOISE_EVERY: float = 0.5
const CRY_NOISE: float = 9.0
## The handle is out of the hand further than this from the body (metres, flat).
const REACH: float = 2.1
const SEND_EVERY: int = 3
## Guests: how much faster than the leaf they go after it.
const GLIDE: float = 1.5
const MSG_HOLD: String = "FEEL_MSG_DOOR_HOLD"
const MSG_TIGHT: String = "FEEL_MSG_DOOR_TIGHT"

## Own player: what they have been told already, once each.
static var _told: Dictionary[String, bool] = {}

## Every peer: it trembles in the hand, just before the place where it cries.
var is_tight: bool = false

var _door: Door
var _use: Interactable
## Every peer: which hold of the leaf goes on (0: none), so that a late word of an older one is not believed.
var _hold: int = 0
## Every peer: where the leaf is, off its frame (radians, signed). Guests: where the host has it.
var _leaf: float = 0.0
var _wanted: float = 0.0
var _clock: float = 0.0
## Host: whose hand it is, what it does, whether the leaf was being shut, and what this door has been taught.
var _hand: Player
var _way: Way = Way.LET_GO
var _is_shutting: bool = false
var _is_quiet: bool = false
var _holds: int = 0
var _rested_from: int = 0
var _ticks: int = 0
var _noise_in: float = 0.0


static func create(door: Door, use: Interactable) -> DoorEase:
	var made: DoorEase = DoorEase.new()
	made.name = "Ease"
	made._door = door
	made._use = use
	use.eases = true
	use.eased.connect(made._on_eased)
	return made


func _ready() -> void:
	set_physics_process(false)


## Where this door cries, off its frame (radians): told by its name, so the same on every visit.
func cry_at() -> float:
	return Door.OPEN_ANGLE * lerpf(CRIES_FROM, CRIES_TO, (String(_door.name).hash() % 1000) / 999.0)


func is_held() -> bool:
	return _hold != 0


## Host: whether this player's hand can have the leaf now.
func may_hold(player: Player) -> bool:
	if not player.has_free_hands() or player.vehicle != null:
		return false
	var way: Vector3 = _door.global_transform * Vector3(Door.PANEL_LENGTH - Door.HANDLE_IN, 0.0, 0.0) - player.global_position
	return Vector2(way.x, way.z).length() <= REACH and absf(way.y) < Door.HANDLE_HEIGHT


## Host: a player's hand takes the leaf, moves it another way, or lets it go. Whoever has it first has it.
func _on_eased(player: Player, way: int) -> void:
	if not multiplayer.is_server():
		return
	if way == Way.LET_GO:
		if is_held() and _hand == player:
			let_go()
		return
	if is_held() and is_instance_valid(_hand):
		if _hand == player:
			_way = way as Way
		return
	if not may_hold(player):
		return
	if _door.is_locked:
		_door.refuse(player)
		return
	_hand = player
	_way = way as Way
	_holds += 1
	_noise_in = 0.0
	_begin.rpc(_holds)
	_is_shutting = absf(_leaf) >= Door.WIDE_FROM or (_is_shutting and not is_zero_approx(_leaf))
	var has_rested: bool = Engine.get_physics_frames() - _rested_from >= roundi(REST * Engine.physics_ticks_per_second)
	if has_rested and _tightens(_leaf, _goal()):
		_is_quiet = true


## Host: the leaf stays where it is.
func let_go() -> void:
	if not is_held():
		return
	_hand = null
	_way = Way.LET_GO
	_rested_from = Engine.get_physics_frames()
	_end.rpc(_leaf)


## Host: whoever joins while a hand is at it sees the leaf go on with it.
func send_state(peer_id: int) -> void:
	if is_held():
		_begin.rpc_id(peer_id, _hold)


## Every peer: the door is swung or thrown: no hand holds it any more.
func drop() -> void:
	_hold = 0
	_hand = null
	_show_tight(false)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_clock += delta
	if not multiplayer.is_server():
		_leaf = move_toward(_leaf, _wanted, SPEED_CROUCHED * GLIDE * delta)
		if not is_held() and is_equal_approx(_leaf, _wanted):
			set_physics_process(false)
	elif is_held():
		_move(delta)
	if is_held() or not multiplayer.is_server():
		_door.hold_leaf(_leaf, _tremble())


func _tremble() -> float:
	return TREMBLE * sin(_clock * 67.0) * (0.6 + 0.4 * sin(_clock * 23.0)) if is_tight else 0.0


## Host, one step with a hand on it.
func _move(delta: float) -> void:
	# Whoever has left the game is gone already: not to be put into a variable.
	if not is_instance_valid(_hand) or _door.is_locked or not may_hold(_hand):
		let_go()
		return
	var goal: float = _goal()
	var tight: bool = _tightens(_leaf, goal)
	var is_low: bool = (_hand.get_node(^"Sync") as PlayerSync).net_crouched
	var speed: float = (SPEED_CROUCHED if is_low else SPEED) * (TIGHT_PACE if tight else 1.0)
	var next: float = move_toward(_leaf, goal, speed * delta)
	if is_equal_approx(next, _leaf) or _door.leaf_meets_somebody(_leaf, next):
		_show_tight(false)
		_send()
		return
	if tight and _passes(_leaf, next):
		_cry.rpc()
		NoiseSystem.report(_middle(), CRY_NOISE, NoiseSystem.Kind.DOOR, _hand.get_multiplayer_authority())
	_noise_in -= delta
	if _noise_in <= 0.0:
		_noise_in = NOISE_EVERY
		NoiseSystem.report(_middle(), NOISE, NoiseSystem.Kind.DOOR, _hand.get_multiplayer_authority())
	if is_zero_approx(next):
		_hear("latch_soft", -6.0)
	_leaf = next
	_show_tight(tight)
	_send()


## Host: where the hand wants the leaf. It never goes through its frame to the other side in one hold.
func _goal() -> float:
	var side: float = _door.side_of(_hand.global_position)
	var goal: float
	match _way:
		Way.PUSH:
			goal = side * Door.OPEN_ANGLE
		Way.DRAW:
			goal = -side * Door.OPEN_ANGLE if not is_zero_approx(_leaf) else 0.0
		_:
			goal = 0.0 if _is_shutting else (side if is_zero_approx(_leaf) else signf(_leaf)) * Door.OPEN_ANGLE
	if not is_zero_approx(_leaf) and signf(goal) != signf(_leaf):
		goal = 0.0
	if _way != Way.ON:
		_is_shutting = is_zero_approx(goal)
	return goal


## Whether it is just before the place where it cries, on the way to `goal`.
func _tightens(leaf: float, goal: float) -> bool:
	if _is_quiet:
		return false
	var ahead: float = cry_at() - absf(leaf) if absf(goal) > absf(leaf) else absf(leaf) - cry_at()
	return ahead > 0.0 and ahead <= TIGHT


func _passes(before: float, after: float) -> bool:
	return (absf(before) < cry_at()) != (absf(after) < cry_at())


func _send() -> void:
	_ticks += 1
	if _ticks % SEND_EVERY == 0:
		_go_on.rpc(_hold, _leaf, is_tight)


@rpc("authority", "call_local", "reliable")
func _begin(hold: int) -> void:
	_hold = hold
	_door.halt()
	_leaf = _door.lean()
	_wanted = _leaf
	if is_zero_approx(_leaf):
		_hear("latch_soft", -6.0)
	set_physics_process(true)


@rpc("authority", "call_remote", "unreliable_ordered")
func _go_on(hold: int, leaf: float, tight: bool) -> void:
	if hold != _hold or not is_finite(leaf):
		return
	if is_zero_approx(leaf) and not is_zero_approx(_wanted):
		_hear("latch_soft", -6.0)
	_wanted = leaf
	_show_tight(tight)


@rpc("authority", "call_local", "reliable")
func _end(leaf: float) -> void:
	if not is_held():
		# Whoever has not seen it begin goes from where the leaf stands here.
		_leaf = _door.lean()
	_hold = 0
	_wanted = leaf
	_show_tight(false)
	if multiplayer.is_server():
		_door.hold_leaf(leaf)
	set_physics_process(not multiplayer.is_server())


@rpc("authority", "call_local", "reliable")
func _cry() -> void:
	WorldSfx.play_at(_door, "lib:door_creak_open", _middle(), 1.0, 0.92, Door.SOUND_REACH)


func _show_tight(tight: bool) -> void:
	if tight and not is_tight:
		_hear("wood_tighten", -2.0)
	is_tight = tight
	_use.trembles = tight


func _hear(sound: String, volume_db: float) -> void:
	WorldSfx.play_at(_door, sound, _door.global_transform * Vector3(Door.PANEL_LENGTH - Door.HANDLE_IN, Door.HANDLE_HEIGHT, 0.0), volume_db, 1.0, 7.0)


func _middle() -> Vector3:
	return _door.global_transform * Vector3(Door.PANEL_LENGTH / 2.0, Door.HANDLE_HEIGHT, 0.0)


## Own player: after the first old door pulled open with a bang, and at the first one that trembles, a word on what the
## hand can do.
static func tell(player: Player, target: Interactable) -> void:
	var door: Door = target.get_parent().get_parent() as Door
	if door == null or door.is_locked or door.is_open and not target.trembles:
		return
	var key: String = MSG_TIGHT if target.trembles else MSG_HOLD
	if _told.has(key):
		return
	_told[key] = true
	player.message_requested.emit(player.tr(key) % ControlBindings.label_of(&"interact") if key == MSG_HOLD else key)
