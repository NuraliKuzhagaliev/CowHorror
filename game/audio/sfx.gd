class_name Sfx
extends RefCounted
## One-shot sound effects from the CC0 library in assets/audio/sfx/lib (see
## assets/audio/CREDITS.md for where every sound came from and tools/import_sfx.py for how it
## was prepared). A name with several recordings is picked at random so repeats do not sound
## like a machine gun. Everything plays on the SFX bus, so the settings sliders still work.

const FOLDER: String = "res://assets/audio/sfx/lib/%s.ogg"
## More one-shots than this at once are dropped (a crowd of events must not turn into noise).
const MAX_ONE_SHOTS: int = 24
const GROUP: StringName = &"sfx_one_shot"

## Sounds with several recordings: name -> how many (files are name_1 ... name_N).
const VARIANTS: Dictionary[String, int] = {
	"hit_wood": 4, "hit_metal": 3, "monster_snarl": 6, "hurt": 4, "bang": 4, "click": 3,
	"switch": 3, "keys": 3,
}
## Sounds that are one recording.
const SINGLE: Array[String] = [
	"door_open", "door_close", "door_creak_open", "door_creak_close", "door_locked", "door_unlock",
	"slam_wood", "slam_metal", "glass_break", "engine_car", "generator",
]
## Loops that are a whole layered ride sound (VehicleRideSound), not one file.
const RIDE_LOOPS: Array[String] = ["engine_bike", "engine_car"]

static var _cache: Dictionary[String, AudioStream] = {}


## Every file the lists above promise, for the test that keeps them honest.
static func all_names() -> Array[String]:
	var names: Array[String] = []
	names.append_array(SINGLE)
	for base: String in VARIANTS:
		for index: int in range(1, VARIANTS[base] + 1):
			names.append("%s_%d" % [base, index])
	return names


static func stream(sound: String) -> AudioStream:
	var file: String = sound
	if VARIANTS.has(sound):
		file = "%s_%d" % [sound, randi_range(1, VARIANTS[sound])]
	if not _cache.has(file):
		var path: String = FOLDER % file
		if not ResourceLoader.exists(path):
			push_warning("Sfx: no sound called %s" % file)
			return null
		_cache[file] = load(path) as AudioStream
	return _cache[file]


## A sound at a place in the world; it frees itself when it ends.
static func _is_crowded(anchor: Node) -> bool:
	return anchor.get_tree().get_nodes_in_group(GROUP).size() >= MAX_ONE_SHOTS


static func play_at(anchor: Node, sound: String, where: Vector3, volume_db: float = 0.0, pitch: float = 1.0, reach: float = 30.0) -> AudioStreamPlayer3D:
	var heard: AudioStream = stream(sound)
	if heard == null or anchor == null or not anchor.is_inside_tree() or _is_crowded(anchor):
		return null
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = heard
	speaker.volume_db = volume_db
	speaker.pitch_scale = pitch * randf_range(0.94, 1.06)
	speaker.max_distance = reach
	speaker.unit_size = 4.0
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	speaker.add_to_group(GROUP)
	anchor.get_tree().root.add_child(speaker)
	speaker.global_position = where
	speaker.play()
	return speaker


## A sound with no place: the interface, or the player's own body.
static func play_flat(anchor: Node, sound: String, volume_db: float = 0.0) -> AudioStreamPlayer:
	var heard: AudioStream = stream(sound)
	if heard == null or anchor == null or not anchor.is_inside_tree() or _is_crowded(anchor):
		return null
	var speaker: AudioStreamPlayer = AudioStreamPlayer.new()
	speaker.stream = heard
	speaker.volume_db = volume_db
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	speaker.add_to_group(GROUP)
	anchor.get_tree().root.add_child(speaker)
	speaker.play()
	return speaker


## A looping machine sound that follows its parent; pitch and loudness are set by the caller.
## "engine_bike" and "engine_car" give a VehicleRideSound instead: a bicycle has no motor (tyres, freewheel, chain),
## a car's engine gets tyres under it, and both set their own pitch and levels from the vehicle's speed, so
## `volume_db` is not used for them.
static func make_loop(sound: String, parent: Node3D, volume_db: float, reach: float = 40.0) -> AudioStreamPlayer3D:
	if RIDE_LOOPS.has(sound):
		return _make_ride_sound(sound, parent, reach)
	var heard: AudioStream = stream(sound)
	if heard == null:
		return null
	if heard is AudioStreamOggVorbis:
		(heard as AudioStreamOggVorbis).loop = true
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = heard
	speaker.volume_db = volume_db
	speaker.max_distance = reach
	speaker.unit_size = 5.0
	speaker.bus = Settings.BUS_SFX
	parent.add_child(speaker)
	return speaker


static func _make_ride_sound(sound: String, parent: Node3D, reach: float) -> VehicleRideSound:
	var engine: AudioStream = null
	if sound == "engine_car":
		engine = stream("engine_car")
		if engine is AudioStreamOggVorbis:
			(engine as AudioStreamOggVorbis).loop = true
	var ride: VehicleRideSound = VehicleRideSound.create(
		VehicleRideSound.Kind.BIKE if sound == "engine_bike" else VehicleRideSound.Kind.CAR, engine
	)
	ride.max_distance = reach
	ride.unit_size = 5.0
	ride.bus = Settings.BUS_SFX
	parent.add_child(ride)
	return ride
