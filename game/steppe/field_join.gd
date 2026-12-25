class_name FieldJoin
extends RefCounted
## The steppe and the farm are one country (the artist's note of map set v23): the farm at the origin, the steppe turned half
## round beside it (`TO_FARM`). The game has them as two levels, and one turns into the other in the middle of the field
## (`SeamlessCut`). So each of the two levels also holds the piece of the other one's field that can be seen from there:
## round the cut both show the same ground, corn, wheat and lights at the same places.

## A point of the steppe's map -> the same point of the farm's map.
const TO_FARM: Transform3D = Transform3D(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(385.5, -2.1, 542.0))
## The moon stands still while the map is turned.
const HALF_TURN: float = 180.0
## What is seen of the farm's map from the steppe's field: its ground, track, wheat, trees, road and the lights of the way in.
const OF_THE_FARM: Array[String] = [
	"env_farm_ground", "env_farm_trail", "env_farm_field_seams_*", "env_farm_arrival_*", "env_field_*", "lamp_road_*",
	"farm_lantern_stake_*", "farm_beacon_halo*", "path_ride_*", "path_arrive_*",
]
## What is seen of the steppe's map from the farm's field, back to where nobody sees in the fog.
const OF_THE_STEPPE: Array[String] = [
	"env_field_chunk_loc03_*", "env_loc03_ground_03", "env_loc03_ground_04", "env_loc03_ground_05", "env_loc03_blend_*",
	"env_loc03_road_farm*", "env_loc03_rocks", "lamp_far_*", "trigger_field_enter", "path_field_guide_*",
]
## Strips of a field nearer to the join than this (metres) are worth having; the others are never seen from the other map.
const CHUNK_REACH: float = 230.0
const CHUNKS: String = "env_field_chunk_*"
## Where the two maps meet, on the farm's map.
const SEAM: Vector3 = Vector3(76.0, 0.0, 232.0)
## The invisible walls across the way that end each map when it stands alone.
const STEPPE_WALL: String = "loc03_bounds_farm_side"
const FARM_WALL: String = "env_farm_bounds_s"

## Made ready ahead of the farm's level (`prepare`).
static var _ready_made: Node3D


## The farm's piece in the steppe's level, and the way there open.
static func add_farm(level: Node3D, steppe: Node3D) -> Node3D:
	_open(steppe, STEPPE_WALL)
	var piece: Node3D = _piece_of(FarmsteadKit.MODEL, OF_THE_FARM, Transform3D.IDENTITY)
	piece.name = "FarmField"
	piece.transform = TO_FARM.affine_inverse()
	MapDress.materials(piece)
	PsxMaterial.apply_to(piece)
	WindSway.apply_to(piece, FarmsteadKit.CORN_FADE)
	FarmLights.apply_to(piece)
	RiversideKit.build_lights_and_led(piece)
	level.add_child(piece)
	return piece


## The steppe's piece in the farm's level, and the way there open.
static func add_steppe(level: Node3D, farm: Node3D) -> Node3D:
	_open(farm, FARM_WALL)
	var piece: Node3D = _ready_made if is_instance_valid(_ready_made) else _steppe_piece()
	_ready_made = null
	level.add_child(piece)
	return piece


## The farm is asked for soon (`FarmsteadKit.prepare`): its piece of the steppe is made outside the world.
static func prepare() -> void:
	forget()
	_ready_made = _steppe_piece()


static func forget() -> void:
	if is_instance_valid(_ready_made):
		_ready_made.free()
	_ready_made = null


static func _steppe_piece() -> Node3D:
	var piece: Node3D = _piece_of(SteppeKit.MODEL, OF_THE_STEPPE, TO_FARM)
	piece.name = "SteppeField"
	piece.transform = TO_FARM
	SteppeKit.dress(piece)
	RiversideKit.build_lights_and_led(piece)
	return piece


## A copy of a model with nothing in it but the pieces of these names. `to_farm` takes its points to the farm's map.
static func _piece_of(scene: PackedScene, names: Array[String], to_farm: Transform3D) -> Node3D:
	var model: Node3D = scene.instantiate() as Node3D
	_keep_only(model, names)
	for chunk: Node in model.find_children(CHUNKS, "MeshInstance3D", true, false):
		var strip: MeshInstance3D = chunk as MeshInstance3D
		var box: AABB = to_farm * (strip.transform * strip.get_aabb())
		if absf(box.get_center().z - SEAM.z) - box.size.z / 2.0 > CHUNK_REACH or absf(box.get_center().x - SEAM.x) - box.size.x / 2.0 > CHUNK_REACH:
			strip.free()
			continue
		strip.visibility_range_end = FarmsteadKit.FIELD_VIEW
		strip.visibility_range_end_margin = FarmsteadKit.FIELD_VIEW_MARGIN
	RiversideKit.two_sided_collision(model)
	return model


## True when `node` is to stay: it has one of the names, or something under it has.
static func _keep_only(node: Node, names: Array[String]) -> bool:
	var is_wanted: bool = false
	for child: Node in node.get_children():
		if names.any(func(pattern: String) -> bool: return String(child.name).match(pattern)) or _keep_only(child, names):
			is_wanted = true
		else:
			child.free()
	return is_wanted


static func _open(map: Node3D, wall: String) -> void:
	var node: Node = map.find_child(wall, true, false)
	if node == null:
		push_error("FieldJoin: no wall '%s' in the model" % wall)
		return
	node.get_parent().remove_child(node)
	node.free()
