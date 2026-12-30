class_name DialogueDirector
extends Node
## Decides who says which line and tells every peer to play it (docs/TECH_ARCHITECTURE.md section 12).
## A line id is a translation key: the subtitle is tr(id), and the sound, when it exists, is
## assets/audio/voice/<locale>/<id>.ogg (English if the language has none).

## Both are translation keys: whoever shows them translates.
signal line_played(speaker_key: String, line_key: String, colour: Color)
## Said beside the way by somebody else, not to the team (the two on the bench).
signal aside_played(speaker_key: String, line_key: String, colour: Color)
## This line is on the screen of this player now, for so long (lines wait for each other): its speaker moves to it.
signal line_began(speaker_key: String, line_key: String, seconds: float)
## Everybody falls silent in the middle of a word.
signal speech_cut

const SUFFIXES: Array[String] = ["_TIM", "_ALI", "_DAN", "_KIR"]
const COLOURS: Array[Color] = [
	Color(0.55, 0.75, 1.0), Color(1.0, 0.65, 0.75), Color(0.6, 0.9, 0.6), Color(1.0, 0.85, 0.45),
]
## A speaker must be this close to the event to answer it.
const ANSWER_DISTANCE: float = 15.0
const VOICE_FOLDER: String = "res://assets/audio/voice/%s/%s.ogg"

static var current: DialogueDirector

var _limiter: BarkLimiter = BarkLimiter.new()


## The key that exists for this line: tries the character and solo/group variant first.
static func resolve(base_id: String, character: int, is_solo: bool) -> String:
	var variant: String = "_S" if is_solo else "_G"
	for candidate: String in [
		base_id + variant + SUFFIXES[character], base_id + SUFFIXES[character], base_id + variant, base_id,
	]:
		if TranslationServer.translate(candidate) != candidate:
			return candidate
	return ""


func _enter_tree() -> void:
	current = self
	add_to_group(&"dialogue")
	if get_node_or_null(^"SpeakingBodies") == null:
		var bodies: SpeakingBodies = SpeakingBodies.new()
		bodies.name = "SpeakingBodies"
		add_child(bodies)


func _exit_tree() -> void:
	if current == self:
		current = null


## Host only: a short remark from a living player character near the event.
func bark(base_id: String, near: Player) -> void:
	if not multiplayer.is_server():
		return
	var speakers: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.global_position.distance_to(near.global_position) <= ANSWER_DISTANCE and not _is_talking(player):
			speakers.append(player)
	if speakers.is_empty():
		return
	var speaker: Player = speakers[randi() % speakers.size()]
	if _limiter.try(speaker.character, GameClock.msec() / 1000.0):
		var is_solo: bool = get_tree().get_nodes_in_group(&"players").size() == 1
		var line: String = resolve(base_id, speaker.character, is_solo)
		if line != "":
			_play_line.rpc(line, speaker.character, speaker.get_multiplayer_authority())


## Host only: a scripted remark (the hint ladder's first rung) from any living player who is not
## talking; unlike a bark it needs no event nearby and the team limiter does not hold it back.
func say(base_id: String) -> bool:
	if not multiplayer.is_server():
		return false
	var speakers: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if not player.is_dead and not _is_talking(player):
			speakers.append(player)
	if speakers.is_empty():
		return false
	var speaker: Player = speakers[randi() % speakers.size()]
	var is_solo: bool = get_tree().get_nodes_in_group(&"players").size() == 1
	var line: String = resolve(base_id, speaker.character, is_solo)
	if line == "":
		return false
	_play_line.rpc(line, speaker.character, speaker.get_multiplayer_authority())
	return true


func _is_talking(player: Player) -> bool:
	return (player.get_node(^"%Voice") as VoiceChat).is_speaking()


@rpc("authority", "call_local", "reliable")
func _play_line(line_id: String, character: int, speaker_peer: int) -> void:
	# The id is part of a file name.
	if not line_id.is_valid_filename() or character < 0 or character >= PlayerRegistry.CHARACTERS.size():
		return
	line_played.emit(PlayerRegistry.CHARACTERS[character], line_id, COLOURS[character])
	var folder: String = TranslationServer.get_locale().left(2)
	for locale: String in [folder, "en"]:
		var path: String = VOICE_FOLDER % [locale, line_id]
		if ResourceLoader.exists(path):
			_play_sound(load(path) as AudioStream, speaker_peer)
			return


func _play_sound(stream: AudioStream, speaker_peer: int) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() == speaker_peer:
			var mouth: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
			mouth.stream = stream
			mouth.unit_size = 4.0
			mouth.bus = Settings.BUS_VOICE
			mouth.finished.connect(mouth.queue_free)
			node.get_node(^"%Voice").add_child(mouth)
			mouth.play()
