class_name FieldSfx
extends RefCounted
## The sounds of the hunt in the field (tools/make_field_sounds.py). Each has a level, a distance at which it is at that
## level and a reach, so that a thud beside the wheel and one across the field are the same claw. Not even a fly is heard on
## her: since the swarm no insect is, that whole night.

const FOLDER: String = "res://assets/audio/sfx/field/%s.ogg"
## Set -> how many takes (files are <set>_1 ... <set>_N).
const SETS: Dictionary[String, int] = {
	"breath_in": 1, "breath_out": 1, "burst": 1, "claw_far": 3, "claw_near": 4, "crack": 2, "drip": 3, "earth": 2, "heart": 1,
	"joint": 2, "limb": 2, "pull": 1, "slap": 4, "stab": 2, "stalks": 4, "throat": 1, "whistle_far": 2,
}
const LOOPS: Array[String] = ["under_loop"]
## Set -> level (dB), full at (m), heard to (m).
const SPECS: Dictionary[String, Vector3] = {
	"breath_in": Vector3(2.0, 1.4, 30.0), "breath_out": Vector3(3.0, 1.4, 30.0), "burst": Vector3(5.0, 16.0, 160.0),
	"claw_far": Vector3(-2.5, 22.0, 140.0), "claw_near": Vector3(7.0, 5.0, 45.0), "crack": Vector3(4.0, 9.0, 50.0),
	"drip": Vector3(2.0, 2.0, 14.0), "earth": Vector3(2.0, 4.0, 25.0), "joint": Vector3(4.0, 4.5, 40.0), "limb": Vector3(4.0, 6.0, 40.0),
	"pull": Vector3(4.0, 4.0, 40.0), "slap": Vector3(0.0, 1.0, 8.0), "stab": Vector3(4.0, 7.0, 90.0), "stalks": Vector3(5.0, 7.0, 60.0),
	"throat": Vector3(3.0, 3.0, 25.0), "whistle_far": Vector3(4.5, 32.0, 400.0),
}

static var _last: Dictionary[String, int] = {}
static var _cache: Dictionary[String, AudioStream] = {}


## A take of a set, not the one heard last time.
static func stream(sound: String) -> AudioStream:
	var take: int = FootstepBank.pick(SETS[sound], int(_last.get(sound, 0)), randf())
	_last[sound] = take
	return _load("%s_%d" % [sound, take])


static func one(sound: String, take: int) -> AudioStream:
	return _load("%s_%d" % [sound, take])


static func loop(sound: String) -> AudioStream:
	var heard: AudioStream = _load(sound)
	(heard as AudioStreamOggVorbis).loop = true
	return heard


## Gives a speaker the level and the reach of a set.
static func tune(speaker: AudioStreamPlayer3D, sound: String, softer: float = 0.0) -> void:
	var spec: Vector3 = SPECS[sound]
	speaker.volume_db = spec.x + softer
	speaker.unit_size = spec.y
	speaker.max_distance = spec.z


## What is left of a set at this distance, against its file (dB).
static func gain_at(sound: String, distance: float, softer: float = 0.0) -> float:
	var spec: Vector3 = SPECS[sound]
	return CowVoice.speaker_gain(spec.x + softer, spec.y, spec.z, distance)


static func all_paths() -> Array[String]:
	var paths: Array[String] = []
	for sound: String in SETS:
		for take: int in range(1, SETS[sound] + 1):
			paths.append(FOLDER % ("%s_%d" % [sound, take]))
	for sound: String in LOOPS:
		paths.append(FOLDER % sound)
	return paths


static func _load(file: String) -> AudioStream:
	if not _cache.has(file):
		_cache[file] = load(FOLDER % file) as AudioStream
	return _cache[file]
