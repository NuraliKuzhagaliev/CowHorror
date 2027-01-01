class_name ScareSounds
extends RefCounted
## What the scares sound like: the one table where a scare's sound has a file. The game says what happens ("cashier_scream"), the
## table says what is played for it; to exchange a sound, change its row here.

const FOLDER: String = "res://assets/audio/sfx/scares/"
## A file has up to so many takes (<file>_1.ogg ...), of which one is picked.
const TAKES: int = 4
## Soft mode: so much quieter (dB).
const SOFT_DB: float = -9.0
## name -> its layers, all started together: [file in FOLDER without its ending, or a sound of the game ("ai:...", "world:..."),
## dB, pitch, and how far into the file it begins (seconds; none: from its start)].
## Measured in a film of the lab (tools/scare_lab/loudness.py): nothing before or after a hit may come near the hit itself.
const TABLE: Dictionary[String, Array] = {
	"cashier_scream": [["hit_man", 1.5, 1.0]],
	# Arman at the tenth fall (ArmanKnock).
	"arman_scream": [["hit_arman", 1.5, 1.0]],
	"fridge_stop_0": [["fridge_stop_1", 0.0, 1.0]],
	"fridge_stop_1": [["fridge_stop_2", 0.0, 1.0]],
	"fridge_stop_2": [["fridge_stop_3", 0.0, 1.0]],
	"fridge_stop_3": [["fridge_stop_4", 0.0, 1.0]],
	"lights_out": [["main_switch", -6.0, 1.0]],
	# Without the two false starts of that lamp.
	"lights_on": [["ai:lamp_on", -13.0, 0.9, 0.9]],
	"row_off": [["main_switch", -5.0, 0.86]],
	"breath_behind": [["breath_ear", -5.0, 1.0]],
	"hand_on_shoulder": [["palm_shoulder", 0.0, 1.0]],
	"palms_on_glass": [["glass_lean", 0.0, 1.0]],
	"till_print": [["till_print", -2.0, 1.0]],
	"dog_growl": [["dog_growl", -2.0, 1.0]],
	# Two rings out of the dark behind them (ThirdBell).
	"bell_behind_far": [["bell_cow_far", 4.0, 1.0]],
	"bell_behind_near": [["bell_cow_near", 2.0, 1.0]],
}
## What is heard until somebody stops it: name -> [file, dB, pitch].
const LOOPS: Dictionary[String, Array] = {
	"fridge_hum_0": ["fridge_hum_1_loop", 4.0, 1.0],
	"fridge_hum_1": ["fridge_hum_2_loop", 4.0, 1.0],
	"fridge_hum_2": ["fridge_hum_3_loop", 4.0, 1.0],
	"fridge_hum_3": ["fridge_hum_4_loop", 4.0, 1.0],
	# Arman's phone inside her (PhoneInHer).
	"phone_in_her": ["arman_ring_body_loop", 12.0, 1.0],
	# What a hush leaves in the ears: no silence is quite empty.
	"silence": ["silence_pressure_loop", -9.0, 1.0],
}
const HEART: String = "res://assets/audio/sfx/heart_close.wav"


## The files that may be played for one source, for a file of FOLDER.
static func files_of(source: String) -> PackedStringArray:
	var found: PackedStringArray = []
	if ResourceLoader.exists(FOLDER + source + ".ogg"):
		return [FOLDER + source + ".ogg"]
	for take: int in range(1, TAKES + 1):
		var path: String = "%s%s_%d.ogg" % [FOLDER, source, take]
		if ResourceLoader.exists(path):
			found.append(path)
	return found


static func has(sound: String) -> bool:
	return TABLE.has(sound)


## The layers of a sound: [stream, dB, pitch, seconds into it].
static func layers(sound: String) -> Array[Array]:
	var made: Array[Array] = []
	if not TABLE.has(sound):
		push_warning("ScareSounds: no sound called %s" % sound)
	for layer: Array in TABLE.get(sound, []):
		var stream: AudioStream = _stream(layer[0])
		if stream != null:
			made.append([stream, layer[1], layer[2], layer[3] if layer.size() > 3 else 0.0])
	return made


static func loop(sound: String) -> AudioStream:
	var heard: AudioStream = load(FOLDER + str(LOOPS[sound][0]) + ".ogg") as AudioStream
	if heard is AudioStreamOggVorbis:
		(heard as AudioStreamOggVorbis).loop = true
	return heard


static func loop_db(sound: String) -> float:
	return LOOPS[sound][1]


static func loop_pitch(sound: String) -> float:
	return LOOPS[sound][2]


## Loads them ahead: a file read in the moment of the hit is a jerk of the picture that gives it away. Hold on to what it returns.
static func warm(sounds: Array[String]) -> Array[Resource]:
	var held: Array[Resource] = []
	for sound: String in sounds:
		for layer: Array in TABLE.get(sound, []):
			for file: String in files_of(layer[0]):
				held.append(load(file))
	return held


static func _stream(source: String) -> AudioStream:
	if source.begins_with("world:"):
		return WorldSfx.stream(source.trim_prefix("world:"))
	if AiSfx.is_ai(source):
		return AiSfx.stream(source)
	var files: PackedStringArray = files_of(source)
	return load(files[randi() % files.size()]) as AudioStream if not files.is_empty() else null
