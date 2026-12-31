class_name ToiletKnock
extends Node
## The door of the toilet is shut at first (docs/CHAPTER1_ALIVE.md 4.4). They knock, and Arman knocks back, to each of them once. They
## knock again: "Occupied! Jesus." They knock once more, and nobody answers. It is quiet; then the door comes open by itself, a
## hand's breadth, and whoever looks in sees what is in there with him (ToiletScare).
##
## The host decides (RiversideStory ticks it); every peer hears the knocks and has the key at the door. Nothing waits for them: with
## nobody at the door it comes open all the same.

const NODE_NAME: String = "ToiletKnock"
const PROMPT: String = "WC_KNOCK"
const OCCUPIED: Array = [["ARM", "WC_OCCUPIED"]]
## He knocks back so long after them (seconds), and one at a time.
const BACK_AFTER: float = 1.15
const SAYS_AFTER: float = 0.75
const APART: float = 0.55
## Nobody knocks for so long: he is not answering any more. And this is the longest it takes, whoever knocks.
const NOBODY_FOR: float = 4.0
const AT_MOST: float = 10.0
## The answer that does not come, and how long the door takes for its hand's breadth.
const SILENCE: float = 1.7
const OPENS_FOR: float = 1.5
## Where the knuckles meet the door (over the ground, metres).
const HEIGHT: float = 1.45
const KNOCK: String = "wc_knock"
const BACK: String = "wc_knock_back"
const REACH: float = 26.0

enum Stage { BEFORE, SHUT, SILENT, OPENS, OVER }

var stage: Stage = Stage.BEFORE

var _door: Door
var _talk: Conversation
var _friend: RoadFriend
## Whom he has knocked back to.
var _answered: Dictionary[int, bool] = {}
var _has_said: bool = false
## What he does next, and in how long.
var _next: Callable = Callable()
var _next_in: float = 0.0
var _quiet_for: float = 0.0
var _clock: float = 0.0


static func create(level: Node, door: Door, friend: RoadFriend, talk: Conversation) -> ToiletKnock:
	var made: ToiletKnock = ToiletKnock.new()
	# Named before it is added: it has RPCs.
	made.name = NODE_NAME
	made._door = door
	made._friend = friend
	made._talk = talk
	level.add_child(made)
	door.knocked.connect(made.host_knock)
	return made


func _ready() -> void:
	multiplayer.peer_connected.connect(func(peer: int) -> void:
		if multiplayer.is_server() and stage == Stage.SHUT:
			_apply_knocker.rpc_id(peer, true))


## Host: he is in there, and draws the door to behind him.
func begin() -> void:
	if stage != Stage.BEFORE or not multiplayer.is_server():
		return
	stage = Stage.SHUT
	_door.swing(false, _door.global_position)
	_door.lock(true)
	_apply_knocker.rpc(true)


## Host: until the door stands ajar (then true). `share`: how far it comes open; `out_from`: a place inside, it opens away from it.
func tick(delta: float, share: float, out_from: Vector3) -> bool:
	_clock += delta
	match stage:
		Stage.SHUT:
			_quiet_for += delta
			if _clock >= AT_MOST:
				_be_silent()
			elif _next.is_valid():
				_next_in -= delta
				if _next_in <= 0.0:
					var does: Callable = _next
					_next = Callable()
					does.call()
			elif _quiet_for >= NOBODY_FOR and _talk.is_over():
				_be_silent()
		Stage.SILENT:
			if _clock >= SILENCE:
				stage = Stage.OPENS
				_clock = 0.0
				_door.come_open(share, out_from, OPENS_FOR)
		Stage.OPENS:
			if _clock >= OPENS_FOR * 0.6:
				stage = Stage.OVER
	return stage == Stage.OVER


## Host: this player knocks.
func host_knock(player: Player) -> void:
	if stage != Stage.SHUT or _next.is_valid():
		return
	_quiet_for = 0.0
	_apply_sound.rpc(KNOCK, 0.0)
	var peer: int = player.get_multiplayer_authority()
	if not _answered.has(peer):
		_answered[peer] = true
		_then(BACK_AFTER, func() -> void: _apply_sound.rpc(BACK, 0.0))
	elif not _has_said:
		_has_said = true
		_then(SAYS_AFTER, func() -> void: _talk.play(OCCUPIED, _friend.global_position))
	else:
		_be_silent()


func _then(seconds: float, does: Callable) -> void:
	_next = does
	_next_in = seconds


func _be_silent() -> void:
	stage = Stage.SILENT
	_clock = 0.0
	_next = Callable()
	_apply_knocker.rpc(false)
	_apply_hush.rpc()


# ---- every peer -------------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_knocker(on: bool) -> void:
	_door.knocks_with = PROMPT if on else ""


@rpc("authority", "call_local", "reliable")
func _apply_sound(sound: String, volume_db: float) -> void:
	if sound in [KNOCK, BACK] and is_finite(volume_db):
		AiSfx.play_at(self, sound, _door.middle() + Vector3.UP * (HEIGHT - Door.HANDLE_HEIGHT), clampf(volume_db, -30.0, 0.0), REACH)


## The answer that does not come.
@rpc("authority", "call_local", "reliable")
func _apply_hush() -> void:
	ScareKit.of(get_parent()).hush(ScareKit.HUSH_DOWN, SILENCE, 0.8)
