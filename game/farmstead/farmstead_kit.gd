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
	"cage_barn_door_01": ["BarnCage1", 0.0], "cage_barn_door_02": ["BarnCage2", 0.0], "cage_barn_door_03": ["BarnCage3", 0.0],
	"farm_basement_door": ["BasementDoor", 90.0],
	"cage_basement_door": ["BasementCage", -90.0],
}
## Chained by the artist: nobody gets in before the story allows it. (The calf pen is not a door at all: a carcass fills
## the stall behind it.)
const LOCKED: Array[String] = ["BasementDoor"]

## The garage is an open workshop: the truck stands outside (the owner's script), the leaves are swung wide.
const GARAGE_LEAVES: Array[String] = ["farm_garage_gate_left", "farm_garage_gate_right"]


static func place(parent: Node3D) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.name = "Farm"
	for scene: PackedScene in [MODEL, GORE] as Array[PackedScene]:
		var model: Node3D = scene.instantiate() as Node3D
		holder.add_child(model)
		RiversideKit.two_sided_collision(model)
		PsxMaterial.apply_to(model)
		WindSway.apply_to(model, CORN_FADE)
	for leaf: String in DOORS:
		var door: Door = MapDoors.hang(holder, leaf, DOORS[leaf][0], 0.0, deg_to_rad(DOORS[leaf][1]))
		if door != null and String(door.name) in LOCKED:
			door.is_locked = true
			door.breakable_by_monsters = false
	for leaf: String in GARAGE_LEAVES:
		(holder.find_child(leaf, true, false) as Node3D).rotation = Vector3.ZERO
	RiversideKit.build_lights_and_led(holder)
	parent.add_child(holder)
	return holder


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
