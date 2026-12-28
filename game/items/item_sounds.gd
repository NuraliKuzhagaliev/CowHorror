class_name ItemSounds
extends RefCounted
## The sounds of the hand-held things (phone, camcorder, lighter, flashlights): assets/audio/sfx/items/<name>.wav, on the
## SFX bus like everything `Sfx` plays.

const FOLDER: String = "res://assets/audio/sfx/items/%s.wav"
## Sounds with several recordings: name -> how many (name_1 ... name_N).
const VARIANTS: Dictionary[String, int] = {
	"lighter_strike": 2, "fl_shake": 3, "hand_out": 3, "hand_in": 2, "take_light": 3, "take_soft": 3, "take_metal": 3, "take_heavy": 2,
	"eat_bite": 3, "drink_gulp": 3,
}
## No more of them at once: whatever a friend's game sends, nobody drowns in clicks.
const MOST: int = 20
const GROUP: StringName = &"item_one_shot"
## A thing is taken with the sound of what it is made of: heavy, metal (what lands like metal), soft (food in paper), light.
const SOFT: Array[StringName] = [&"chocolate", &"kurt", &"matches"]
const GLASS: Array[StringName] = [&"bottle"]


static func stream(sound: String) -> AudioStreamWAV:
	var file: String = "%s_%d" % [sound, randi_range(1, VARIANTS[sound])] if VARIANTS.has(sound) else sound
	var path: String = FOLDER % file
	if not ResourceLoader.exists(path):
		push_warning("ItemSounds: no sound called %s" % file)
		return null
	return load(path) as AudioStreamWAV


## A sound that plays from `parent` once.
static func play(parent: Node3D, sound: String, volume_db: float = 0.0, reach: float = 12.0) -> AudioStreamPlayer3D:
	if parent == null or not parent.is_inside_tree() or parent.get_tree().get_node_count_in_group(GROUP) >= MOST:
		return null
	var speaker: AudioStreamPlayer3D = _speaker(parent, stream(sound), volume_db, reach)
	if speaker != null:
		speaker.add_to_group(GROUP)
		speaker.finished.connect(speaker.queue_free)
		speaker.play()
	return speaker


## The same at a point of the world, for a thing that goes elsewhere meanwhile.
static func play_at(near: Node3D, sound: String, at: Vector3, volume_db: float = 0.0, reach: float = 12.0) -> void:
	var speaker: AudioStreamPlayer3D = play(near, sound, volume_db, reach)
	if speaker != null:
		speaker.top_level = true
		speaker.global_position = at


## Which of the taking sounds a thing has.
static func weight_of(data: ItemData) -> String:
	if data.is_heavy:
		return "heavy"
	if ItemCatalog.id_of(data) in SOFT:
		return "soft"
	return "metal" if data.impact_sound == "hit_metal" else "light"


## Which of the laying-down sounds a thing has (WorldSfx "set_...").
static func touch_of(data: ItemData) -> String:
	if ItemMatter.is_a_lift(data):
		return "heavy"
	return "glass" if ItemCatalog.id_of(data) in GLASS else weight_of(data)


## A sound that goes round until its speaker is stopped. It does not start by itself.
static func make_loop(parent: Node3D, sound: String, volume_db: float = 0.0, reach: float = 12.0) -> AudioStreamPlayer3D:
	return _speaker(parent, looped(sound), volume_db, reach)


static func looped(sound: String) -> AudioStreamWAV:
	var heard: AudioStreamWAV = stream(sound)
	if heard == null:
		return null
	heard = heard.duplicate() as AudioStreamWAV
	heard.loop_mode = AudioStreamWAV.LOOP_FORWARD
	heard.loop_end = int(heard.get_length() * heard.mix_rate)
	return heard


static func _speaker(parent: Node3D, heard: AudioStream, volume_db: float, reach: float) -> AudioStreamPlayer3D:
	if heard == null or parent == null or not parent.is_inside_tree():
		return null
	var speaker: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	speaker.stream = heard
	speaker.volume_db = volume_db
	speaker.max_distance = reach
	speaker.unit_size = 3.0
	speaker.bus = Settings.BUS_SFX
	parent.add_child(speaker)
	return speaker
