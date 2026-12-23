class_name FarmsteadKit
extends RefCounted
## The artist's farm (assets/farm/models/env_farm.glb, notes: docs/ASSETS_farm.md): a fenced yard in the corn with a
## ruined house, a barn with cages, a hayloft, a cowshed, a garage and a slaughterhouse with a locked basement. The
## model is used as it is: its coordinates are the world's (north is -Z, the gate is in the east, +X).

const MODEL: PackedScene = preload("res://assets/farm/models/env_farm.glb")
## Blood, bones and carcasses, a layer of its own in the same coordinates.
const GORE: PackedScene = preload("res://assets/farm/models/env_farm_gore.glb")
const CORN_FADE: Vector2 = Vector2(0.6, 3.0)
## Leaf in the model -> name of the door and where it is shut (degrees): the artist left most of them ajar.
## The leaves not listed here stay as they are (the big barn doors, the torn one of the slaughterhouse).
const DOORS: Dictionary[String, Array] = {
	"farm_house_door_main": ["HouseDoor", 90.0], "farm_house_door_bedroom": ["BedroomDoor", 0.0],
	"farm_house_door_ruined": ["RuinedRoomDoor", 0.0], "farm_cowshed_door": ["CowshedDoor", 0.0],
	"farm_house_door_north": ["HouseNorthDoor", 0.0], "farm_house_door_west": ["HouseWestDoor", -90.0],
	"farm_garage_back_door": ["GarageBackDoor", 90.0],
	"cage_barn_door_01": ["BarnCage1", 0.0], "cage_barn_door_02": ["BarnCage2", 0.0], "cage_barn_door_03": ["BarnCage3", 0.0],
	"farm_basement_door": ["BasementDoor", 90.0],
	"cage_basement_door": ["BasementCage", -90.0], "farm_shelter_door": ["ShelterDoor", 0.0],
	"cage_door_01": ["BasementCage1", 0.0], "cage_door_02": ["BasementCage2", 0.0],
	"cage_door_03": ["BasementCage3", 0.0], "cage_door_04": ["BasementCage4", 0.0],
}
## Chained by the artist: nobody gets in before the story allows it.
const LOCKED: Array[String] = ["BasementDoor", "ShelterDoor"]

## A ring of plaster chips in the living room of the house that belongs to no wall: it hung in the air in the middle of
## the room. Its place in the model (metres).
const LOOSE_PLASTER: AABB = AABB(Vector3(53.9, 1.6, -38.75), Vector3(1.2, 1.15, 0.32))
const PLASTER_MESH: String = "farm_house_decals"

## Pieces of a later moment that the artist put into the same model: fresh earth at the opened ways underground
## (`reveal_underground`), the blood where the cow caught the farmer, the torn chain, the dents of the garage gate, and
## the spare torches, which come one by one.
const LATER: Array[String] = ["ug_dug_*", "event_farmer_blood", "farm_garage_gate_chain_broken", "gate_leaf_?_s1", "gate_leaf_?_s2", "pickup_item_flashlight_??"]
## What closes the ways underground until then; the lock of the shelter's hut goes with them.
const COVERS: Array[String] = ["ug_cover_*", "lock_shelter_hut"]
const DUG: String = "ug_dug_*"
## Taken out of the map for good, with its collision: the bars and the door of the calf pen in the cowshed. Arman lies
## in the open pen (the owner, 2026-12-23). The cages of the barn and the basement are the players' own (FarmCages).
## `farm_cowshed_calf_pen` is the collision of the bars, a piece of its own.
const REMOVED: Array[String] = ["farm_cowshed_calf_pen_bars", "farm_cowshed_calf_pen", "cage_calf_pen_door"]
## The strips of the endless field and other scenery far beyond the fence are not drawn from further away than this (the
## fog of the night ends sooner).
const FIELD_CHUNKS: String = "env_field_chunk_*"
const FIELD_VIEW: float = 230.0
const FIELD_VIEW_MARGIN: float = 25.0


static func place(parent: Node3D) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.name = "Farm"
	for scene: PackedScene in [MODEL, GORE] as Array[PackedScene]:
		var model: Node3D = scene.instantiate() as Node3D
		holder.add_child(model)
		_unwheel(model)
		var plaster: MeshInstance3D = model.find_child(PLASTER_MESH, true, false) as MeshInstance3D
		if plaster != null:
			plaster.mesh = without_inside(plaster.mesh, plaster.transform.affine_inverse() * LOOSE_PLASTER)
		RiversideKit.two_sided_collision(model)
		PsxMaterial.apply_to(model)
		WindSway.apply_to(model, CORN_FADE)
	for leaf: String in DOORS:
		var door: Door = MapDoors.hang(holder, leaf, DOORS[leaf][0], 0.0, deg_to_rad(DOORS[leaf][1]))
		if door != null and String(door.name) in LOCKED:
			door.is_locked = true
			door.breakable_by_monsters = false
	for pattern: String in LATER:
		for piece: Node in holder.find_children(pattern, "MeshInstance3D", true, false):
			(piece as MeshInstance3D).visible = false
	for piece: String in REMOVED:
		_remove(holder, piece)
	for chunk: Node in holder.find_children(FIELD_CHUNKS, "MeshInstance3D", true, false):
		(chunk as MeshInstance3D).visibility_range_end = FIELD_VIEW
		(chunk as MeshInstance3D).visibility_range_end_margin = FIELD_VIEW_MARGIN
	FarmLights.apply_to(holder)
	RiversideKit.build_lights_and_led(holder)
	FarmLights.reach_far(holder)
	parent.add_child(holder)
	return holder


## Takes a mesh with its collision, or a collision alone, out of the map for good.
static func _remove(holder: Node3D, piece: String) -> void:
	var node: Node = holder.find_child(piece, true, false)
	if node == null:
		push_error("FarmsteadKit: no '%s' in the model" % piece)
		return
	node.get_parent().remove_child(node)
	node.free()


## The importer takes any node with "wheel" in its name for the wheel of a vehicle and drops the word: the marks of the
## spare wheel (`part_spawn_wheel_01`, `_02`) come back as what they were.
static func _unwheel(model: Node3D) -> void:
	for node: Node in model.find_children("*", "VehicleWheel3D", true, false):
		var mark: Marker3D = Marker3D.new()
		mark.name = String(node.name).replace("part_spawn_", "part_spawn_wheel_")
		mark.transform = (node as Node3D).transform
		var parent: Node = node.get_parent()
		parent.remove_child(node)
		node.free()
		parent.add_child(mark)


## The ways underground open (after the farmer has taken everybody): boards and covers are gone, fresh earth lies beside
## them. Every peer does this for itself; `shown` false shuts them again (a checkpoint from before).
static func reveal_underground(holder: Node3D, shown: bool = true) -> void:
	for pattern: String in COVERS:
		for piece: Node in holder.find_children(pattern, "MeshInstance3D", true, false):
			(piece as MeshInstance3D).visible = not shown
			for shape: Node in piece.find_children("*", "CollisionShape3D", true, false):
				(shape as CollisionShape3D).set_deferred(&"disabled", shown)
	for piece: Node in holder.find_children(DUG, "MeshInstance3D", true, false):
		(piece as MeshInstance3D).visible = shown


## Where the artist put the spare flashlights (his own ones stay hidden), the one of the house first.
static func spare_flashlights(holder: Node3D) -> Array[Vector3]:
	var places: Array[Vector3] = []
	for piece: Node in holder.find_children("pickup_item_flashlight_??", "Node3D", true, false):
		places.append((piece as Node3D).global_position + Vector3.UP * 0.05)
	return places


## A copy of the mesh without the triangles that lie wholly in the box (the mesh's own space).
static func without_inside(mesh: Mesh, box: AABB) -> ArrayMesh:
	var kept: ArrayMesh = ArrayMesh.new()
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var left: PackedInt32Array = PackedInt32Array()
		for first: int in range(0, corners.size(), 3):
			var inside: bool = true
			for corner: int in 3:
				inside = inside and box.has_point(points[corners[first + corner]])
			if not inside:
				left.append_array(corners.slice(first, first + 3))
		if left.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = left
		kept.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		kept.surface_set_material(kept.get_surface_count() - 1, mesh.surface_get_material(surface))
	return kept


## Takes a piece of the map out of it, without its fixed collision, for a thing that moves in the game (the truck, the
## gate). Null when the model has no such piece.
static func take(holder: Node3D, piece: String) -> MeshInstance3D:
	var mesh: MeshInstance3D = holder.find_child(piece, true, false) as MeshInstance3D
	if mesh == null:
		push_error("FarmsteadKit: no '%s' in the model" % piece)
		return null
	for body: Node in mesh.find_children("*", "StaticBody3D", true, false):
		body.get_parent().remove_child(body)
		body.free()
	mesh.get_parent().remove_child(mesh)
	mesh.owner = null
	mesh.transform = Transform3D.IDENTITY
	return mesh
