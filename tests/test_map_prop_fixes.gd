extends GutTest
## Our own props stand in for the artist's weak ones (MapPropFixes): the dogs and vases are swapped, the old washbasin
## and baskets are cut out of the merged meshes and ours stand there. Fails when a new export of the artist's map
## renames or moves one of them, so the fix is not silently lost.

const FAR: PackedScene = preload("res://assets/riverside/models/env_riverside_seg02.glb")
const NEAR: PackedScene = preload("res://assets/riverside/models/env_riverside_seg01.glb")


func _count_triangles_inside(holder: MeshInstance3D, box: AABB) -> int:
	var inside: int = 0
	for surface: int in holder.mesh.get_surface_count():
		var arrays: Array = holder.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for first: int in range(0, order.size(), 3):
			if box.has_point(points[order[first]]) and box.has_point(points[order[first + 1]]) \
					and box.has_point(points[order[first + 2]]):
				inside += 1
	return inside


func test_mesh_names_from_the_import_are_matched() -> void:
	assert_eq(MapPropFixes.swap_for("env_riverside_seg02_prop_dog_stray_sleeping"), "prop_dog_stray_sleeping")
	assert_eq(MapPropFixes.swap_for("prop_flower_vase"), "prop_flower_vase")
	assert_eq(MapPropFixes.swap_for("env_riverside_seg02_prop_bin_cast_iron"), "", "other props are kept")


func test_the_station_gets_all_four() -> void:
	var model: Node3D = FAR.instantiate() as Node3D
	add_child_autofree(model)
	var before: Dictionary[String, int] = {}
	var shapes_before: Dictionary[String, int] = {}
	for cut: Dictionary in MapPropFixes.CUTS:
		var holder: MeshInstance3D = model.find_child(str(cut[&"node"]) + "*", true, false) as MeshInstance3D
		assert_not_null(holder, "%s is in the map" % cut[&"node"])
		before[str(cut[&"node"])] = _count_triangles_inside(holder, cut[&"box"])
		shapes_before[str(cut[&"node"])] = holder.find_children("*", "CollisionShape3D", true, false).size()
		assert_gt(before[str(cut[&"node"])], 10, "the old prop is where we cut it")
	# The sleeping dog, two vases by the shop, the washbasin and the baskets.
	assert_eq(MapPropFixes.apply_to(model), 5)
	for cut: Dictionary in MapPropFixes.CUTS:
		var holder: MeshInstance3D = model.find_child(str(cut[&"node"]) + "*", true, false) as MeshInstance3D
		assert_eq(_count_triangles_inside(holder, cut[&"box"]), 0, "nothing of the old prop is left")
		var stand_in: MeshInstance3D = holder.get_parent().find_child(
			str(cut[&"model"]).to_pascal_case(), false, false) as MeshInstance3D
		assert_not_null(stand_in, "%s stands in" % cut[&"model"])
		assert_not_null(stand_in.find_child("Solid", false, false), "it cannot be walked through")
		# The toilet's fixtures collide (-col), the shop's small things never did.
		var shapes: Array[Node] = holder.find_children("*", "CollisionShape3D", true, false)
		assert_eq(shapes.size(), shapes_before[str(cut[&"node"])], "collision kept as it was")
		for shape: Node in shapes:
			assert_true((shape as CollisionShape3D).shape is ConcavePolygonShape3D, "the rest of the mesh still collides")
	for node: Node in model.find_children("prop_dog_stray*", "MeshInstance3D", true, false):
		assert_string_contains((node as MeshInstance3D).mesh.resource_path, "riverside_fixes",
			"a mesh of ours, not the artist's")
		assert_true(((node as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D)
			.vertex_color_use_as_albedo, "our colours are in the vertices")


func test_vases_are_solid_and_ours() -> void:
	var model: Node3D = FAR.instantiate() as Node3D
	add_child_autofree(model)
	MapPropFixes.apply_to(model)
	var vases: Array[Node] = model.find_children("vase_*", "MeshInstance3D", true, false)
	assert_eq(vases.size(), 2)
	for node: Node in vases:
		assert_string_contains((node as MeshInstance3D).mesh.resource_path, "riverside_fixes")
		assert_not_null(node.find_child("Solid", false, false), "nobody walks through a vase")


func test_the_town_vases_are_swapped_too() -> void:
	var model: Node3D = NEAR.instantiate() as Node3D
	add_child_autofree(model)
	assert_eq(MapPropFixes.apply_to(model), 4, "four vases in the town")


func test_off_switch_keeps_the_artist_props() -> void:
	var model: Node3D = FAR.instantiate() as Node3D
	add_child_autofree(model)
	MapPropFixes.enabled = false
	var changed: int = MapPropFixes.apply_to(model)
	MapPropFixes.enabled = true
	assert_eq(changed, 0)
