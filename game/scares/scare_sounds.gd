class_name ScareSounds
extends RefCounted
## What the scares sound like: one table. The sounds made for them lie in `FOLDER` as <name>.ogg (or <name>_1.ogg to
## <name>_4.ogg, one is picked); as long as one is not there, the layers beside its name stand in for it, out of what the
## game has. Nothing else in the game names a scare's sound file.

const FOLDER: String = "res://assets/audio/sfx/scares/"
const TAKES: int = 4
## Soft mode: so much quieter (dB).
const SOFT_DB: float = -9.0
## name -> the layers that stand in for it: [source (as StoryNarrator.cue takes it), dB, pitch].
const TABLE: Dictionary[String, Array] = {
	# The cashier's scream: the crack of it, the torn voice, the weight under it.
	"cashier_scream": [
		["res://assets/audio/map_v15/door_slam.wav", 3.0, 1.35], ["ai:scream_toilet", 6.0, 0.62], ["ai:scream_far", 2.0, 0.5],
		["res://assets/audio/map_v15/thunder_near.wav", -4.0, 0.6],
	],
	# A compressor behind the glass gives up.
	"fridge_off": [["ai:lamp_die", -8.0, 0.55], ["world:latch_soft", 2.0, 0.7]],
	# All the lamps at once.
	"lights_out": [["ai:lamp_die", 2.0, 0.6], ["world:locker_shut", -4.0, 0.7]],
	"lights_on": [["ai:lamp_on", 0.0, 0.8]],
	"row_off": [["ai:lamp_die", 4.0, 0.7], ["world:latch_soft", 2.0, 0.6]],
	"hand_on_shoulder": [["world:body_cloth", 2.0, 0.8]],
	"palms_on_glass": [["world:glass_door_shut", 0.0, 0.7]],
}
## What hums as long as it is on: name -> [the loop, dB, pitch].
const LOOPS: Dictionary[String, Array] = {
	"fridge_hum": ["lamp_buzz_loop", -14.0, 0.42],
	"heart": ["", 0.0, 1.0],
}
const HEART: String = "res://assets/audio/sfx/heart_close.wav"


## The files made for this sound; none yet: empty.
static func own_files(sound: String) -> PackedStringArray:
	var found: PackedStringArray = []
	if ResourceLoader.exists(FOLDER + sound + ".ogg"):
		found.append(FOLDER + sound + ".ogg")
	for take: int in range(1, TAKES + 1):
		var path: String = "%s%s_%d.ogg" % [FOLDER, sound, take]
		if ResourceLoader.exists(path):
			found.append(path)
	return found


static func has(sound: String) -> bool:
	return TABLE.has(sound) or not own_files(sound).is_empty()


## The layers of a sound: [stream, dB, pitch].
static func layers(sound: String) -> Array[Array]:
	var made: Array[Array] = []
	var files: PackedStringArray = own_files(sound)
	if not files.is_empty():
		return [[load(files[randi() % files.size()]), 0.0, 1.0]]
	if not TABLE.has(sound):
		push_warning("ScareSounds: no sound called %s" % sound)
	for layer: Array in TABLE.get(sound, []):
		var stream: AudioStream = _stream(layer[0])
		if stream != null:
			made.append([stream, layer[1], layer[2]])
	return made


## A loop that is on until somebody stops it, or null.
static func loop(sound: String) -> AudioStream:
	var files: PackedStringArray = own_files(sound)
	if not files.is_empty():
		var own: AudioStreamOggVorbis = (load(files[0]) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		own.loop = true
		return own
	return AiSfx.loop(LOOPS[sound][0]) if LOOPS.has(sound) else null


static func loop_db(sound: String) -> float:
	return LOOPS[sound][1] if own_files(sound).is_empty() else -6.0


static func loop_pitch(sound: String) -> float:
	return LOOPS[sound][2] if own_files(sound).is_empty() else 1.0


## Loads them ahead: a file read in the moment of the hit is a jerk of the picture that gives it away.
static func warm(sounds: Array[String]) -> Array[Resource]:
	var held: Array[Resource] = []
	for sound: String in sounds:
		for file: String in own_files(sound):
			held.append(load(file))
		for layer: Array in TABLE.get(sound, []):
			held.append(_stream(layer[0]))
	return held


static func _stream(source: String) -> AudioStream:
	if source.begins_with("world:"):
		return WorldSfx.stream(source.trim_prefix("world:"))
	if AiSfx.is_ai(source):
		return AiSfx.stream(source)
	return load(source) as AudioStream
