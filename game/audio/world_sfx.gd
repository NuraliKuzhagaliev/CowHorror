class_name WorldSfx
extends RefCounted
## What the things one touches sound like (tools/make_world_sounds.py): drawers, bolts, the parts of the truck, the shop.
## A movement has one sound for its start and one for its stop, played when the thing stands. Any sound of the game can be
## named here: these by their own name, others with the library before it ("veh:glug", "lib:keys", "ai:drag").

const FOLDER: String = "res://assets/audio/sfx/world/%s_%d.wav"
## Set -> how many takes (files are <set>_1 ... <set>_N).
const SETS: Dictionary[String, int] = {
	"banknote": 2, "battery_clamp": 2, "battery_set": 1, "belt_snap": 1, "belt_stretch": 3, "bike_stand": 2, "body_cloth": 1,
	"body_hay": 1, "body_thud": 2, "bolt_clank": 1, "bolt_scrape": 3, "cage_swing": 2, "cap_unscrew": 1, "chest_open": 2,
	"chest_shut": 2, "counter_bell": 1, "cupboard_open": 3, "cupboard_shut": 3, "dog_eat": 2, "dog_happy": 1, "door_shove": 2,
	"drawer_slide": 3, "drawer_stop": 3, "freezer_open": 1, "fridge_open": 2, "fridge_shut": 2, "glass_door_open": 2,
	"glass_door_shut": 2, "goods_down": 2, "grass_pick": 1, "grate_screech": 2, "jack_hiss": 1, "jack_stroke": 3, "key_in": 1,
	"board_creak": 3, "jacket_catch": 1, "jacket_stretch": 1, "jacket_tear": 1,
	"locker_open": 2, "locker_shut": 2, "machine_drop": 2, "machine_kick": 1, "nozzle_dry": 2,
	"nozzle_hang": 1, "nozzle_lift": 1, "nut_turn": 4, "rummage_empty": 3, "shop_bell": 1, "tap_run": 1, "tarp_fall": 1,
	"tarp_pull": 2, "till_drawer": 1, "till_shut": 1, "tin_shake": 1, "wheel_set": 1,
	# The hands (tools/make_touch_sounds.py).
	"set_glass": 2, "set_metal": 2, "set_light": 2, "set_soft": 1, "set_heavy": 2, "on_wood": 2, "on_metal": 2, "on_stone": 1, "on_ground": 1,
	"spanner_on": 2, "nut_squeal": 2, "nut_crack": 3, "nut_drop": 2, "water_slosh": 3, "fuel_slosh": 3, "matches_rattle": 2,
	"wood_tighten": 2, "latch_soft": 1,
	# What the farm tells (tools/farmer/make_story_sounds.py).
	"chalk_stroke": 3, "cloth_fall": 2, "enamel_clink": 3, "lamp_out": 2, "tag_tick": 3, "tag_wire": 1,
	# The flat tyres (tools/make_road_sounds.py).
	"pump_push": 3, "tape_pull": 3, "tape_tear": 1, "thorn_pop": 2, "thorn_tick": 2, "tyre_rub": 3,
}

static var _last: Dictionary[String, int] = {}


static func has(sound: String) -> bool:
	return SETS.has(sound)


## A take of a set, not the one heard last time; null when there is no such sound.
static func stream(sound: String) -> AudioStream:
	if not SETS.has(sound):
		push_warning("WorldSfx: no sound called %s" % sound)
		return null
	var take: int = FootstepBank.pick(SETS[sound], int(_last.get(sound, 0)), randf())
	_last[sound] = take
	return load(FOLDER % [sound, take]) as AudioStream


## A sound at a place in the world; it frees itself when it ends.
static func play_at(anchor: Node, sound: String, where: Vector3, volume_db: float = 0.0, pitch: float = 1.0, reach: float = 16.0) -> AudioStreamPlayer3D:
	if sound == "" or anchor == null or not anchor.is_inside_tree():
		return null
	match sound.get_slice(":", 0):
		"veh":
			return VehSfx.play_at(anchor, sound.get_slice(":", 1), where, volume_db, pitch, reach)
		"lib":
			return Sfx.play_at(anchor, sound.get_slice(":", 1), where, volume_db, pitch, reach)
		"ai":
			return AiSfx.play_at(anchor, sound.get_slice(":", 1), where, volume_db, reach)
	if anchor.get_tree().get_node_count_in_group(Sfx.GROUP) >= Sfx.MAX_ONE_SHOTS:
		return null
	var heard: AudioStream = stream(sound)
	if heard == null:
		return null
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = heard
	speaker.volume_db = volume_db
	speaker.pitch_scale = pitch * randf_range(0.95, 1.05)
	speaker.max_distance = reach
	speaker.unit_size = 4.0
	speaker.bus = Settings.BUS_SFX
	speaker.finished.connect(speaker.queue_free)
	speaker.add_to_group(Sfx.GROUP)
	anchor.get_tree().root.add_child(speaker)
	speaker.global_position = where
	speaker.play()
	return speaker
