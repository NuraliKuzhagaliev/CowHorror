class_name SteppeKit
extends RefCounted
## The artist's third location (assets/steppe/models/env_steppe_loc03.glb, README: ASSETS_steppe.md): the old road on a
## five metre embankment along the river, the lone tree, the herd, the trampled strip and the corn that leads to the
## farm. The model is used as it is: its coordinates are the world's (the road runs along +X, the river is on the left).

const MODEL: PackedScene = preload("res://assets/steppe/models/env_steppe_loc03.glb")
## Stalks right in front of the eyes dither away (metres gone, metres whole), as in the riverside fields.
const CORN_FADE: Vector2 = Vector2(0.6, 3.0)
## The ground overlays (sand, embankment, soil, trampled grass) are drawn over the grass in this order.
const BLEND_ORDER: Array[String] = ["mat_blend_l3_embank", "mat_blend_l3_sand", "mat_blend_l3_soil", "mat_blend_l3_wheatfloor", "mat_blend_l3_trampled"]

## Things of the artist's that the game brings itself: the players' and Arman's own bikes stand where these did.
const NOT_PLAYED: Array[String] = ["prop_bike_hero_*"]
## Where the river flows (world x and z): along the road, the way the team rides.
const RIVER_FLOW: Vector2 = Vector2(1.0, 0.0)


static func place(parent: Node3D) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.name = "Steppe"
	var model: Node3D = MODEL.instantiate() as Node3D
	holder.add_child(model)
	RiversideKit.two_sided_collision(model)
	for pattern: String in NOT_PLAYED:
		for node: Node in model.find_children(pattern, "", true, false):
			# A part of a bike that went with it already.
			if is_instance_valid(node):
				node.free()
	_dress_materials(model)
	RiverWater.apply_to(model, RIVER_FLOW)
	PsxMaterial.apply_to(model)
	WindSway.apply_to(model, CORN_FADE)
	RiversideKit.build_lights_and_led(holder)
	parent.add_child(holder)
	return holder


## The overlays carry their softness in the vertex colour and alpha; the far dry trees are cards that face the viewer.
static func _dress_materials(model: Node3D) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var material: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
			if material == null:
				continue
			var material_name: String = String(material.resource_name)
			if material_name.begins_with("mat_blend_"):
				material.vertex_color_use_as_albedo = true
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				material.render_priority = BLEND_ORDER.find(material_name) + 1
			elif material_name.contains("_billboard"):
				material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
				material.billboard_keep_scale = true


## A marker of the model by name (the world position), or INF when the model has none.
static func marker(holder: Node3D, marker_name: String) -> Vector3:
	var node: Node3D = holder.find_child(marker_name, true, false) as Node3D
	return node.global_position if node != null else Vector3.INF


## The markers `prefix01`, `prefix02`... in order, as world positions.
static func markers(holder: Node3D, prefix: String) -> PackedVector3Array:
	var found: Array[Node3D] = []
	for node: Node in holder.find_children(prefix + "*", "Node3D", true, false):
		if not node is MeshInstance3D:
			found.append(node as Node3D)
	found.sort_custom(func(a: Node3D, b: Node3D) -> bool: return String(a.name) < String(b.name))
	var out: PackedVector3Array = []
	for node: Node3D in found:
		out.append(node.global_position)
	return out
