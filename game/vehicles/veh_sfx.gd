class_name VehSfx
extends RefCounted
## The sounds of this package (crank, cough, glug, ratchet, shot ...): synthesised WAVs in assets/audio/sfx/vehicles/
## (credits and the "nobody has heard them" list: docs/chapters/vehicles_mechanics.md). A missing file plays the
## fallback library sound instead, never an error.

const FOLDER: String = "res://assets/audio/sfx/vehicles/%s.wav"
const FALLBACK: Dictionary[String, String] = {
	"crank": "engine_car", "cough": "hit_metal", "glug": "click", "ratchet": "hit_metal", "shot": "bang",
	"dry_click": "click", "jack": "hit_metal", "slurp": "click", "reload": "click", "rummage": "click",
}

static var _cache: Dictionary[String, AudioStream] = {}


static func stream(sound: String) -> AudioStream:
	if not _cache.has(sound):
		var path: String = FOLDER % sound
		if ResourceLoader.exists(path):
			_cache[sound] = load(path) as AudioStream
		else:
			return null
	return _cache[sound]


## A sound at a place; falls back to the shared library when the file is missing.
static func play_at(anchor: Node, sound: String, where: Vector3, volume_db: float = 0.0, pitch: float = 1.0, reach: float = 30.0) -> AudioStreamPlayer3D:
	if anchor == null or not anchor.is_inside_tree():
		return null
	var heard: AudioStream = stream(sound)
	if heard == null:
		return Sfx.play_at(anchor, FALLBACK.get(sound, "click"), where, volume_db, pitch, reach)
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = heard
	speaker.volume_db = volume_db
	speaker.pitch_scale = pitch
	speaker.max_distance = reach
	speaker.unit_size = 4.0
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	anchor.get_tree().root.add_child(speaker)
	speaker.global_position = where
	speaker.play()
	return speaker
