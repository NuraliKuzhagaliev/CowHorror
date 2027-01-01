class_name AiSfx
extends RefCounted
## Sounds generated with ElevenLabs SFX v3 for chapter 1 (docs/AI_SOUNDS_CH1.md), in assets/audio/sfx/ai. Some
## replace older files in place (the cow bell, the herd moo, the chase loop, the bike layers and the footsteps keep
## their old paths); everything else lives here.
##
## A set has several takes: a cue source "ai:<set>" (StoryNarrator.cue, make_speaker) or AiSfx.path("<set>") picks
## one, never the same take twice in a row. Single files are used by path (AiSfx.file("<set>")).

const PREFIX: String = "ai:"
const FOLDER: String = "res://assets/audio/sfx/ai/%s_%d.ogg"
const LOOP_FOLDER: String = "res://assets/audio/sfx/ai/%s.ogg"

## Set -> how many takes (files are <set>_1 ... <set>_N).
const SETS: Dictionary[String, int] = {
	"cow_far": 4, "cow_moo": 5, "cow_alert": 2, "cow_growl": 3, "cow_bell": 4, "cow_roar": 3, "cow_breath": 2, "cow_step": 5,
	"wind_gust": 1, "corn_stalker": 1, "bridge_break": 1, "scream_toilet": 1, "scream_far": 1, "drag": 1,
	"bike_bell": 1, "bike_brake": 1, "bell_one": 1, "bell_hurried": 2, "bell_weak": 1,
	# Map set v23 (tools/make_v23_sounds.py).
	"gate_ram": 2, "gate_burst": 1, "wire_spark": 2, "cupboard": 2, "drawer": 2, "bridge_strip": 1,
	"corn_rush": 3, "bike_pile": 1, "toilet_claws": 1, "under_map": 1,
	# Behind the lone tree (tools/make_road_sounds.py).
	"arman_hum": 2, "bridge_water": 1, "breath_huge": 1, "lamp_die": 2, "lamp_on": 1,
	# The locusts (tools/make_swarm_sounds.py).
	"fence_burst": 1, "fence_groan": 1, "swarm_rise": 1, "swarm_tail": 1, "locust_pass": 4, "locust_hit": 7, "locust_crunch": 6, "board_fall": 1,
	# They knock at the door of the toilet, and he knocks back (tools/make_arman_sounds.py).
	"wc_knock": 2, "wc_knock_back": 1,
	# What the light tells (tools/make_light_sounds.py): he walks overhead, a bulb swings, a moth knocks on the glass.
	"board_groan": 3, "dust_sift": 3, "bulb_wire": 3, "moth_tick": 4,
	# The town that answers (tools/make_town_sounds.py).
	"laugh_male": 2, "laugh_female": 2, "car_horn": 2, "yard": 5, "rod_reel": 1,
}
## Loops (one file each, played with loop on).
const LOOPS: Array[String] = [
	"cow_hooves_loop", "amb_night_field", "amb_dusk_river", "amb_corn_ride", "amb_wind_gusts", "lamp_buzz_loop",
	"amb_insects_night", "swarm_roar", "cricket_1", "cricket_2", "cricket_3",
	"breath_male_heavy", "breath_male_exhausted", "breath_female_heavy", "breath_female_exhausted",
	"tyre_leak", "amb_dead_air",
	"car_road_loop", "tv_window_loop",
]

static var _last: Dictionary[String, int] = {}
static var _cache: Dictionary[String, AudioStream] = {}


static func is_ai(source: String) -> bool:
	return source.begins_with(PREFIX)


## A take of `set_name` (with or without the "ai:" prefix), not the one picked last time.
static func path(set_name: String) -> String:
	var key: String = set_name.trim_prefix(PREFIX)
	var count: int = int(SETS.get(key, 0))
	if count <= 0:
		push_warning("AiSfx: no set called %s" % key)
		return ""
	var last: int = int(_last.get(key, 0))
	var take: int = FootstepBank.pick(count, last, randf())
	_last[key] = take
	return FOLDER % [key, take]


## The first take of a set: for sets of one file.
static func file(set_name: String) -> String:
	return FOLDER % [set_name.trim_prefix(PREFIX), 1]


## A take of a set as a stream (cached).
static func stream(set_name: String) -> AudioStream:
	return _load(path(set_name))


## A take by its path, as `path` gives it (the host picks, the other peers are told); null when it is no such file.
static func stream_at(take: String) -> AudioStream:
	return _load(take) if take.begins_with(FOLDER.get_base_dir()) and ResourceLoader.exists(take) else null


## A loop's stream with looping switched on (cached, so every user shares one).
static func loop(loop_name: String) -> AudioStream:
	var heard: AudioStream = _load(LOOP_FOLDER % loop_name)
	if heard is AudioStreamOggVorbis:
		(heard as AudioStreamOggVorbis).loop = true
	return heard


## A take of a set at a place in the world (like Sfx.play_at); it frees itself when it ends.
static func play_at(anchor: Node, set_name: String, where: Vector3, volume_db: float = 0.0, reach: float = 30.0) -> AudioStreamPlayer3D:
	var heard: AudioStream = stream(set_name)
	if heard == null or anchor == null or not anchor.is_inside_tree():
		return null
	if anchor.get_tree().get_nodes_in_group(Sfx.GROUP).size() >= Sfx.MAX_ONE_SHOTS:
		return null
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = heard
	speaker.volume_db = volume_db
	speaker.pitch_scale = randf_range(0.97, 1.03)
	speaker.max_distance = reach
	speaker.unit_size = 4.0
	speaker.bus = Settings.BUS_SFX
	speaker.area_mask = 1
	speaker.finished.connect(speaker.queue_free)
	speaker.add_to_group(Sfx.GROUP)
	anchor.get_tree().root.add_child(speaker)
	speaker.global_position = where
	speaker.play()
	return speaker


## Every file the lists promise, for the test that keeps them honest.
static func all_paths() -> Array[String]:
	var paths: Array[String] = []
	for key: String in SETS:
		for take: int in range(1, SETS[key] + 1):
			paths.append(FOLDER % [key, take])
	for loop_name: String in LOOPS:
		paths.append(LOOP_FOLDER % loop_name)
	return paths


static func _load(resource_path: String) -> AudioStream:
	if resource_path.is_empty():
		return null
	if not _cache.has(resource_path):
		_cache[resource_path] = load(resource_path) as AudioStream
	return _cache[resource_path]
