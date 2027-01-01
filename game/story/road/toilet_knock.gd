class_name ToiletKnock
extends Node
## The door of the toilet is shut at first (docs/CHAPTER1_ALIVE.md 4.4). They knock, and Arman knocks back, to each of them once. They
## knock again: "Occupied! Jesus." They knock once more, and nobody answers. It is quiet. Then something is in there with him
## (ToiletScare): from outside one only hears it, the door stays shut to the frame until he bursts out of it. Whoever has gone in
## with him has it before their eyes.
##
## The host decides (RiversideStory ticks it); every peer hears the knocks and has the key at the door, outside. Nothing waits for
## them: with nobody at the door it goes on all the same.

const NODE_NAME: String = "ToiletKnock"
const PROMPT: String = "WC_KNOCK"
const OCCUPIED: Array = [["ARM", "WC_OCCUPIED"]]
## He knocks back so long after them (seconds), and one at a time.
const BACK_AFTER: float = 1.15
const SAYS_AFTER: float = 0.75
## Their own knocks are no closer together than this.
const APART: float = 0.7
## Nobody knocks for so long: he is not answering any more. And this is the longest it takes, whoever knocks.
const NOBODY_FOR: float = 4.0
const AT_MOST: float = 10.0
## The answer that does not come.
const SILENCE: float = 1.7
## Where the knuckles meet the door (over the ground, metres).
const HEIGHT: float = 1.45
const KNOCK: String = "wc_knock"
const BACK: String = "wc_knock_back"
const REACH: float = 26.0

## TAKEN: it is in there with him, and nobody answers.
enum Stage { BEFORE, SHUT, SILENT, TAKEN, OVER }

var stage: Stage = Stage.BEFORE
## Whether this place is behind the door, with him.
var is_within: Callable = func(_at: Vector3) -> bool: return false

var _door: Door
var _talk: Conversation
var _friend: RoadFriend
var _knocked_for: float = APART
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
		if multiplayer.is_server() and stage != Stage.BEFORE and stage != Stage.OVER:
			_apply_prompt.rpc_id(peer, true))


## Host: he is in there, and draws the door to behind him.
func begin() -> void:
	if stage != Stage.BEFORE or not multiplayer.is_server():
		return
	stage = Stage.SHUT
	_door.swing(false, _door.global_position)
	_door.lock(true)
	_apply_prompt.rpc(true)


## Host: the door is one like any other again.
func end() -> void:
	stage = Stage.OVER
	_apply_prompt.rpc(false)


## Host: until he does not answer any more, and it has been quiet for a moment (then true).
func tick(delta: float) -> bool:
	_clock += delta
	_knocked_for += delta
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
				stage = Stage.TAKEN
		Stage.TAKEN:
			return true
	return stage == Stage.TAKEN


## Host: this player knocks. Nothing answers any more in the silence and after it.
func host_knock(player: Player) -> void:
	if stage not in [Stage.SHUT, Stage.SILENT, Stage.TAKEN] or _next.is_valid() or _knocked_for < APART or is_within.call(player.global_position):
		return
	_quiet_for = 0.0
	_knocked_for = 0.0
	_apply_sound.rpc(KNOCK, 0.0)
	var peer: int = player.get_multiplayer_authority()
	if stage != Stage.SHUT:
		return
	if not _answered.has(peer):
		_answered[peer] = true
		_then(BACK_AFTER, func() -> void: _apply_sound.rpc(BACK, 0.0))
	elif not _has_said:
		_has_said = true
		_then(SAYS_AFTER, func() -> void: _talk.play(OCCUPIED, _friend.global_position))
	elif _talk.is_over():
		_be_silent()


func _then(seconds: float, does: Callable) -> void:
	_next = does
	_next_in = seconds


func _be_silent() -> void:
	stage = Stage.SILENT
	_clock = 0.0
	_next = Callable()
	_apply_hush.rpc()


# ---- every peer -------------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_prompt(knocks: bool) -> void:
	_door.knocks_with = PROMPT if knocks else ""
	# Whoever is in there with him has no key at the shut door.
	_door.says_nothing = knocks and Graybox.players(get_tree()).any(func(player: Player) -> bool:
		return player.multiplayer == multiplayer and player.is_multiplayer_authority() and is_within.call(player.global_position))


@rpc("authority", "call_local", "reliable")
func _apply_sound(sound: String, volume_db: float) -> void:
	if sound in [KNOCK, BACK] and is_finite(volume_db):
		AiSfx.play_at(self, sound, _door.middle() + Vector3.UP * (HEIGHT - Door.HANDLE_HEIGHT), clampf(volume_db, -30.0, 0.0), REACH)


## The answer that does not come.
@rpc("authority", "call_local", "reliable")
func _apply_hush() -> void:
	ScareKit.of(get_parent()).hush(ScareKit.HUSH_DOWN, SILENCE, 0.8)
