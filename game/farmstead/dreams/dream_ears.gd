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
	&"death": "res://assets/audio/sfx/farmer/roar_1.ogg", &"door": "res://assets/audio/dream/dream_door_open.wav",
	&"door_locked": "res://assets/audio/dream/dream_door_locked.wav", &"leap": "res://assets/audio/dream/dream_rush.wav",
	&"hush": "res://assets/audio/dream/dream_hush.wav", &"abyss": "res://assets/audio/dream/dream_abyss.wav",
	&"crack": "res://assets/audio/dream/dream_crack_2.wav", &"corn": "res://assets/audio/dream/crop_rush.wav",
	&"torch_out": "res://assets/audio/map_v15/lamp_pop.wav", &"faceless": "res://assets/audio/dream/dream_crack_1.wav",
	&"hit_1": "res://assets/audio/dream/dream_hit_1.wav", &"hit_2": "res://assets/audio/dream/dream_hit_2.wav",
	&"hit_3": "res://assets/audio/dream/dream_hit_3.wav", &"fire_out": "res://assets/audio/dream/dream_fire_out.wav",
	&"servo": "res://assets/audio/dream/dream_servo.wav", &"relay": "res://assets/audio/dream/dream_relay.wav",
	&"creak": "res://assets/audio/dream/dream_creak.wav",
	&"door_eases": "res://assets/audio/dream/dream_door_open.wav",
}
const LEVELS: Dictionary[StringName, float] = {
	&"whisper": -6.0, &"steps": -2.0, &"bell": -6.0, &"whistle": -10.0, &"scream": -6.0, &"slam": 0.0, &"breath": 0.0,
	&"behind": 2.0, &"runner": -4.0, &"jump": 0.0, &"dark": -6.0, &"flash": -8.0, &"death": 2.0, &"faceless": 4.0,
	&"door": -5.0, &"door_locked": -4.0, &"leap": 1.0, &"hush": -9.0, &"abyss": -8.0, &"crack": 4.0,
	&"corn": 0.0, &"door_eases": -13.0,
	&"torch_out": -14.0, &"hit_1": -1.0, &"hit_2": -1.0, &"hit_3": -1.0, &"fire_out": -3.0, &"servo": -4.0, &"relay": -2.0,
	&"creak": -3.0,
}
const BEDS: Dictionary[StringName, String] = {
	&"bridge": "res://assets/audio/sfx/ai/lamp_buzz_loop.ogg", &"house": "res://assets/audio/sfx/ai/lamp_buzz_loop.ogg",
	&"field": "res://assets/audio/sfx/ai/amb_night_field.ogg", &"tree": "res://assets/audio/sfx/ai/amb_wind_gusts.ogg",
}
const BED_DB: Dictionary[StringName, float] = {&"bridge": -26.0, &"house": -22.0, &"field": -12.0, &"tree": -10.0}
## After a right mark everything falls silent for so long, down by so much, and the heart beats slower.
const HUSH_SECONDS: float = 2.4
const HUSH_DB: float = -30.0
const HUSH_RATE: float = 1.6
const SILENCE_RATE: float = 2.5
## These are as loud as they are at the ear, however near.
const NEVER_LOUDER: Array[StringName] = [&"hit_1", &"hit_2", &"hit_3"]
## Beats a minute and loudness of one's own heart: hushed, at nought, at -100 of the scale.
const HEART_HUSHED: float = 44.0
const HEART: Vector2 = Vector2(66.0, 138.0)
const HEART_DB: Vector2 = Vector2(-22.0, -8.0)
const STATIC: String = "res://assets/audio/sfx/radio/crackle.wav"

## Peer -> the player that says their voice into the dream.
var _voices: Dictionary[int, AudioStreamPlayer] = {}
var _static: AudioStreamPlayer
var _bed: AudioStreamPlayer
var _bed_db: float = 0.0
var _heart: AudioStreamPlayer
## How bad the scale stands (0..1), below 0 before one knows that it is a dream: then no heart is heard.
var dread: float = -1.0
var _hush_for: float = 0.0
var _hush: float = 0.0
## Silence before a fright (`silence`): the heart goes on beating.
var _silence_for: float = 0.0
var _silent: float = 0.0
var _beat: float = 0.0


static func create(theme: StringName) -> DreamEars:
	var ears: DreamEars = DreamEars.new()
	ears.name = "Ears"
	ears._bed_db = BED_DB[theme]
	ears._bed = ears._loop(BEDS[theme], BED_DB[theme])
	ears._heart = AudioStreamPlayer.new()
	ears._heart.stream = StressFx.heartbeat_sound()
	ears._heart.bus = AudioMix.SFX
	ears.add_child(ears._heart)
	ears._static = ears._loop(STATIC, -80.0)
	return ears


func _enter_tree() -> void:
	ensure_bus()


## Each frame anew: the settings menu sets the buses again when it closes.
func _process(delta: float) -> void:
	_mute_the_farm(true)
	_hush_for = maxf(_hush_for - delta, 0.0)
	_hush = move_toward(_hush, 1.0 if _hush_for > 0.0 else 0.0, delta * HUSH_RATE)
	_silence_for = maxf(_silence_for - delta, 0.0)
	_silent = move_toward(_silent, 1.0 if _silence_for > 0.0 else 0.0, delta * SILENCE_RATE)
	_bed.volume_db = _bed_db + HUSH_DB * hushed()
	if dread < 0.0:
		return
	_beat += delta * lerpf(lerpf(HEART.x, HEART.y, dread), HEART_HUSHED, _hush) / 60.0
	if _beat >= 1.0:
		_beat = 0.0
		_heart.volume_db = lerpf(HEART_DB.x, HEART_DB.y, dread)
		_heart.play()


## How silent it is (0..1).
func hushed() -> float:
	return maxf(_hush, _silent)


## The dream holds its breath for so long: what comes then is heard twice as well. Sometimes nothing comes.
func silence(seconds: float) -> void:
	_silence_for = maxf(_silence_for, seconds)


func end_silence() -> void:
	_silence_for = 0.0


## A right mark was reached: that is all that tells it.
func hush(at: Vector3) -> void:
	_hush_for = HUSH_SECONDS
	play(&"hush", at)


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
	if what in NEVER_LOUDER:
		speaker.pitch_scale = randf_range(0.96, 1.04)
		speaker.max_db = LEVELS[what]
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
		speaker.stream = LiveVoice.stream(VoiceChat.BUFFER_SECONDS)
		speaker.bus = BUS
		add_child(speaker)
		speaker.play()
		_voices[peer] = speaker
	_voices[peer].volume_db = MUFFLED_DB + linear_to_db(clampf(1.0 - distance / HEARD_WITHIN, 0.05, 1.0))
	var playback: AudioStreamGeneratorPlayback = _voices[peer].get_stream_playback() as AudioStreamGeneratorPlayback
	if playback != null:
		playback.push_buffer(frames.slice(0, playback.get_frames_available()))
