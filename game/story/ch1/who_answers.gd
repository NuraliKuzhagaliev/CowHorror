class_name WhoAnswers
extends Node
## Who of them answers Arman, and who has been quiet the whole evening: every ring of a bell and every time somebody is heard on the
## microphone counts. In the steppe he chooses his words by it ("You always answer" or "You've been quiet all the way", TuesdayTalk).
##
## The host listens in both levels; what it has heard goes on into the next one (static, by hero).

const NODE_NAME: String = "WhoAnswers"
## Somebody who speaks is counted once in so long (ms): a sentence is one answer.
const VOICE_EVERY: int = 4000
## Who has answered so often answers always.
const ALWAYS_FROM: int = 2
const MOST: int = 999

## Hero (PlayerRegistry.CHARACTERS) -> how often.
static var _heard: Dictionary[int, int] = {}

var _spoke_at: Dictionary[int, int] = {}


static func create(level: Node, bell: ArmanBell) -> WhoAnswers:
	var made: WhoAnswers = WhoAnswers.new()
	made.name = NODE_NAME
	bell.rung.connect(func(peer: int, _voice: BikeBell.Voice) -> void: made._count(peer))
	level.add_child(made)
	return made


func _ready() -> void:
	if NoiseSystem.current != null:
		NoiseSystem.current.noise_made.connect(_on_noise)


## A new evening.
static func forget() -> void:
	_heard.clear()


static func answers_always(hero: int) -> bool:
	return _heard.get(hero, 0) >= ALWAYS_FROM


static func state() -> Dictionary:
	var out: Dictionary = {}
	for hero: int in _heard:
		out[str(hero)] = _heard[hero]
	return out


## From a save: only heroes there are, and sensible numbers.
static func restore(saved: Variant) -> void:
	_heard.clear()
	if not saved is Dictionary:
		return
	for hero: int in PlayerRegistry.CHARACTERS.size():
		var times: Variant = (saved as Dictionary).get(str(hero))
		if times is int or times is float and is_finite(times as float):
			_heard[hero] = clampi(int(times), 0, MOST)


func _on_noise(_at: Vector3, _radius: float, kind: NoiseSystem.Kind, peer: int) -> void:
	if kind != NoiseSystem.Kind.VOICE:
		return
	var now: int = GameClock.msec()
	if now - _spoke_at.get(peer, -VOICE_EVERY) >= VOICE_EVERY:
		_spoke_at[peer] = now
		_count(peer)


func _count(peer: int) -> void:
	for player: Player in Graybox.players(get_tree()):
		if player.get_multiplayer_authority() == peer:
			_heard[player.character] = mini(_heard.get(player.character, 0) + 1, MOST)
			return
