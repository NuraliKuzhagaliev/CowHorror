class_name RiversideKit
extends RefCounted
## The riverside stretch that opens chapter 1 (docs/ASSETS_riverside.md): a bridge, the river, a
## bike path and a road, built by the artist as one glb with ready collision and light points.
## The stretch is made along +X; the story rides toward -Z, so it is turned a quarter and moved
## until the end of its bike path meets the first steppe road at the world origin.

const MODEL: PackedScene = preload("res://assets/riverside/models/env_riverside_seg01.glb")
## Location 2 (petrol station, broken bridge, lone tree, corn): the artist's one piece, X 1360..1960 in the same frame.
const FAR_MODEL: PackedScene = preload("res://assets/riverside/models/env_riverside_seg02.glb")
## Where the artist's `spawn_seg02` stands (model coordinates).
const FAR_SPAWN_LOCAL: Vector3 = Vector3(1368.5, 9.6, -78.6)
## Local (x, z) of the bike path's end and the height of its surface (the model's own numbers).
const PATH_END_LOCAL: Vector3 = Vector3(404.0, 0.54, -40.5)
const TURN: float = PI / 2.0
## World = (z_local + 40.5, y_local - 0.54, -x_local + 404).
const OFFSET: Vector3 = Vector3(40.5, -0.54, 404.0)
## Where the players start: under the bridge, at the left edge of the 3 m bike path (they line up to the right).
const SPAWN: Vector3 = Vector3(-23.0, 0.1, 423.0)
## The bike path seen from above, from 9 m ahead of the spawn to the steppe road (world coordinates).
const ROUTE: PackedVector3Array = [
	Vector3(-21.0, 0.04, 414.0), Vector3(-27.4, 0.15, 394.0),
	Vector3(-32.0, 0.35, 374.0), Vector3(-35.6, 0.68, 354.0), Vector3(-37.9, 1.10, 334.0),
	Vector3(-39.2, 1.46, 314.0), Vector3(-39.2, 1.58, 294.0), Vector3(-38.4, 1.39, 274.0),
	Vector3(-36.9, 1.05, 254.0), Vector3(-34.7, 0.62, 234.0), Vector3(-31.8, 0.27, 214.0),
	Vector3(-29.0, 0.10, 194.0), Vector3(-26.4, 0.03, 174.0), Vector3(-23.5, 0.01, 154.0),
	Vector3(-20.7, 0.0, 134.0), Vector3(-17.8, 0.0, 114.0), Vector3(-15.0, 0.0, 94.0),
	Vector3(-11.8, 0.0, 74.0), Vector3(-8.6, 0.0, 54.0), Vector3(-5.4, 0.0, 34.0),
	Vector3(-2.1, 0.0, 14.0), Vector3(0.0, 0.0, 0.0),
]
## The way the start faces (the path leads this way at the spawn), as a yaw about Y.
const SPAWN_YAW: float = 0.3

const DOOR: PackedScene = preload("res://game/interaction/door.tscn")
## The model's door leaves and how far to turn each so that it runs along +X from its hinge, as `Door` expects.
const DOORS: Dictionary[String, float] = {
	"azs_door_wc": PI / 2.0, "azs_wc_stall_door_1": 0.0, "azs_wc_stall_door_2": 0.0,
}
const FLICKER: Script = preload("res://game/riverside/lamp_flicker.gd")
const SODIUM: Color = Color("d9893a")
const PARK: Color = Color("e8b070")
const FLUORESCENT: Color = Color("a6b88c")
const DIM: Color = Color("e0a050")
## Light starts to fade this far away: the stretch has about fifty light points.
const FADE_BEGIN: float = 70.0
const FADE_LENGTH: float = 15.0
const SODIUM_ENERGY: float = 2.5
const PARK_ENERGY: float = 1.6


## A point of the model in the world: both pieces share one frame.
static func to_world(local: Vector3) -> Vector3:
	return Transform3D(Basis(Vector3.UP, TURN), OFFSET) * local


## Puts the start stretch under `parent`, with PS1 materials, lights and the bridge LED running.
## `open_far_end` removes the artist's wall across the end of the bike path, for a level that goes on from there.
static func place(parent: Node3D, open_far_end: bool = false) -> Node3D:
	var holder: Node3D = _place_model(parent, MODEL, "Riverside")
	if open_far_end:
		for node: Node in holder.find_children("env_seg01_bounds_e*", "", true, false):
			node.get_parent().remove_child(node)
			node.queue_free()
	return holder


## Puts location 2 under `parent`. The clues behind the lone tree stay hidden until the story shows them.
static func place_far(parent: Node3D) -> Node3D:
	var holder: Node3D = _place_model(parent, FAR_MODEL, "RiversideFar")
	for node: Node in holder.find_children("event_tree_*", "", true, false):
		(node as Node3D).visible = false
	for door_name: String in DOORS:
		_hang_door(holder, door_name, DOORS[door_name])
	return holder


## Turns a fixed leaf of the model into a `Door` (E to open) that keeps the artist's mesh.
static func _hang_door(holder: Node3D, leaf_name: String, turn: float) -> void:
	var leaf: MeshInstance3D = holder.find_child(leaf_name, true, false) as MeshInstance3D
	if leaf == null:
		push_error("RiversideKit: no door '%s' in the model" % leaf_name)
		return
	var at: Transform3D = leaf.transform
	var up: Node = leaf.get_parent()
	while up != holder:
		at = (up as Node3D).transform * at
		up = up.get_parent()
	# The leaf's box as seen from the door (x from the hinge, y up, z through).
	var box: AABB = Transform3D(Basis(Vector3.UP, -turn), Vector3.ZERO) * leaf.get_aabb()
	var door: Door = DOOR.instantiate() as Door
	door.name = leaf_name.trim_prefix("azs_").to_pascal_case()
	door.transform = at * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
	var panel: Node3D = door.get_node(^"Panel") as Node3D
	panel.position = box.get_center()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = box.size
	(panel.get_node(^"CollisionShape3D") as CollisionShape3D).shape = shape
	var flat: MeshInstance3D = panel.get_node(^"Mesh") as MeshInstance3D
	var skin: MeshInstance3D = MeshInstance3D.new()
	skin.name = "Skin"
	skin.mesh = leaf.mesh
	for surface: int in leaf.mesh.get_surface_count():
		skin.set_surface_override_material(surface, leaf.get_surface_override_material(surface))
	skin.material_override = leaf.material_override
	skin.transform = Transform3D(Basis(Vector3.UP, -turn), -panel.position)
	panel.remove_child(flat)
	flat.free()
	panel.add_child(skin)
	leaf.get_parent().remove_child(leaf)
	leaf.free()
	holder.add_child(door)


static func _place_model(parent: Node3D, scene: PackedScene, holder_name: String) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.name = holder_name
	holder.transform = Transform3D(Basis(Vector3.UP, TURN), OFFSET)
	var model: Node3D = scene.instantiate() as Node3D
	holder.add_child(model)
	_two_sided_collision(model)
	PsxMaterial.apply_to(model)
	_build_lights_and_led(holder)
	parent.add_child(holder)
	return holder


## Collision from a glb is one sided: without this the invisible walls can be walked into from behind.
static func _two_sided_collision(model: Node3D) -> void:
	for node: Node in model.find_children("*", "CollisionShape3D", true, false):
		var shape: ConcavePolygonShape3D = (node as CollisionShape3D).shape as ConcavePolygonShape3D
		if shape != null:
			shape.backface_collision = true


static func _build_lights_and_led(holder: Node3D) -> void:
	var segments: Array[MeshInstance3D] = []
	var anchors: Array[Node3D] = []
	for node: Node in holder.find_children("*", "", true, false):
		var item_name: String = String(node.name)
		if node is MeshInstance3D and item_name.begins_with("bridge_led_"):
			segments.append(node as MeshInstance3D)
		elif node is Node3D and not node is MeshInstance3D and item_name.begins_with("light_"):
			anchors.append(node as Node3D)
	for anchor: Node3D in anchors:
		_add_light(anchor)
	if not segments.is_empty():
		var led: BridgeLed = BridgeLed.new()
		led.name = "BridgeLed"
		led.segments = segments
		holder.add_child(led)


static func _add_light(anchor: Node3D) -> void:
	var item_name: String = String(anchor.name)
	var light: Light3D
	if item_name.begins_with("light_d_"):
		var bulb: OmniLight3D = OmniLight3D.new()
		bulb.omni_range = 4.5
		bulb.light_color = DIM
		bulb.light_energy = 0.7
		light = bulb
	elif item_name.begins_with("light_p_") or item_name.begins_with("light_u_"):
		var omni: OmniLight3D = OmniLight3D.new()
		var under: bool = item_name.begins_with("light_u_")
		omni.omni_range = 9.0 if under else 8.0
		omni.light_color = FLUORESCENT if under else PARK
		omni.light_energy = PARK_ENERGY
		light = omni
	else:
		var spot: SpotLight3D = SpotLight3D.new()
		spot.spot_range = 16.0
		spot.spot_angle = 65.0
		spot.light_color = SODIUM
		spot.light_energy = SODIUM_ENERGY
		spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		light = spot
	light.name = "Light"
	light.distance_fade_enabled = true
	light.distance_fade_begin = FADE_BEGIN
	light.distance_fade_length = FADE_LENGTH
	if item_name.ends_with("_flicker"):
		# The script goes onto the light itself (a Light3D cannot be made on its own).
		light.set_script(FLICKER)
		var lamp: Node = anchor.get_parent()
		if lamp is MeshInstance3D:
			light.set(&"lamp_mesh", lamp)
	anchor.add_child(light)
