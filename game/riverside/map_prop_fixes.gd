class_name MapPropFixes
extends RefCounted
## Our own models standing in for four weak props of the artist's riverside maps (docs/ASSETS_riverside.md, "Our
## props in the artist's maps"; models from tools/riverside/build_riverside_fixes.py). Done when the map is placed,
## found by the names the artist gives them, so a new export of the map with the same names keeps the fixes.
## - Whole props (the sleeping dogs, the flower vases): the mesh of every node that uses the artist's mesh is swapped
##   for ours; the node keeps its place, turn and size.
## - Props merged into a bigger mesh (the toilet's washbasin, the stack of shop baskets): their triangles are cut out
##   of that mesh by a box and our model stands in their place.

const FOLDER: String = "res://assets/models/props/riverside_fixes/%s.glb"
## The artist's mesh name -> our model.
const SWAPS: Dictionary[String, String] = {
	"prop_dog_stray_sleeping": "prop_dog_stray_sleeping",
	"prop_flower_vase": "prop_flower_vase",
}
## Our whole props that get a box to bump into (the artist's had none; nobody walks through a concrete vase).
const SOLID: Array[String] = ["prop_flower_vase"]
## Node name (the artist's, without the -col suffix), the box of the old prop in that node's mesh space, our model
## and where its origin goes in the same space. The old washbasin is a box with a flat bowl on a pole under the
## mirror; the old baskets are six solid boxes by the shop door.
const CUTS: Array[Dictionary] = [
	{
		&"node": "azs_wc_fixtures", &"box": AABB(Vector3(-4.71, -0.02, -23.85), Vector3(0.53, 1.07, 0.6)),
		&"model": "washbasin", &"at": Vector3(-4.205, 0.0, -23.55),
	},
	{
		&"node": "azs_interior_props", &"box": AABB(Vector3(0.93, -0.02, -16.82), Vector3(0.49, 0.59, 0.39)),
		&"model": "shop_baskets", &"at": Vector3(1.175, 0.0, -16.625),
	},
]

## Off only in tools that frame the artist's props as they were (tools/riverside/props_view.gd).
static var enabled: bool = true


## Call on the map's own scene root before its materials are swapped for the PS1 ones. Returns how many props changed.
static func apply_to(model: Node3D) -> int:
	var changed: int = 0
	if not enabled:
		return changed
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var own: String = swap_for(mesh.mesh.resource_name if mesh.mesh != null else "")
		if not own.is_empty():
			mesh.mesh = own_mesh(own)
			if own in SOLID:
				_make_solid(mesh)
			changed += 1
	for cut: Dictionary in CUTS:
		var holder: MeshInstance3D = model.find_child(str(cut[&"node"]) + "*", true, false) as MeshInstance3D
		if holder == null:
			# The town has no petrol station; a station without the node means the artist renamed it.
			if model.find_child("azs_*", true, false) != null:
				push_warning("MapPropFixes: no %s in the map, the old prop stays" % cut[&"node"])
			continue
		var box: AABB = cut[&"box"]
		var at: Vector3 = cut[&"at"]
		if cut_out(holder, box) == 0:
			push_warning("MapPropFixes: the old prop is not in %s any more" % holder.name)
			continue
		var stand_in: MeshInstance3D = _place(holder, str(cut[&"model"]), at)
		_make_solid(stand_in)
		changed += 1
	return changed


## Our model for one of the artist's meshes, or "" if we keep it. Godot names an imported mesh after the scene and the
## mesh: "env_riverside_seg02_prop_dog_stray_sleeping".
static func swap_for(mesh_name: String) -> String:
	for artist: String in SWAPS:
		if mesh_name == artist or mesh_name.ends_with("_" + artist):
			return SWAPS[artist]
	return ""


## The mesh of one of our models, its vertex colours switched on (the imported material ignores them).
static func own_mesh(model_name: String) -> Mesh:
	var scene: Node3D = (load(FOLDER % model_name) as PackedScene).instantiate() as Node3D
	var mesh: Mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	scene.free()
	for surface: int in mesh.get_surface_count():
		var material: StandardMaterial3D = mesh.surface_get_material(surface) as StandardMaterial3D
		if material != null:
			material.vertex_color_use_as_albedo = true
	return mesh


## Takes out of the holder's mesh every triangle with all three corners in `box` (mesh space) and fits its collision
## to what is left. Returns how many triangles went.
static func cut_out(holder: MeshInstance3D, box: AABB) -> int:
	var rest: ArrayMesh = ArrayMesh.new()
	var removed: int = 0
	for surface: int in holder.mesh.get_surface_count():
		var arrays: Array = holder.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		if order.is_empty():
			order = PackedInt32Array(range(points.size()))
		var kept: PackedInt32Array = PackedInt32Array()
		for first: int in range(0, order.size(), 3):
			var corners: PackedInt32Array = order.slice(first, first + 3)
			if box.has_point(points[corners[0]]) and box.has_point(points[corners[1]]) \
					and box.has_point(points[corners[2]]):
				removed += 1
			else:
				kept.append_array(corners)
		if kept.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = kept
		rest.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		rest.surface_set_material(rest.get_surface_count() - 1, holder.mesh.surface_get_material(surface))
		rest.surface_set_name(rest.get_surface_count() - 1, holder.mesh.surface_get_name(surface))
	if removed == 0:
		return 0
	rest.resource_name = holder.mesh.resource_name
	holder.mesh = rest
	for shape: Node in holder.find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).shape = rest.create_trimesh_shape()
	return removed


## Our model beside the holder (not under it: other code reads the holder's children), at `at` in its mesh space.
static func _place(holder: MeshInstance3D, model_name: String, at: Vector3) -> MeshInstance3D:
	var stand_in: MeshInstance3D = MeshInstance3D.new()
	stand_in.name = model_name.to_pascal_case()
	stand_in.mesh = own_mesh(model_name)
	stand_in.transform = holder.transform * Transform3D(Basis.IDENTITY, at)
	holder.get_parent().add_child(stand_in)
	return stand_in


## A box round the model, so that nobody walks into it.
static func _make_solid(model: MeshInstance3D) -> void:
	var bounds: AABB = model.mesh.get_aabb()
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Solid"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var form: BoxShape3D = BoxShape3D.new()
	form.size = bounds.size
	shape.shape = form
	shape.position = bounds.get_center()
	body.add_child(shape)
	model.add_child(body)
