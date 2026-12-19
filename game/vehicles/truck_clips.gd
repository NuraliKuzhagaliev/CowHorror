class_name TruckClips
extends RefCounted
## The clips of getting into the pickup, one set per character (art_source/pickup/seat_clips.py: `seat_0` to `seat_7`,
## drawn going in and ending seated), and the spot beside the truck each of them starts from.

const LIBRARY: StringName = &"truck"
## In the order of Player.BODY_MODELS.
const FILES: Array[PackedScene] = [
	preload("res://assets/models/vehicles/pickup/seats_timur.glb"), preload("res://assets/models/vehicles/pickup/seats_p2.glb"),
	preload("res://assets/models/vehicles/pickup/seats_p3.glb"), preload("res://assets/models/vehicles/pickup/seats_p4.glb"),
]

static var _libraries: Dictionary[int, AnimationLibrary] = {}


static func spot(character: int, seat: int) -> Vector3:
	var at: Vector2 = TruckSpots.SPOTS[clampi(character, 0, TruckSpots.SPOTS.size() - 1)][seat]
	return Vector3(at.x, 0.0, at.y)


## Gives a character's AnimationPlayer its clips (once).
static func add_to(player: AnimationPlayer, character: int) -> void:
	if player.has_animation_library(LIBRARY):
		return
	if not _libraries.has(character):
		var source: Node = FILES[character].instantiate()
		var from: AnimationPlayer = source.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var library: AnimationLibrary = AnimationLibrary.new()
		for clip: StringName in from.get_animation_list():
			var animation: Animation = from.get_animation(clip)
			animation.loop_mode = Animation.LOOP_NONE
			library.add_animation(clip, animation)
		_libraries[character] = library
		source.free()
	player.add_animation_library(LIBRARY, _libraries[character])


static func full_name(seat: int) -> StringName:
	return StringName("%s/%s" % [LIBRARY, TruckLayout.clip_name(seat)])
