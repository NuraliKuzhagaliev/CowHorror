class_name RiversideKit
extends RefCounted
## The riverside stretch that opens chapter 1 (docs/ASSETS_riverside.md): a bridge, the river, a
## bike path and a road, built by the artist as one glb with ready collision and light points.
## The stretch is made along +X; the story rides toward -Z, so it is turned a quarter and moved
## until the end of its bike path meets the first steppe road at the world origin.

const MODEL: PackedScene = preload("res://assets/riverside/models/env_riverside_seg01.glb")
## Location 2 (petrol station, broken bridge, the road after it): the artist's one piece, X 1360..1960 in the same frame.
const FAR_MODEL: PackedScene = preload("res://assets/riverside/models/env_riverside_seg02.glb")
## The toilet, where the ceiling of the shop has a gap (model coordinates).
const CEILING_GAP: AABB = AABB(Vector3(1570.75, 12.2, -107.6), Vector3(3.3, 0.0, 3.4))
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

const CORN_GONE: float = 1.3
const CORN_WHOLE: float = 3.5
const DOOR: PackedScene = preload("res://game/interaction/door.tscn")
## The model's door leaves and how far to turn each so that it runs along +X from its hinge, as `Door` expects.
const DOORS: Dictionary[String, float] = {
	"azs_door_wc": 0.0,
}
## The artist's wall along the water runs straight across the far end of the broken bridge. Above this height and
## between these model X positions it is cut away (the deck has its own side walls).
const BRIDGE_EXIT_WALL: String = "env_seg02_bounds_river_s"
const BRIDGE_EXIT_X: Vector2 = Vector2(1491.0, 1502.0)
const BRIDGE_EXIT_FLOOR_Y: float = 4.0
## The wall that keeps walkers off the holes of the near span runs slantwise through the gap between the concrete
## blocks: too narrow for a bike on one side, open to the holes on the other. Its first stretch (before this model Z)
## is taken out and led between the way and the holes instead, from the blocks to a hand past where the rest of it begins.
const BRIDGE_SIDE_WALL: String = "bridge2_walls_edge_l"
const BRIDGE_SIDE_WALL_END_Z: float = -21.7
const BRIDGE_SIDE_WAY: PackedVector2Array = [
	Vector2(1504.1, -55.6), Vector2(1504.75, -48.2), Vector2(1503.45, -40.5), Vector2(1503.3, -35.0), Vector2(1502.8, -26.5),
	Vector2(1501.45, -21.5),
]
## Past the left end of the blocks.
const BRIDGE_BLOCKS_WAY: PackedVector2Array = [Vector2(1500.6, -57.6), Vector2(1502.0, -55.8)]
## Bottom and top of both (model Y).
const BRIDGE_SIDE_Y: Vector2 = Vector2(8.0, 13.5)
## Where the river flows, in the world (along the road, the way the story rides).
const RIVER_FLOW: Vector2 = Vector2(0.0, -1.0)
const FLICKER: Script = preload("res://game/riverside/lamp_flicker.gd")
const SODIUM: Color = Color("d9893a")
const PARK: Color = Color("e8b070")
const FLUORESCENT: Color = Color("a6b88c")
const DIM: Color = Color("e0a050")
## Light starts to fade this far away: the stretch has about fifty light points.
const FADE_BEGIN: float = 70.0
const FADE_LENGTH: float = 15.0
## The colour is the third part of the name of a sign's light (`light_n_red_10`).
const NEON: Dictionary[String, Color] = {
	"white": Color("e8f0ff"), "red": Color("ff2a3a"), "blue": Color("3a6aff"), "pink": Color("ff4ab8"), "cyan": Color("3ae8ff"),
	"yellow": Color("ffe23a"), "amber": Color("ffa22a"), "green": Color("3aff6a"), "orange": Color("ff7a2a"),
}
## The signs of the model glow three times over: from outside they were white blobs without a colour.
const NEON_GLOW: float = 1.1
const SODIUM_ENERGY: float = 2.5
const PARK_ENERGY: float = 1.6


## A world point in the model's own coordinates (the inverse of to_world).
static func to_model(world: Vector3) -> Vector3:
	return Transform3D(Basis(Vector3.UP, TURN), OFFSET).affine_inverse() * world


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


## Puts location 2 (the petrol station, the broken bridge, the road after it) under `parent`.
static func place_far(parent: Node3D) -> Node3D:
	var holder: Node3D = _place_model(parent, FAR_MODEL, "RiversideFar")
	_open_bridge_exit(holder)
	_lead_wall_round_the_holes(holder)
	for door_name: String in DOORS:
		_hang_door(holder, door_name, DOORS[door_name])
	_close_shop_ceiling(holder)
	return holder


## The ceiling of the shop ends a metre before its far wall: in the toilet the sky was seen through the gap.
static func _close_shop_ceiling(holder: Node3D) -> void:
	var ceiling: MeshInstance3D = holder.find_child("azs_shop_ceiling", true, false) as MeshInstance3D
	if ceiling == null:
		return
	var patch: MeshInstance3D = MeshInstance3D.new()
	patch.name = "CeilingPatch"
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = Vector2(CEILING_GAP.size.x, CEILING_GAP.size.z)
	patch.mesh = sheet
	# Face down.
	patch.rotation.x = PI
	patch.material_override = ceiling.get_active_material(0)
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.position = CEILING_GAP.get_center()
	holder.add_child(patch)


## Turns a fixed leaf of the model into a `Door` (E to open) that keeps the artist's mesh.
static func _hang_door(holder: Node3D, leaf_name: String, turn: float) -> void:
	var leaf: MeshInstance3D = holder.find_child(leaf_name, true, false) as MeshInstance3D
	if leaf == null:
		push_error("RiversideKit: no door '%s' in the model" % leaf_name)
		return
	var at: Transform3D = _in_holder(leaf, holder)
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
	two_sided_collision(model)
	_calm_neon(model)
	RiverWater.apply_to(model, RIVER_FLOW)
	PsxMaterial.apply_to(model)
	# Grass, reeds, bushes, tree crowns and the fields move in the wind; stalks right in front of the eyes dither away,
	# so riding through the corn never puts the view inside a leaf (the artist's note for the field).
	WindSway.apply_to(model, Vector2(CORN_GONE, CORN_WHOLE))
	build_lights_and_led(holder)
	parent.add_child(holder)
	return holder


## A node's transform in the holder's frame (the model's own coordinates), before anything is in the tree.
static func _in_holder(node: Node3D, holder: Node3D) -> Transform3D:
	var at: Transform3D = node.transform
	var up: Node = node.get_parent()
	while up != holder:
		at = (up as Node3D).transform * at
		up = up.get_parent()
	return at


static func _calm_neon(model: Node3D) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			var material: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
			if material != null and material.emission_enabled and material.emission_energy_multiplier > NEON_GLOW:
				material.emission_energy_multiplier = NEON_GLOW


static func _lead_wall_round_the_holes(holder: Node3D) -> void:
	var wall: Node = holder.find_child(BRIDGE_SIDE_WALL, true, false)
	var shapes: Array[Node] = [] if wall == null else wall.find_children("*", "CollisionShape3D", true, false)
	if shapes.is_empty():
		push_error("RiversideKit: no wall '%s' in the model" % BRIDGE_SIDE_WALL)
		return
	for node: Node in shapes:
		var collision: CollisionShape3D = node as CollisionShape3D
		var at: Transform3D = _in_holder(collision, holder)
		var shape: ConcavePolygonShape3D = (collision.shape as ConcavePolygonShape3D).duplicate()
		var faces: PackedVector3Array = shape.get_faces()
		var kept: PackedVector3Array = []
		for index: int in range(0, faces.size(), 3):
			if minf(minf((at * faces[index]).z, (at * faces[index + 1]).z), (at * faces[index + 2]).z) > BRIDGE_SIDE_WALL_END_Z - 0.5:
				kept.append_array(faces.slice(index, index + 3))
		shape.set_faces(kept)
		collision.shape = shape
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "BridgeSide"
	for line: PackedVector2Array in [BRIDGE_SIDE_WAY, BRIDGE_BLOCKS_WAY]:
		var curtain: PackedVector3Array = []
		for index: int in line.size() - 1:
			var low_a: Vector3 = Vector3(line[index].x, BRIDGE_SIDE_Y.x, line[index].y)
			var low_b: Vector3 = Vector3(line[index + 1].x, BRIDGE_SIDE_Y.x, line[index + 1].y)
			var up: Vector3 = Vector3.UP * (BRIDGE_SIDE_Y.y - BRIDGE_SIDE_Y.x)
			curtain.append_array([low_a, low_b, low_b + up, low_a, low_b + up, low_a + up])
		var sheet: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
		sheet.backface_collision = true
		sheet.set_faces(curtain)
		var holds: CollisionShape3D = CollisionShape3D.new()
		holds.shape = sheet
		body.add_child(holds)
	holder.add_child(body)


static func _open_bridge_exit(holder: Node3D) -> void:
	var wall: Node = holder.find_child(BRIDGE_EXIT_WALL, true, false)
	var shapes: Array[Node] = [] if wall == null else wall.find_children("*", "CollisionShape3D", true, false)
	if shapes.is_empty():
		push_error("RiversideKit: no wall '%s' in the model" % BRIDGE_EXIT_WALL)
		return
	for node: Node in shapes:
		var collision: CollisionShape3D = node as CollisionShape3D
		var at: Transform3D = _in_holder(collision, holder)
		var shape: ConcavePolygonShape3D = (collision.shape as ConcavePolygonShape3D).duplicate()
		var faces: PackedVector3Array = shape.get_faces()
		var kept: PackedVector3Array = []
		for index: int in range(0, faces.size(), 3):
			var triangle: PackedVector3Array = [at * faces[index], at * faces[index + 1], at * faces[index + 2]]
			var span: PackedVector3Array = _clip(_clip(triangle, Vector3.RIGHT, BRIDGE_EXIT_X.y), Vector3.LEFT, -BRIDGE_EXIT_X.x)
			# What is left of the triangle: before the opening, after it, and under the deck.
			for part: PackedVector3Array in [
				_clip(triangle, Vector3.RIGHT, BRIDGE_EXIT_X.x),
				_clip(triangle, Vector3.LEFT, -BRIDGE_EXIT_X.y),
				_clip(span, Vector3.UP, BRIDGE_EXIT_FLOOR_Y),
			]:
				for corner: int in range(1, part.size() - 1):
					for point: Vector3 in [part[0], part[corner], part[corner + 1]]:
						kept.append(at.affine_inverse() * point)
		shape.set_faces(kept)
		collision.shape = shape


## The part of a convex polygon with `normal.dot(point) <= limit`.
static func _clip(polygon: PackedVector3Array, normal: Vector3, limit: float) -> PackedVector3Array:
	var out: PackedVector3Array = []
	for index: int in polygon.size():
		var from: Vector3 = polygon[index]
		var to: Vector3 = polygon[(index + 1) % polygon.size()]
		var a: float = normal.dot(from) - limit
		var b: float = normal.dot(to) - limit
		if a <= 0.0:
			out.append(from)
		if a * b < 0.0:
			out.append(from.lerp(to, a / (a - b)))
	return out


## Collision from a glb is one sided: without this the invisible walls can be walked into from behind.
static func two_sided_collision(model: Node3D) -> void:
	for node: Node in model.find_children("*", "CollisionShape3D", true, false):
		var shape: ConcavePolygonShape3D = (node as CollisionShape3D).shape as ConcavePolygonShape3D
		if shape != null:
			shape.backface_collision = true


static func build_lights_and_led(holder: Node3D) -> void:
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
	if item_name.begins_with("light_n_"):
		var tube: OmniLight3D = OmniLight3D.new()
		tube.omni_range = 3.5
		tube.light_color = NEON.get(item_name.get_slice("_", 2), NEON["white"])
		tube.light_energy = 0.7
		light = tube
	elif item_name.begins_with("light_d_"):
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
