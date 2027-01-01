class_name QuietDirector
extends Node
## The silence of the game. Now and then, and nobody can tell when, what goes on by itself (crickets, wind, humming lamps) sinks away for
## 10 to 40 seconds. Mostly nothing follows and it comes back; sometimes there is one single sound in it: a board, iron far off, one breath,
## a knock. The host picks the moment and everything in it, every peer plays the same (docs/AUDIO_PASS.md, section 9).
##
## It stays away from everything that has a silence or a noise of its own: a scare and the time round it, a hunt, a scene, a line that is being
## said, a piece of music. Whatever of these begins during a lull ends it.

enum Place { FIELD, YARD, HOUSE, CELLAR }

## Seconds between the end of a lull and the next one, before the first one in a level, and how long one is.
const GAP: Vector2 = Vector2(55.0, 200.0)
const FIRST_GAP: Vector2 = Vector2(40.0, 120.0)
const LASTS: Vector2 = Vector2(10.0, 40.0)
## On the farm every fourth is longer than a minute: nothing at all, and nobody knows why.
const LONG_SHARE: float = 0.25
const LONG: Vector2 = Vector2(60.0, 85.0)
## Something else had the word: nothing for so long afterwards.
const AFTER_ANYTHING: float = 20.0
## So many lulls have a sound in them, and never two running; when it comes, as a share of the lull. After it there is at least REST left.
const SOUND_SHARE: float = 0.4
const SOUND_AT: Vector2 = Vector2(0.45, 0.8)
const REST: float = 6.0
## How fast the beds go and come back (shares a second): slowly enough that one only notices that it is gone.
const SINKS: float = 0.22
const RETURNS: float = 0.14
const BREAKS_OFF: float = 0.6
const LOOK_EVERY: float = 0.5
## Nobody is given more than this by the network.
const LONGEST: float = 90.0

const FOLDER: String = "res://assets/audio/sfx/quiet/%s.ogg"
## Sound -> how many takes there are of it, its level (dB), the distance it comes from (metres, from and to) and its height over the feet.
## The speaker has its full level at that distance: how far away it is can be heard in the file.
const SOUNDS: Dictionary[StringName, Dictionary] = {
	&"iron_far": {"takes": 3, "db": 1.0, "near": 30.0, "far": 50.0, "height": 2.0},
	&"chain": {"takes": 2, "db": 0.0, "near": 9.0, "far": 16.0, "height": 2.2},
	&"knock": {"takes": 3, "db": 1.0, "near": 7.0, "far": 14.0, "height": 1.4},
	&"bell": {"takes": 2, "db": 1.0, "near": 50.0, "far": 70.0, "height": 6.0},
	&"breath": {"takes": 2, "db": -1.0, "near": 1.2, "far": 1.8, "height": 1.6},
	&"stick": {"takes": 2, "db": 1.0, "near": 6.0, "far": 13.0, "height": 0.1},
	&"water": {"takes": 1, "db": 0.0, "near": 18.0, "far": 30.0, "height": -1.0},
	&"wing": {"takes": 1, "db": 0.0, "near": 2.0, "far": 4.0, "height": 4.5},
	&"drag": {"takes": 1, "db": 1.0, "near": 3.0, "far": 7.0, "height": 3.2},
	&"drop": {"takes": 2, "db": 0.0, "near": 4.0, "far": 9.0, "height": 0.2},
	&"boards": {"takes": 1, "db": 1.0, "near": 2.5, "far": 6.0, "height": 2.9},
}
const OF_PLACE: Dictionary[Place, Array] = {
	Place.FIELD: [&"stick", &"wing", &"breath", &"bell", &"water"],
	Place.YARD: [&"iron_far", &"chain", &"knock", &"stick", &"bell", &"breath"],
	Place.HOUSE: [&"boards", &"drag", &"knock", &"breath", &"iron_far"],
	Place.CELLAR: [&"drop", &"chain", &"boards", &"drag", &"breath"],
}
## By the river and nowhere else.
const WET: StringName = &"water"
const RIVERSIDE: String = "RiversideStory"
const FARM: String = "FarmsteadStory"
## Phases in which scares wait and a silence is welcome all the same.
const QUIET_TOO: Dictionary[String, Array] = {FARM: ["BASEMENT"]}
## Lower than this on the farm is under the ground (metres).
const CELLAR_BELOW: float = -1.2

## What has been heard of it here: an empty name for a lull in which nothing came (tests and the debug view).
var played: Array[StringName] = []

var _next_in: float = 0.0
## Every peer: what is left of the lull that is on, 0 when there is none.
var _left: float = 0.0
## Host: the sound in this lull and when it comes.
var _sound: StringName = &""
var _sound_in: float = 0.0
var _last_sound: StringName = &""
var _had_sound: bool = false
var _look_in: float = 0.0
var _fall: float = BREAKS_OFF
var _of_level: int = 0
var _is_said_for: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	multiplayer.peer_connected.connect(_on_peer)
	if DialogueDirector.current != null:
		DialogueDirector.current.line_began.connect(func(_who: String, _line: String, seconds: float) -> void: _is_said_for = maxf(_is_said_for, seconds))


func _exit_tree() -> void:
	AudioMix.set_lull(0.0)


func is_on() -> bool:
	return _left > 0.0


func _process(delta: float) -> void:
	_is_said_for = maxf(_is_said_for - delta, 0.0)
	var level: Node = _level()
	if level == null:
		_left = 0.0
		_of_level = 0
		AudioMix.set_lull(0.0)
		return
	if level.get_instance_id() != _of_level:
		_of_level = level.get_instance_id()
		_left = 0.0
		_next_in = _rng.randf_range(FIRST_GAP.x, FIRST_GAP.y)
	_left = maxf(_left - delta, 0.0)
	if multiplayer.is_server():
		_decide(delta, level)
	AudioMix.set_lull(move_toward(AudioMix.lull(), 1.0 if is_on() else 0.0, (SINKS if is_on() else _fall) * delta))


# ---- the host decides -------------------------------------------------------------------------------------

func _decide(delta: float, level: Node) -> void:
	_next_in -= delta
	_sound_in -= delta
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		if not may_be_quiet(level):
			_next_in = maxf(_next_in, AFTER_ANYTHING)
			if is_on():
				_apply_end.rpc()
			return
	if is_on():
		if _sound != &"" and _sound_in <= 0.0:
			_play_the_sound(level)
	elif _next_in <= 0.0:
		begin()


## Host: a lull now. `seconds` and `sound` are for tests; the rest of the time luck says.
func begin(seconds: float = 0.0, sound: Variant = null) -> void:
	if not multiplayer.is_server():
		return
	var player: Player = _somebody()
	var level: Node = _level()
	var how_long: Vector2 = LONG if level != null and _is(level, FARM) and _rng.randf() < LONG_SHARE else LASTS
	var lasts: float = seconds if seconds > 0.0 else _rng.randf_range(how_long.x, how_long.y)
	_next_in = lasts + _rng.randf_range(GAP.x, GAP.y)
	_sound = &""
	if sound is StringName:
		_sound = sound
	elif player != null and level != null and not _had_sound and _rng.randf() < SOUND_SHARE:
		_sound = pick(place_of(level, player), _is_by_the_river(level), _rng.randf())
	_had_sound = _sound != &""
	_sound_in = minf(lasts * _rng.randf_range(SOUND_AT.x, SOUND_AT.y), maxf(lasts - REST, lasts * 0.5))
	if not _had_sound:
		played.append(&"")
	_apply_lull.rpc(lasts)


## Host: whether nothing else has the word just now.
func may_be_quiet(level: Node) -> bool:
	return who_has_the_word(level) == ""


## What keeps a lull away now, for the debug view and the recorder; empty: nothing.
func who_has_the_word(level: Node) -> String:
	if get_tree().get_first_node_in_group(MenuStage.GROUP) != null:
		return "menu"
	if AudioMix.hush() > 0.0:
		return "hush"
	if _is_said_for > 0.0:
		return "line"
	for group: StringName in [MusicDirector.QUIET, MusicDirector.SILENCE, RiversideAmbience.STILL]:
		if get_tree().get_first_node_in_group(group) != null:
			return String(group)
	var music: MusicDirector = MusicDirector.current
	if music != null and (music.playing() != &"" or music.tension > 0.0):
		return "music"
	if CutscenePlayer.is_any_running() or Graybox.players(get_tree()).is_empty():
		return "scene"
	var scares: ScareDirector = ScareDirector.of(level)
	if scares == null:
		return ""
	if not scares.is_clear() or scares.is_about_to():
		return "scare or hunt"
	return "" if scares.is_free() or _is_quiet_phase(level) else "story"


## A phase in which scares wait and nobody is talking.
func _is_quiet_phase(level: Node) -> bool:
	var story: Node = level.get(&"story") as Node
	var script: Script = story.get_script() as Script if story != null else null
	if script == null or not QUIET_TOO.has(String(script.get_global_name())):
		return false
	var phases: Dictionary = script.get_script_constant_map().get("Phase", {})
	if not QUIET_TOO[String(script.get_global_name())].has(phases.find_key(story.get(&"phase"))):
		return false
	var talk: Conversation = story.get(&"_talk") as Conversation
	return talk == null or talk.is_over()


## One of the sounds of a place for a roll in [0, 1), never the same twice running.
func pick(place: Place, has_river: bool, roll: float) -> StringName:
	var sounds: Array = OF_PLACE[place].filter(func(one: StringName) -> bool: return one != _last_sound and (has_river or one != WET))
	return sounds[mini(int(clampf(roll, 0.0, 1.0) * sounds.size()), sounds.size() - 1)]


func place_of(level: Node, player: Player) -> Place:
	if not _is(level, FARM):
		return Place.FIELD
	if player.global_position.y < CELLAR_BELOW:
		return Place.CELLAR
	return Place.HOUSE if RiversideAmbience.is_under_a_roof(player) else Place.YARD


## Where it comes from: behind somebody, or beside them, never from where they look.
static func spot(player: Player, sound: StringName, angle_roll: float, distance_roll: float) -> Vector3:
	var of: Dictionary = SOUNDS[sound]
	var back: Vector3 = player.view_transform().basis.z * Vector3(1.0, 0.0, 1.0)
	back = back.normalized() if back.length() > 0.01 else Vector3.BACK
	var way: Vector3 = back.rotated(Vector3.UP, lerpf(-1.7, 1.7, clampf(angle_roll, 0.0, 1.0)))
	return player.global_position + way * lerpf(float(of["near"]), float(of["far"]), clampf(distance_roll, 0.0, 1.0)) + Vector3.UP * float(of["height"])


func _play_the_sound(level: Node) -> void:
	var sound: StringName = _sound
	_sound = &""
	var player: Player = _somebody()
	# Somebody is talking to somebody: it would only be drowned.
	if player == null or _is_voice_heard() or _is_said_for > 0.0 or not may_be_quiet(level):
		played.append(&"")
		return
	_last_sound = sound
	var take: int = _rng.randi_range(1, int(SOUNDS[sound]["takes"]))
	_apply_sound.rpc(sound, take, spot(player, sound, _rng.randf(), _rng.randf()), _rng.randf_range(0.94, 1.05))


func _is_voice_heard() -> bool:
	return Graybox.players(get_tree()).any(func(player: Player) -> bool:
		var voice: VoiceChat = player.get_node_or_null(^"%Voice") as VoiceChat
		return voice != null and voice.is_speaking())


func _somebody() -> Player:
	var team: Array[Player] = Graybox.players(get_tree())
	return null if team.is_empty() else team[_rng.randi() % team.size()]


func _is_by_the_river(level: Node) -> bool:
	return _is(level, RIVERSIDE)


static func _is(level: Node, story_name: String) -> bool:
	var story: Node = level.get(&"story") as Node
	return story != null and story.get_script() != null and String((story.get_script() as Script).get_global_name()) == story_name


## Host: somebody has come into a lull.
func _on_peer(peer_id: int) -> void:
	if multiplayer.is_server() and is_on():
		_apply_lull.rpc_id(peer_id, _left)


# ---- every peer -------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_lull(seconds: float) -> void:
	var level: Node = _level()
	if not is_finite(seconds) or level == null:
		return
	# It may come before the first look at a new level.
	_of_level = level.get_instance_id()
	_left = clampf(seconds, 0.0, LONGEST)
	_fall = RETURNS


@rpc("authority", "call_local", "reliable")
func _apply_end() -> void:
	_left = 0.0
	_sound = &""
	_fall = BREAKS_OFF


@rpc("authority", "call_local", "reliable")
func _apply_sound(sound: StringName, take: int, at: Vector3, pitch: float) -> void:
	var level: Node = _level()
	if level == null or not SOUNDS.has(sound) or not at.is_finite() or not is_finite(pitch):
		return
	played.append(sound)
	var of: Dictionary = SOUNDS[sound]
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.name = "Quiet"
	speaker.stream = load(FOLDER % ("%s_%d" % [sound, clampi(take, 1, int(of["takes"]))])) as AudioStream
	speaker.bus = Settings.BUS_SFX
	speaker.volume_db = float(of["db"])
	speaker.unit_size = float(of["far"])
	speaker.max_distance = float(of["far"]) * 5.0
	speaker.pitch_scale = clampf(pitch, 0.5, 2.0)
	speaker.area_mask = 1
	speaker.finished.connect(speaker.queue_free)
	level.add_child(speaker, true)
	speaker.global_position = at
	speaker.play()


func _level() -> Node:
	return get_node_or_null(^"../Screen/SubViewport/Level")
