class_name StoryNarrator
extends Node
## What the story says and plays, on every peer: subtitles of story characters and of players, sounds
## at a place, short HUD messages. The host decides and calls; everyone shows the same.
## Players' lines go through DialogueDirector.line_played (the HUD listens), so they look like barks
## but are never dropped by the bark limiter: a story line must always be heard.

signal said(speaker: String, text_key: String)
## Host: a sound of the story was played at a place (StressDirector hears the scary ones).
signal cued(source: String, at: Vector3, reach: float)

const ARMAN_COLOUR: Color = Color(1.0, 0.78, 0.42)
const BEKOV_COLOUR: Color = Color(0.7, 0.85, 0.7)
const NARRATOR_COLOUR: Color = Color(0.8, 0.8, 0.85)
## The cow bell and her far call are generated sets (AiSfx): every cue picks one of their takes.
const BELL: String = "ai:cow_bell"
const BREATH: String = "res://assets/audio/sfx/cow_breath.wav"
const HUM: String = "res://assets/audio/sfx/farmer_hum.wav"
const MOO: String = "ai:cow_far"

## Every text key played so far (tests read it).
var heard: Array[String] = []


## Host: a line of a story character. `speaker_key` and the text keys are translation keys; the
## solo or group variant is chosen here.
func say(speaker_key: String, line_id: String, colour: Color = ARMAN_COLOUR) -> void:
	if not multiplayer.is_server():
		return
	var text_key: String = _variant(line_id)
	if text_key != "":
		_apply_line.rpc(speaker_key, text_key, colour)


## Host: a line whose speaker and exact words somebody else has chosen (`Conversation`).
func speak(speaker_key: String, text_key: String, colour: Color) -> void:
	if multiplayer.is_server() and text_key != "":
		_apply_line.rpc(speaker_key, text_key, colour)


## Host: a line spoken by one of the players. `prefer` lists characters in order of preference
## (indexes into PlayerRegistry.CHARACTERS); otherwise the one nearest to `at` within 15 m, else any.
func player_line(base_id: String, at: Vector3, prefer: Array[int] = []) -> void:
	if not multiplayer.is_server():
		return
	var speaker: Player = _pick_speaker(at, prefer)
	if speaker == null:
		return
	var text_key: String = DialogueDirector.resolve(base_id, speaker.character, is_solo())
	if text_key != "":
		_apply_line.rpc(PlayerRegistry.CHARACTERS[speaker.character], text_key, DialogueDirector.COLOURS[speaker.character])


## Host: a line that is not for the team, only overheard: it does not hold up what the team says.
func aside(speaker_key: String, text_key: String, colour: Color) -> void:
	if multiplayer.is_server():
		_apply_aside.rpc(speaker_key, text_key, colour)


## Host: whatever is being said stops at once, in the middle of a word, and nothing waits to be said.
func cut_speech() -> void:
	if multiplayer.is_server():
		_apply_cut.rpc()


## Host: a short remark of a player near `near` (may be dropped by the limiter).
func bark(base_id: String, near: Vector3) -> void:
	if not multiplayer.is_server() or DialogueDirector.current == null:
		return
	var speaker: Player = _pick_speaker(near, [])
	if speaker != null:
		DialogueDirector.current.bark(base_id, speaker)


## Host: a short HUD line for everybody.
func message(key: String) -> void:
	if multiplayer.is_server():
		_apply_message.rpc(key)


## Host: a sound at a place, for every peer. `source` is "res://...", a name from the SFX library, "synth:<name>"
## or "ai:<set>" (the host picks the take, so every peer hears the same one); `seconds` > 0 cuts it off after that long.
func cue(source: String, at: Vector3, volume_db: float = 0.0, pitch: float = 1.0, reach: float = 60.0, seconds: float = 0.0) -> void:
	if multiplayer.is_server():
		_apply_cue.rpc(AiSfx.path(source) if AiSfx.is_ai(source) else source, at, volume_db, pitch, reach, seconds)
		cued.emit(source, at, reach)


func is_solo() -> bool:
	return maxi(Net.registry.entries.size(), get_tree().get_nodes_in_group(&"players").size()) <= 1


## 1 to 4: the team size every rule uses.
func team_size() -> int:
	return clampi(maxi(Net.registry.entries.size(), get_tree().get_nodes_in_group(&"players").size()), 1, 4)


func _variant(line_id: String) -> String:
	for candidate: String in [line_id + ("_S" if is_solo() else "_G"), line_id]:
		if TranslationServer.translate(candidate) != candidate:
			return candidate
	push_warning("StoryNarrator: no text for %s" % line_id)
	return ""


func _pick_speaker(at: Vector3, prefer: Array[int]) -> Player:
	var living: Array[Player] = Graybox.players(get_tree())
	if living.is_empty():
		return null
	for character: int in prefer:
		for player: Player in living:
			if player.character == character:
				return player
	var best: Player = living[0]
	for player: Player in living:
		if player.global_position.distance_to(at) < best.global_position.distance_to(at):
			best = player
	return best


@rpc("authority", "call_local", "reliable")
func _apply_line(speaker_key: String, text_key: String, colour: Color) -> void:
	heard.append(text_key)
	said.emit(speaker_key, text_key)
	if DialogueDirector.current != null:
		DialogueDirector.current.line_played.emit(speaker_key, text_key, colour)


@rpc("authority", "call_local", "reliable")
func _apply_aside(speaker_key: String, text_key: String, colour: Color) -> void:
	heard.append(text_key)
	said.emit(speaker_key, text_key)
	if DialogueDirector.current != null:
		DialogueDirector.current.aside_played.emit(speaker_key, text_key, colour)


@rpc("authority", "call_local", "reliable")
func _apply_cut() -> void:
	if DialogueDirector.current != null:
		DialogueDirector.current.speech_cut.emit()


@rpc("authority", "call_local", "reliable")
func _apply_message(key: String) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.is_multiplayer_authority():
			player.message_requested.emit(key)


@rpc("authority", "call_local", "reliable")
func _apply_cue(source: String, at: Vector3, volume_db: float, pitch: float, reach: float, seconds: float) -> void:
	var player: AudioStreamPlayer3D = make_speaker(source, volume_db, pitch, reach)
	if player == null:
		return
	get_tree().root.add_child(player)
	player.global_position = at
	player.play()
	if seconds > 0.0:
		get_tree().create_timer(seconds, false).timeout.connect(player.queue_free)


## The host names the file: only a sound of the game is loaded.
static func is_sound_file(path: String) -> bool:
	return path.begins_with("res://assets/audio/") and not path.contains("..") and path.get_extension() in ["wav", "ogg", "mp3"] \
		and ResourceLoader.exists(path)


## A speaker for a sound source (see cue()), not yet in the tree.
func make_speaker(source: String, volume_db: float, pitch: float, reach: float) -> AudioStreamPlayer3D:
	var stream: AudioStream = null
	if source.begins_with("synth:"):
		stream = SynthSounds.get_sound(source.trim_prefix("synth:"))
	elif AiSfx.is_ai(source):
		stream = AiSfx.stream(source)
	elif source.begins_with("res://"):
		stream = load(source) as AudioStream if is_sound_file(source) else null
	else:
		stream = Sfx.stream(source)
	if stream == null:
		return null
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = stream
	speaker.volume_db = volume_db
	speaker.pitch_scale = pitch
	speaker.max_distance = reach
	speaker.unit_size = 4.0
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	return speaker
