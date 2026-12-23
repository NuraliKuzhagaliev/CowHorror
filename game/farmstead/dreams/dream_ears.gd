class_name DreamEars
extends Node3D
## What the sleeper hears: the farm falls silent (its music and ambience are muted; its sounds are far away), the dream has
## its own, and the friends who stand over the body are heard as through a wall.

## The bus the friends' voices go through while one sleeps.
const BUS: StringName = &"Dream"
const MUFFLED_HZ: float = 480.0
const MUFFLED_DB: float = -3.0
## A friend further from the body than this is not heard in the dream.
const HEARD_WITHIN: float = 14.0
const FARM_BUSES: Array[StringName] = [AudioMix.MUSIC, AudioMix.AMBIENCE]
const REACH: float = 40.0
const NOISES: Dictionary[StringName, String] = {
	&"whisper": "res://assets/audio/sfx/farmer/mutter.ogg", &"steps": "res://assets/audio/sfx/farmer/stomp_1.ogg",
	&"bell": "res://assets/audio/sfx/ai/cow_bell_2.ogg", &"whistle": "res://assets/audio/sfx/whistle.wav",
	&"scream": "res://assets/audio/sfx/ai/scream_far_1.ogg", &"slam": "res://assets/audio/map_v15/door_slam.wav",
	&"breath": "res://assets/audio/sfx/farmer/breath_calm.ogg", &"behind": "res://assets/audio/sfx/farmer/breath_run.ogg",
	&"runner": "res://assets/audio/sfx/farmer/sniff.ogg", &"jump": "res://assets/audio/sfx/farmer/roar_2.ogg",
	&"dark": "res://assets/audio/map_v15/lamp_pop.wav", &"flash": "res://assets/audio/sfx/radio/static_burst.wav",
	&"death": "res://assets/audio/sfx/farmer/roar_1.ogg", &"fire": "res://assets/audio/sfx/radio/crackle.wav",
	&"door": "res://assets/audio/sfx/lib/door_creak_open.ogg", &"goal_bell": "res://assets/audio/sfx/ai/cow_bell_1.ogg",
	&"beep": "res://assets/audio/map_v15/camera_beep_stop.wav", &"corn": "res://assets/audio/sfx/ai/corn_stalker_1.ogg",
}
const LEVELS: Dictionary[StringName, float] = {
	&"whisper": -6.0, &"steps": -2.0, &"bell": -6.0, &"whistle": -10.0, &"scream": -6.0, &"slam": 0.0, &"breath": 0.0,
	&"behind": 2.0, &"runner": -4.0, &"jump": 0.0, &"dark": -6.0, &"flash": -8.0, &"death": 2.0,
	&"fire": 4.0, &"door": 0.0, &"goal_bell": 2.0, &"beep": 0.0, &"corn": 2.0,
}
const BEDS: Dictionary[StringName, String] = {
	&"bridge": "res://assets/audio/sfx/ai/lamp_buzz_loop.ogg", &"house": "res://assets/audio/sfx/ai/lamp_buzz_loop.ogg",
	&"field": "res://assets/audio/sfx/ai/amb_night_field.ogg", &"tree": "res://assets/audio/sfx/ai/amb_wind_gusts.ogg",
}
const BED_DB: Dictionary[StringName, float] = {&"bridge": -26.0, &"house": -22.0, &"field": -12.0, &"tree": -10.0}
const STATIC: String = "res://assets/audio/sfx/radio/crackle.wav"

## Peer -> the player that says their voice into the dream.
var _voices: Dictionary[int, AudioStreamPlayer] = {}
var _static: AudioStreamPlayer


static func create(theme: StringName) -> DreamEars:
	var ears: DreamEars = DreamEars.new()
	ears.name = "Ears"
	ears._loop(BEDS[theme], BED_DB[theme])
	ears._static = ears._loop(STATIC, -80.0)
	return ears


func _enter_tree() -> void:
	ensure_bus()


## Each frame anew: the settings menu sets the buses again when it closes.
func _process(_delta: float) -> void:
	_mute_the_farm(true)


func _exit_tree() -> void:
	_mute_the_farm(false)


func _mute_the_farm(muted: bool) -> void:
	for bus: StringName in FARM_BUSES:
		var index: int = AudioServer.get_bus_index(bus)
		if index >= 0:
			var turned_down: bool = is_zero_approx(Settings.volume_music if bus == AudioMix.MUSIC else Settings.volume_ambience)
			AudioServer.set_bus_mute(index, muted or turned_down)


static func ensure_bus() -> void:
	if AudioServer.get_bus_index(BUS) >= 0:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, BUS)
	AudioServer.set_bus_send(index, AudioMix.VOICE if AudioServer.get_bus_index(AudioMix.VOICE) >= 0 else AudioMix.MASTER)
	var wall: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
	wall.cutoff_hz = MUFFLED_HZ
	wall.db = AudioEffectFilter.FILTER_12DB
	AudioServer.add_bus_effect(index, wall)
	var room: AudioEffectReverb = AudioEffectReverb.new()
	room.room_size = 0.7
	room.wet = 0.25
	AudioServer.add_bus_effect(index, room)


func _loop(path: String, volume_db: float) -> AudioStreamPlayer:
	var speaker: AudioStreamPlayer = AudioStreamPlayer.new()
	speaker.stream = load(path) as AudioStream
	speaker.volume_db = volume_db
	speaker.bus = AudioMix.SFX
	speaker.autoplay = true
	# These files are not all marked as loops, and other places play them once.
	speaker.finished.connect(speaker.play)
	add_child(speaker)
	return speaker


## The noise of the sky, 0 to 1.
func set_static(amount: float) -> void:
	_static.volume_db = linear_to_db(maxf(amount, 0.0001) * 0.12)


## One of `NOISES` at a place of the dream (in the space of this node).
func play(what: StringName, at: Vector3) -> void:
	if not NOISES.has(what):
		return
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = load(NOISES[what]) as AudioStream
	speaker.volume_db = LEVELS[what]
	speaker.pitch_scale = randf_range(0.82, 0.95)
	speaker.unit_size = 5.0
	speaker.max_distance = REACH
	speaker.bus = AudioMix.SFX
	speaker.position = at
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.play()


## A friend speaks (or shouts) beside the body: `distance` metres from it.
func hear(peer: int, frames: PackedVector2Array, distance: float) -> void:
	if distance > HEARD_WITHIN:
		return
	if not _voices.has(peer):
		var speaker: AudioStreamPlayer = AudioStreamPlayer.new()
		var stream: AudioStreamGenerator = AudioStreamGenerator.new()
		stream.mix_rate = Net.steam.voice_rate
		stream.buffer_length = VoiceChat.BUFFER_SECONDS
		speaker.stream = stream
		speaker.bus = BUS
		add_child(speaker)
		speaker.play()
		_voices[peer] = speaker
	_voices[peer].volume_db = MUFFLED_DB + linear_to_db(clampf(1.0 - distance / HEARD_WITHIN, 0.05, 1.0))
	var playback: AudioStreamGeneratorPlayback = _voices[peer].get_stream_playback() as AudioStreamGeneratorPlayback
	if playback != null:
		playback.push_buffer(frames.slice(0, playback.get_frames_available()))
