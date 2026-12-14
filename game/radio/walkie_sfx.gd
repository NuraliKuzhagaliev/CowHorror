class_name WalkieSfx
extends RefCounted
## The sounds of the radio and of the fuse panels: small synthesised files in assets/audio/sfx/radio (made by
## tools/make_radio_sounds.py, no downloads). Nobody has heard them yet (docs/chapters/monsters_radio_mechanics.md).

const FOLDER: String = "res://assets/audio/sfx/radio/%s.wav"
const NAMES: Array[String] = [
	"squelch_on", "squelch_off", "static_burst", "crackle", "arc", "relay_tick", "switch_clack", "trip_buzz", "dial_click",
]
const MAX_ONE_SHOTS: int = 16
const GROUP: StringName = &"walkie_sfx"

static var _cache: Dictionary[String, AudioStream] = {}


static func stream(sound: String) -> AudioStream:
	if not _cache.has(sound):
		var path: String = FOLDER % sound
		if not ResourceLoader.exists(path):
			push_warning("WalkieSfx: no sound called %s" % sound)
			return null
		_cache[sound] = load(path) as AudioStream
	return _cache[sound]


## A sound at a place in the world; it frees itself when it ends. `bus` is the SFX bus unless the radio bus is wanted.
static func play_at(anchor: Node, sound: String, where: Vector3, volume_db: float = 0.0, reach: float = 25.0, bus: StringName = &"") -> AudioStreamPlayer3D:
	var heard: AudioStream = stream(sound)
	if heard == null or anchor == null or not anchor.is_inside_tree():
		return null
	if anchor.get_tree().get_nodes_in_group(GROUP).size() >= MAX_ONE_SHOTS:
		return null
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = heard
	speaker.volume_db = volume_db
	speaker.max_distance = reach
	speaker.unit_size = 4.0
	speaker.bus = bus if bus != &"" else Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	speaker.add_to_group(GROUP)
	anchor.get_tree().root.add_child(speaker)
	speaker.global_position = where
	speaker.play()
	return speaker
