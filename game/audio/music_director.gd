class_name MusicDirector
extends Node
## The score. Music here is an event: a piece belongs to one moment, comes once, and goes; for the rest of the evening there is
## none, and that is on purpose (docs/AUDIO_PASS.md, section 9). Behind the main menu a piece goes round for as long as it is up.
##
## The host sees the moment (`MOMENTS`, or a story that calls `tell`) and sends one message; every peer plays it. What belongs to one player
## alone each peer works out for itself: being hunted (three layers, the nearer the more of them), being carried off, the cards.
## A piece never outlives a scare: as soon as the beds are hushed for one (`AudioMix.hush`) it is over and does not come back.

const FOLDER: String = "res://assets/audio/music/score/%s.ogg"
## Piece -> its level (dB), and how many seconds it takes to come and to go when it is not let play to its end.
const PIECES: Dictionary[StringName, Vector3] = {
	&"menu": Vector3(0.0, 5.0, 1.8),
	&"ride": Vector3(-4.0, 0.0, 4.0),
	&"tape": Vector3(-1.0, 0.0, 2.5),
	&"farm": Vector3(-4.0, 0.0, 3.0),
	&"basement": Vector3(1.0, 0.0, 4.0),
	&"caught": Vector3(-4.0, 0.0, 1.5),
	&"ending": Vector3(-2.0, 0.0, 3.0),
	&"card": Vector3(-3.0, 0.0, 1.5),
}
const ROUND: Array[StringName] = [&"menu"]
## The circle is cut in its quietest moment; here is where it was composed to begin (tools/make_score.py says it).
const MENU_FROM: float = 87.53
## Which music of being hunted is heard: a (the heart and the iron), b (the strings) or c (almost silence). The owner has not chosen
## yet: this is the only place to change, and then the files of the other two can go.
const HUNT_IS: StringName = &"c"
## How loud each of them is in the game (dB): c is made very quiet and has to be heard beside her hooves.
const HUNT_LEVELS: Dictionary[StringName, float] = {&"a": -3.0, &"b": -3.0, &"c": 3.0}
## The layers of the hunt, always in step; their files are `hunt_<which>_<layer>`.
const HUNT: Array[StringName] = [&"hunt_far", &"hunt_near", &"hunt_close"]
## Story -> its phase -> the piece that begins with it; empty: whatever plays has to go (something needs the silence).
const MOMENTS: Dictionary[String, Dictionary] = {
	"RiversideStory": {"TO_SKIP": &"ride"},
	"SteppeStory": {"PHONE": &"tape", "REVEAL": &""},
	"FarmsteadStory": {"LOOK": &"farm", "CAPTURE": &""},
}
## In the lobby the piece of the menu stays behind the voices (dB).
const LOBBY_DB: float = -9.0
## While the light is out behind the menu its piece holds its breath (dB, and dB a second down and up).
const DARK_DB: float = -14.0
const DARK_FALLS: float = 60.0
const DARK_RETURNS: float = 7.0

## Nobody further away than this is heard in the score (metres); inside NEAR all of it is there.
const FAR: float = 45.0
const NEAR: float = 6.0
## How fast the hunt comes and how slowly it lets go (a share a second).
const HUNT_COMES: float = 0.7
const HUNT_GOES: float = 0.14
const SILENT_DB: float = -60.0
## A scene in this group is played almost without music: the score goes down to QUIET_LEVEL (linear) while it lasts, and no piece begins.
const QUIET: StringName = &"quiet_scene"
const QUIET_LEVEL: float = 0.25
## One in this group has no music at all, and it is gone at once.
const SILENCE: StringName = &"scene_without_music"
const SILENCE_PER_SECOND: float = 2.5
## A piece that had to wait for a quiet scene longer than this is not played any more (seconds).
const LATE: float = 25.0
## Under a line and under the friends' voices (dB, and dB a second down and up).
const DUCK_DB: float = -7.0
const DUCK_FALLS: float = 24.0
const DUCK_RISES: float = 7.0
const LISTEN_EVERY: float = 0.2
const HALL: AudioStreamOggVorbis = preload("res://assets/audio/music/lib/ambience_hall.ogg")

static var current: MusicDirector
## Host: what has been played this evening comes no second time, not after a checkpoint either.
static var evening: Array[StringName] = []

var tension: float = 0.0
## Every piece that was begun here, in order (tests and the debug view).
var played: Array[StringName] = []

var _players: Dictionary[StringName, AudioStreamPlayer] = {}
## Piece -> 0 to 1, how far it is faded in.
var _shares: Dictionary[StringName, float] = {}
## What should be heard now; empty: nothing.
var _piece: StringName = &""
## A piece that waits for the end of a quiet scene: its name and for how long already.
var _waiting: StringName = &""
var _waited: float = 0.0
var _hunt: AudioStreamPlayer
var _hunt_is_ready: bool = false
var _hall_player: AudioStreamPlayer
var _hall: float = 0.0
## 1 the score as it is, QUIET_LEVEL in a quiet scene, 0 in a silence.
var _score: float = 1.0
var _duck: float = 0.0
var _said_left: float = 0.0
var _dark: float = 0.0
var _listen_in: float = 0.0
var _is_voice_heard: bool = false
var _asked: Dictionary[StringName, bool] = {}
var _phase_of: int = 0
var _phase: Variant = null
var _was_carried: bool = false
var _had_card: bool = false


# ---- the rules ----------------------------------------------------------------------------------------

## How much of the hunt is heard (0 to 1) for somebody this far from a monster. Only a hunt has music: she may stand in the
## same room, and nothing says so.
static func tension_for(distance: float, hunting: bool) -> float:
	if not hunting or distance >= FAR:
		return 0.0
	return lerpf(1.0, 0.3, clampf((distance - NEAR) / (FAR - NEAR), 0.0, 1.0))


## The file of a piece or of a layer of the hunt that was chosen.
static func path_of(piece: StringName) -> String:
	return FOLDER % (String(piece).replace("hunt_", "hunt_%s_" % HUNT_IS) if HUNT.has(piece) else String(piece))


## How loud each layer of the hunt is (linear 0..1) at this tension.
static func layer_levels(value: float) -> Dictionary[StringName, float]:
	return {
		&"hunt_far": clampf(value / 0.3, 0.0, 1.0),
		&"hunt_near": smoothstep(0.4, 0.75, value),
		&"hunt_close": smoothstep(0.72, 1.0, value),
	}


## The piece that begins with this phase of a story; null: this phase says nothing about music.
static func moment_of(story: Node, phase: int) -> Variant:
	var script: Script = story.get_script() as Script if story != null else null
	if script == null or not MOMENTS.has(String(script.get_global_name())):
		return null
	var phases: Variant = script.get_script_constant_map().get("Phase")
	if not phases is Dictionary:
		return null
	return MOMENTS[String(script.get_global_name())].get((phases as Dictionary).find_key(phase))


# ---- the host decides -----------------------------------------------------------------------------------

## Host: this piece, for everybody, now. Nothing happens on a peer that does not host, or when it has been played this evening.
static func tell(piece: StringName) -> void:
	if current != null and current.is_inside_tree() and current.multiplayer.is_server():
		current.begin(piece)


## Host. An empty name: what plays goes.
func begin(piece: StringName) -> void:
	if piece != &"":
		if evening.has(piece) or not PIECES.has(piece):
			return
		evening.append(piece)
	_apply_piece.rpc(piece)


func _watch_the_story() -> void:
	var level: Node = _level()
	var story: Node = level.get(&"story") as Node if level != null else null
	if story == null or not story.get(&"phase") is int:
		return
	var of: int = story.get_instance_id()
	var phase: int = story.get(&"phase")
	if of == _phase_of and phase == _phase:
		return
	_phase_of = of
	_phase = phase
	var moment: Variant = moment_of(story, phase)
	if moment != null:
		begin(moment as StringName)


# ---- every peer plays ------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_piece(piece: StringName) -> void:
	if piece != &"" and not PIECES.has(piece):
		return
	_waiting = piece
	_waited = 0.0
	if piece == &"":
		_piece = &""


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


func _ready() -> void:
	for piece: StringName in PIECES:
		_add_player(piece)
	_hunt = AudioStreamPlayer.new()
	_hunt.name = "Hunt"
	_hunt.bus = Settings.BUS_MUSIC
	_hunt.volume_db = SILENT_DB
	add_child(_hunt)
	_hall_player = AudioStreamPlayer.new()
	_hall_player.name = "Hall"
	var looped: AudioStreamOggVorbis = HALL.duplicate() as AudioStreamOggVorbis
	looped.loop = true
	_hall_player.stream = looped
	_hall_player.bus = Settings.BUS_AMBIENCE
	add_child(_hall_player)
	if DialogueDirector.current != null:
		DialogueDirector.current.line_began.connect(_on_line)


func _add_player(piece: StringName) -> void:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.name = String(piece).to_pascal_case()
	player.bus = Settings.BUS_MUSIC
	player.volume_db = SILENT_DB
	player.finished.connect(_on_finished.bind(piece))
	add_child(player)
	_players[piece] = player
	_shares[piece] = 0.0


func _process(delta: float) -> void:
	_read_ahead()
	var stage: MenuStage = get_tree().get_first_node_in_group(MenuStage.GROUP) as MenuStage
	if stage != null:
		evening.clear()
		_waiting = &""
	elif multiplayer.is_server():
		_watch_the_story()
	_measure_the_scene(delta)
	_follow_the_cards()
	_follow_the_catch()
	_let_the_waiting_in(delta)
	# A scare has the silence now, or something that hunts has the word: what played before is over.
	if _piece not in [&"menu", &"caught"] and (AudioMix.hush() > 0.5 or tension > 0.05 or _score <= 0.0 or _are_locusts_near()):
		_piece = &""
	_play_the_pieces(delta, stage)
	_play_the_hunt(delta)
	_hall = move_toward(_hall, 1.0 if in_hall() else 0.0, 0.7 * delta)
	_hall_player.volume_db = _to_db(0.6 * _hall)
	if (_hall > 0.0) != _hall_player.playing:
		_hall_player.playing = _hall > 0.0


## True when the level that is loaded wants the echoing hall ambience (levels set `ambience_hall`).
func in_hall() -> bool:
	var level: Node = _level()
	return level != null and level.get(&"ambience_hall") == true


func playing() -> StringName:
	return _piece


func _level() -> Node:
	return get_node_or_null(^"../Screen/SubViewport/Level")


## All of them are read beside the game, the menu's first: none makes a picture late when it begins.
func _read_ahead() -> void:
	if _asked.size() < PIECES.size() + HUNT.size():
		for piece: StringName in PIECES.keys() + HUNT:
			if not _asked.has(piece):
				_asked[piece] = false
				ResourceLoader.load_threaded_request(path_of(piece))
		return
	if _hunt_is_ready:
		return
	for piece: StringName in PIECES:
		if not _asked[piece] and ResourceLoader.load_threaded_get_status(FOLDER % piece) == ResourceLoader.THREAD_LOAD_LOADED:
			_asked[piece] = true
			var stream: AudioStreamOggVorbis = ResourceLoader.load_threaded_get(FOLDER % piece) as AudioStreamOggVorbis
			stream.loop = ROUND.has(piece)
			_players[piece].stream = stream
	if HUNT.all(func(layer: StringName) -> bool: return ResourceLoader.load_threaded_get_status(path_of(layer)) == ResourceLoader.THREAD_LOAD_LOADED):
		var together: AudioStreamSynchronized = AudioStreamSynchronized.new()
		together.stream_count = HUNT.size()
		for index: int in HUNT.size():
			var layer: AudioStreamOggVorbis = ResourceLoader.load_threaded_get(path_of(HUNT[index])) as AudioStreamOggVorbis
			layer.loop = true
			together.set_sync_stream(index, layer)
			together.set_sync_stream_volume(index, SILENT_DB)
		_hunt.stream = together
		_hunt_is_ready = PIECES.keys().all(func(piece: StringName) -> bool: return _asked[piece])
		for index: int in HUNT.size():
			_asked[HUNT[index]] = true


## How quiet the scene wants it, and who is talking.
func _measure_the_scene(delta: float) -> void:
	if get_tree().get_first_node_in_group(SILENCE) != null:
		_score = move_toward(_score, 0.0, SILENCE_PER_SECOND * delta)
	else:
		_score = move_toward(_score, QUIET_LEVEL if get_tree().get_first_node_in_group(QUIET) != null else 1.0, delta)
	_said_left = maxf(_said_left - delta, 0.0)
	_listen_in -= delta
	if _listen_in <= 0.0:
		_listen_in = LISTEN_EVERY
		_is_voice_heard = Graybox.players(get_tree()).any(func(player: Player) -> bool:
			var voice: VoiceChat = player.get_node_or_null(^"%Voice") as VoiceChat
			return voice != null and voice.is_speaking())
	var is_talk: bool = _said_left > 0.0 or _is_voice_heard
	_duck = move_toward(_duck, DUCK_DB if is_talk else 0.0, (DUCK_FALLS if is_talk else DUCK_RISES) * delta)


func _on_line(_speaker_key: String, _line_key: String, seconds: float) -> void:
	_said_left = maxf(_said_left, seconds)


## A chapter's card, and the last one of the evening.
func _follow_the_cards() -> void:
	var has_card: bool = get_tree().get_first_node_in_group(ChapterCard.GROUP) != null
	if has_card and not _had_card and AudioMix.hush() <= 0.0 and _score > QUIET_LEVEL:
		_start(&"card")
	_had_card = has_card
	if ChapterDirector.current != null and ChapterDirector.current.is_last_card_up():
		if _piece != &"ending" and not played.has(&"ending"):
			_piece = &"ending"
	elif _piece == &"ending":
		_piece = &""
		played.erase(&"ending")


## He has lifted the player at this machine onto his shoulder. (While he chokes somebody the scene is a quiet one.)
func _follow_the_catch() -> void:
	var me: Player = _local_player()
	var is_carried: bool = me != null and me.carrier != null
	if is_carried and not _was_carried and get_tree().get_first_node_in_group(QUIET) == null:
		_waiting = &""
		_piece = &"caught"
	_was_carried = is_carried


func _let_the_waiting_in(delta: float) -> void:
	if _waiting == &"":
		return
	_waited += delta
	if _waited > LATE:
		_waiting = &""
	elif _score >= 1.0 and AudioMix.hush() <= 0.0 and tension <= 0.0:
		_piece = _waiting
		_waiting = &""


func _are_locusts_near() -> bool:
	var level: Node = _level()
	var swarm: LocustSwarm = level.get_node_or_null(LocustSwarm.NODE_NAME) as LocustSwarm if level != null else null
	return swarm != null and swarm.state in [LocustSwarm.State.COMING, LocustSwarm.State.BURST]


func _start(piece: StringName) -> void:
	var player: AudioStreamPlayer = _players[piece]
	if player.stream == null:
		return
	_shares[piece] = 1.0 if PIECES[piece].y <= 0.0 else 0.0
	played.append(piece)
	player.volume_db = _level_of(piece)
	player.play(MENU_FROM if piece == &"menu" else 0.0)


func _play_the_pieces(delta: float, stage: MenuStage) -> void:
	if stage != null:
		_piece = &"menu"
		_dark = move_toward(_dark, DARK_DB if stage.haunt.is_dark else 0.0, (DARK_FALLS if stage.haunt.is_dark else DARK_RETURNS) * delta)
	elif _piece == &"menu":
		_piece = &""
	for piece: StringName in _players:
		var player: AudioStreamPlayer = _players[piece]
		# The card's blow rings on over whatever begins with it.
		var is_wanted: bool = piece == _piece or piece == &"card" and player.playing and AudioMix.hush() <= 0.5
		if is_wanted and not player.playing:
			if _shares[piece] > 0.0:
				# It has come to its end, and its `finished` is only on its way: not once more.
				_on_finished(piece)
				continue
			_start(piece)
		if not player.playing:
			continue
		var how: Vector3 = PIECES[piece]
		_shares[piece] = move_toward(_shares[piece], 1.0 if is_wanted else 0.0, delta / maxf(how.y if is_wanted else how.z, 0.01))
		player.volume_db = _level_of(piece)
		if piece == &"menu" and stage != null:
			player.volume_db = maxf(player.volume_db + _dark + (LOBBY_DB if stage.place == MenuPlace.Place.LOBBY else 0.0), SILENT_DB)
		if _shares[piece] <= 0.0:
			player.stop()


func _level_of(piece: StringName) -> float:
	# The square: even to the ear on the way in and out.
	return maxf(PIECES[piece].x + _to_db(_shares[piece] ** 2 * _score) + (_duck if piece != &"menu" else 0.0), SILENT_DB)


func _on_finished(piece: StringName) -> void:
	_shares[piece] = 0.0
	if _piece == piece:
		_piece = &""


func _play_the_hunt(delta: float) -> void:
	var goal: float = _measure()
	tension = move_toward(tension, goal, (HUNT_COMES if goal > tension else HUNT_GOES) * delta)
	if _hunt.stream == null:
		return
	if tension <= 0.0:
		if _hunt.playing:
			_hunt.stop()
		return
	if not _hunt.playing:
		_hunt.play()
	_hunt.volume_db = maxf(HUNT_LEVELS[HUNT_IS] + _to_db(_score) + _duck, SILENT_DB)
	var levels: Dictionary[StringName, float] = layer_levels(tension)
	for index: int in HUNT.size():
		(_hunt.stream as AudioStreamSynchronized).set_sync_stream_volume(index, _to_db(levels[HUNT[index]]))


func _measure() -> float:
	var me: Player = _local_player()
	if me == null or me.is_dead or me.is_asleep:
		return 0.0
	var best: float = 0.0
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		var hunter: Zorka = node as Zorka
		if hunter != null and hunter.state in [Zorka.State.CHASE, Zorka.State.WINDUP, Zorka.State.CHARGE, Zorka.State.RECOVER]:
			best = maxf(best, tension_for(me.global_position.distance_to(hunter.global_position), true))
	return best


func _local_player() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.is_multiplayer_authority():
			return node as Player
	return null


static func _to_db(linear: float) -> float:
	return SILENT_DB if linear <= 0.001 else maxf(linear_to_db(linear), SILENT_DB)
