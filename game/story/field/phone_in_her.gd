class_name PhoneInHer
extends Node
## Arman's phone inside her (docs/SCARES.md S7). In the calm of the corn, while she only walks behind them and listens, his ringtone
## sounds, dull, as through a body: it is where she is, on every machine, and breaks off just before she comes for anybody.
## Whoever dials his number (PhoneBook.ARMAN) in the corn makes it ring at once, and hears that nobody answers. No hit and no
## muzzle: the hunt is the peak. It changes nothing of what she does; it is one warning more.
##
## The host says when, everybody hears it from her body.

const NODE_NAME: String = "PhoneInHer"
const GROUP: StringName = &"arman_phone"
const ID: String = "phone_in_the_corn"
const TUNE: String = "phone_in_her"
## By itself from this metre of the track to that one: after the rule has been whispered, and over before she comes to listen.
const RINGS_FROM: float = 44.0
const RINGS_UNTIL: float = 84.0
## It only begins while she is no nearer than this, and is over as soon as she is this near (FieldHunt.closeness).
const CALM: float = 0.45
const OVER_AT: float = 0.86
## It rings so long when nothing happens (seconds: the tune once through and the first half again, to a rest in it), and
## whoever dials can have it so often.
const RINGS_FOR: float = 10.72
const CALLS: int = 3
## Somebody dials while she does not listen yet: the call waits for her so long.
const WAITS: float = 12.0
## Heard as it was made from so near, and from so far off no more (metres).
const UNIT: float = 15.0
const REACH: float = 70.0

var is_ringing: bool = false

var _ride: FieldRide
var _left: float = 0.0
var _called: float = 0.0
var _calls: int = 0
var _voice: AudioStreamPlayer3D


static func create(level: Node, ride: FieldRide) -> PhoneInHer:
	var made: PhoneInHer = PhoneInHer.new()
	# Named before it is added: it has RPCs.
	made.name = NODE_NAME
	made._ride = ride
	level.add_child(made)
	return made


func _ready() -> void:
	add_to_group(GROUP)
	_voice = AudioStreamPlayer3D.new()
	_voice.name = "ArmansPhone"
	_voice.stream = ScareSounds.loop(TUNE)
	_voice.volume_db = ScareSounds.loop_db(TUNE)
	_voice.unit_size = UNIT
	_voice.max_db = 6.0
	_voice.max_distance = REACH
	_voice.bus = AudioMix.SCARE
	_ride.cow.add_child(_voice)
	_voice.position = Vector3.UP * 1.6
	multiplayer.peer_connected.connect(_send_state)


## The node that has his phone, in the level of this one, or null.
static func near(node: Node) -> PhoneInHer:
	for found: Node in node.get_tree().get_nodes_in_group(GROUP) if node.is_inside_tree() else ([] as Array[Node]):
		if found is PhoneInHer and found.multiplayer == node.multiplayer:
			return found as PhoneInHer
	return null


## Every peer: a call to him gets through, for his phone is here in the corn.
func is_reached() -> bool:
	return _ride.is_on_the_way() and _ride.act in [FieldHunt.Act.SILENCE, FieldHunt.Act.LISTEN]


## Every peer: the one at this machine has dialled him, and it begins to ring.
func dial() -> void:
	if multiplayer.is_server():
		host_dial(multiplayer.get_unique_id())
	else:
		_request_dial.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _request_dial() -> void:
	host_dial(multiplayer.get_remote_sender_id())


## Host. False when nothing comes of it.
func host_dial(peer: int) -> bool:
	if not multiplayer.is_server() or not is_reached() or is_ringing or _called > 0.0 or _calls >= CALLS:
		return false
	if not _ride.everybody().any(func(player: Player) -> bool: return player.get_multiplayer_authority() == peer and not player.is_dead):
		return false
	_calls += 1
	_called = WAITS
	return true


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	_called = maxf(_called - delta, 0.0)
	var hunt: FieldHunt = _ride.hunt
	var listens: bool = _ride.is_on and not _ride.is_held and hunt != null and hunt.act == FieldHunt.Act.LISTEN and not hunt.is_away
	if is_ringing:
		_left -= delta
		if _left <= 0.0 or not listens or hunt.closeness >= OVER_AT:
			_apply_ring.rpc(false, 0.0)
		return
	if not listens or hunt.closeness > CALM:
		return
	if _called > 0.0 or _comes_by_itself():
		_called = 0.0
		_left = RINGS_FOR
		if not ScareDirector.has_been(ID):
			ScareDirector.tell(get_parent(), ID, ScareRhythm.Kind.ODD)
		_apply_ring.rpc(true, 0.0)


func _comes_by_itself() -> bool:
	if ScareDirector.has_been(ID):
		return false
	var living: Array[Player] = _ride.everybody().filter(func(player: Player) -> bool: return not player.is_dead)
	if living.is_empty():
		return false
	var first: float = _ride.spread(living).x
	return first >= RINGS_FROM and first <= RINGS_UNTIL


func _send_state(peer: int) -> void:
	if multiplayer.is_server() and is_ringing:
		_apply_ring.rpc_id(peer, true, RINGS_FOR - _left)


@rpc("authority", "call_local", "reliable")
func _apply_ring(on: bool, from: float) -> void:
	is_ringing = on
	if on:
		_voice.play(fposmod(from, maxf(_voice.stream.get_length(), 0.1)) if is_finite(from) else 0.0)
	else:
		# In the middle of a note: that is the warning.
		_voice.stop()
