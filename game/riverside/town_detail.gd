class_name TownDetail
extends Node
## The small things of the town (fences, bushes, bins, reeds: four thousand of them) are drawn only so far as the graphics
## level says (Settings.detail_reach). Houses, trees and lamps are drawn as far as one sees. One for each half of the map.

## Longer or taller than this it is no small thing (metres).
const SMALL: float = 5.0
## Things end one after another, not in a line across the street (metres).
const SPREAD: float = 24.0

var _things: Array[GeometryInstance3D] = []


static func create(holder: Node3D) -> TownDetail:
	var made: TownDetail = TownDetail.new()
	made.name = "TownDetail"
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh != null and mesh.visibility_range_end == 0.0 and mesh.visibility_range_begin == 0.0 and _is_small(mesh):
			made._things.append(mesh)
	holder.add_child(made)
	return made


static func _is_small(mesh: MeshInstance3D) -> bool:
	return (mesh.global_transform * mesh.get_aabb()).get_longest_axis_size() < SMALL


func _ready() -> void:
	Settings.applied.connect(follow)
	follow()


## How many things there are.
func count() -> int:
	return _things.size()


func follow() -> void:
	var reach: float = Settings.detail_reach()
	for index: int in _things.size():
		var thing: GeometryInstance3D = _things[index]
		if is_instance_valid(thing):
			thing.visibility_range_end = 0.0 if reach <= 0.0 else reach + SPREAD * fmod(index * 0.618, 1.0)
