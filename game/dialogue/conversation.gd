class_name Conversation
extends RefCounted
## Host: plays the talks of a scene line after line (a table of beats, see `ChapterOneTalks`), each when the one before has
## been typed and read. Who speaks depends on who is in the game, so there is never a pause for somebody who is not.
##
## A beat is [who, key] or [who, key, seconds of silence before it]. `who`:
##  - "ARM" the friend, "CSH" the cashier;
##  - "TIM", "ALI", "DAN", "KIR": that character, and if they are not in the game any player near;
##  - "KIR>DAN": Kira, else Danil, else any player near. "KIR>ARM": Kira, else the friend;
##  - "KIR?": Kira or nobody: the beat is left out without her, and in a game of one;
##  - "*": whoever did it (`doer`), else the player nearest to the place;
##  - before it "1:" only in a game of one, "2:" only in a team.
## "DAN&KIR?" needs Danil in the game too (she answers him); "~DAN/TIM" is Timur's, and only said without Danil.

signal said(key: String)

const FRIEND: String = "N1_SPK_ARMAN"
const TAGS: Array[String] = ["TIM", "ALI", "DAN", "KIR"]
## Between two lines (s).
const GAP: float = 0.25
## Somebody who is panicking does not wait until the other has been read.
const HURRIED: float = 0.45

var _narrator: StoryNarrator
var _beats: Array = []
var _wait: float = 0.0
var _doer: int = 0
var _at: Vector3 = Vector3.ZERO


func _init(narrator: StoryNarrator) -> void:
	_narrator = narrator


## Starts a talk near `at`; one that still runs is dropped. `doer` is the peer whose deed it is about (0: nobody's).
func play(beats: Array, at: Vector3, doer: int = 0) -> void:
	_beats = beats.duplicate()
	_at = at
	_doer = doer
	_wait = 0.0
	_skip_the_absent()


## The talk goes on with these when it has said what it has.
func add(beats: Array) -> void:
	_beats.append_array(beats)
	_skip_the_absent()


## Somebody has a word in between: these come when the line that is being said is over, then the talk goes on.
func put_in(beats: Array) -> void:
	_beats = beats + _beats
	_skip_the_absent()


## Somebody bursts in: what is being said stops in the middle of a word; after them the talk goes on with its next line.
func burst_in(beats: Array, at: Vector3) -> void:
	_narrator.cut_speech()
	play(beats + _beats, at)


## Who this player is in a table of beats.
static func tag_of(player: Player) -> String:
	return TAGS[player.character]


func is_over() -> bool:
	return _beats.is_empty() and _wait <= 0.0


## The line that is being said is the last one.
func leave_off() -> void:
	_beats.clear()


## Nothing more is said; what is on the screen is stopped by StoryNarrator.cut_speech().
func stop() -> void:
	_beats.clear()
	_wait = 0.0


## Seconds until the line after this one.
func until_the_next() -> float:
	return maxf(_wait, 0.0)


func tick(delta: float, at: Vector3) -> void:
	_at = at
	if _wait > 0.0:
		_wait -= delta
	if _wait > 0.0 or _beats.is_empty():
		return
	var beat: Array = _beats.pop_front()
	var pause: float = float(beat[2]) if beat.size() > 2 else 0.0
	if pause > 0.0:
		_wait = pause
		_beats.push_front([beat[0], beat[1]])
		return
	_say(str(beat[0]), str(beat[1]))
	_skip_the_absent()


func _say(who: String, key: String) -> void:
	var speaker: String = ""
	var line: String = ""
	var name_of_who: String = _bare(who)
	var player: Player = _player_of(name_of_who)
	if name_of_who == "CSH":
		speaker = CashierNpc.SPEAKER
		line = _resolve(key, -1)
		_narrator.speak(speaker, line, CashierNpc.COLOUR)
	elif player == null:
		speaker = FRIEND
		# With one player the friend calls them by their name.
		var team: Array[Player] = _team()
		line = _resolve(key, team[0].character if team.size() == 1 else -1)
		_narrator.speak(speaker, line, StoryNarrator.ARMAN_COLOUR)
	else:
		speaker = PlayerRegistry.CHARACTERS[player.character]
		line = _resolve(key, player.character)
		_narrator.speak(speaker, line, DialogueDirector.COLOURS[player.character])
	var mood: SpeechVoice.Mood = SpeechVoice.mood_of(line)
	var long: float = SpeechVoice.seconds(speaker, TranslationServer.translate(line), mood)
	_wait = long * (1.0 - HURRIED * 0.5) if mood == SpeechVoice.Mood.PANIC else long + GAP
	said.emit(line)


func _resolve(key: String, character: int) -> String:
	if character >= 0:
		return DialogueDirector.resolve(key, character, _narrator.is_solo())
	var variant: String = key + ("_S" if _narrator.is_solo() else "_G")
	return variant if TranslationServer.translate(variant) != StringName(variant) else key


## Beats whose speaker is not here go before their time comes, so `is_over` is true as soon as nobody has anything to say.
func _skip_the_absent() -> void:
	while not _beats.is_empty() and not _is_said(str(_beats[0][0])):
		_beats.pop_front()


func _is_said(who: String) -> bool:
	if _team().is_empty():
		return false
	var is_solo: bool = _narrator.is_solo()
	if who.begins_with("1:") and not is_solo or who.begins_with("2:") and is_solo:
		return false
	var words: String = who.trim_prefix("1:").trim_prefix("2:")
	if words.begins_with("~"):
		return _of_character(words.substr(1, 3)) == null
	var is_strict: bool = words.ends_with("?")
	if is_strict and is_solo:
		return false
	for needed: String in words.trim_suffix("?").split("&"):
		if (is_strict or needed != _bare(who)) and TAGS.has(needed) and _of_character(needed) == null:
			return false
	return true


## The speaker's part of `who`: "2:DAN&KIR?" -> "KIR", "2:~DAN/TIM" -> "TIM".
static func _bare(who: String) -> String:
	var words: String = who.trim_prefix("1:").trim_prefix("2:").trim_suffix("?")
	if words.begins_with("~"):
		words = words.get_slice("/", 1)
	return words.get_slice("&", words.get_slice_count("&") - 1)


## Null: the friend says it.
func _player_of(names: String) -> Player:
	if names == "ARM" or names == "CSH":
		return null
	for wanted: String in names.split(">"):
		if wanted == "ARM":
			return null
		if wanted == "*" and _doer != 0:
			for player: Player in _team():
				if player.get_multiplayer_authority() == _doer:
					return player
		var found: Player = _of_character(wanted)
		if found != null:
			return found
	return _nearest()


func _of_character(tag: String) -> Player:
	var character: int = TAGS.find(tag)
	for player: Player in _team():
		if player.character == character:
			return player
	return null


func _nearest() -> Player:
	var best: Player = null
	for player: Player in _team():
		if best == null or player.global_position.distance_squared_to(_at) < best.global_position.distance_squared_to(_at):
			best = player
	return best


func _team() -> Array[Player]:
	return Graybox.players(_narrator.get_tree())
