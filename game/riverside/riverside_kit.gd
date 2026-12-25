class_name RiversideKit
extends RefCounted
## The riverside stretch that opens chapter 1 (docs/ASSETS_riverside.md): a bridge, the river, a
## bike path and a road, built by the artist as one glb with ready collision and light points.
## The stretch is made along +X; the story rides toward -Z, so it is turned a quarter and moved
## until the end of its bike path meets the first steppe road at the world origin.

const MODEL: PackedScene = preload("res://assets/riverside/models/env_riverside_seg01.glb")
## Location 2 (petrol station, broken bridge, the road after it): the artist's one piece, X 1360..1960 in the same frame.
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
## The middle of the red bike path, from 9 m ahead of the spawn to the steppe road (world coordinates, measured on the
## mesh `env_seg01_bikepath` of map set v15; the grey walkway with the benches runs to the right of it).
const ROUTE: PackedVector3Array = [
	Vector3(-24.6, 0.05, 414.0), Vector3(-30.5, 0.15, 394.0),
	Vector3(-35.2, 0.36, 374.0), Vector3(-38.8, 0.71, 354.0), Vector3(-41.2, 1.13, 334.0),
	Vector3(-42.3, 1.48, 314.0), Vector3(-42.5, 1.61, 294.0), Vector3(-41.6, 1.43, 274.0),
	Vector3(-40.0, 1.04, 254.0), Vector3(-37.8, 0.61, 234.0), Vector3(-35.1, 0.29, 214.0),
	Vector3(-32.3, 0.11, 194.0), Vector3(-29.4, 0.04, 174.0), Vector3(-26.6, 0.02, 154.0),
	Vector3(-23.8, 0.01, 134.0), Vector3(-21.0, 0.01, 114.0), Vector3(-18.2, 0.01, 94.0),
	Vector3(-15.3, 0.01, 74.0), Vector3(-12.2, 0.01, 54.0), Vector3(-8.9, 0.01, 34.0),
	Vector3(-5.5, 0.01, 14.0), Vector3(0.0, 0.0, 0.0),
]
## The two lanes of the highway by the petrol station (model coordinates). Map v15 has no `traffic_lane_*` points on this
## piece any more: these are the ones of v8.1, up to the new end of the road.
const FAR_LANES: Dictionary[String, PackedVector3Array] = {
	"hw_e": [
		Vector3(1062.0, 9.12, -48.5), Vector3(1086.4, 9.12, -48.8), Vector3(1112.0, 9.13, -52.5), Vector3(1139.5, 9.14, -59.3),
		Vector3(1169.3, 9.15, -68.4), Vector3(1201.4, 9.14, -78.4), Vector3(1235.9, 9.12, -87.3), Vector3(1272.1, 9.12, -93.5),
		Vector3(1309.2, 9.14, -96.3), Vector3(1346.1, 9.15, -95.7), Vector3(1382.0, 9.14, -92.6), Vector3(1416.8, 9.14, -88.5),
		Vector3(1450.8, 9.14, -84.6), Vector3(1484.3, 9.14, -81.4), Vector3(1517.5, 9.14, -78.9), Vector3(1550.6, 9.14, -76.7),
		Vector3(1583.5, 9.14, -73.9), Vector3(1615.8, 9.14, -70.3), Vector3(1647.1, 9.14, -65.7),
	],
	"hw_w": [
		Vector3(1647.6, 9.14, -69.4), Vector3(1616.3, 9.14, -74.0), Vector3(1584.1, 9.14, -77.7), Vector3(1551.2, 9.14, -80.4),
		Vector3(1518.0, 9.14, -82.7), Vector3(1484.7, 9.14, -85.1), Vector3(1451.2, 9.14, -88.4), Vector3(1417.1, 9.14, -92.3),
		Vector3(1382.1, 9.14, -96.4), Vector3(1346.0, 9.13, -99.5), Vector3(1308.9, 9.08, -100.1), Vector3(1271.6, 9.08, -97.3),
		Vector3(1235.1, 9.08, -91.0), Vector3(1200.5, 9.08, -82.1), Vector3(1168.4, 9.08, -72.1), Vector3(1138.7, 9.14, -63.0),
		Vector3(1111.4, 9.15, -56.2), Vector3(1086.1, 9.15, -52.6), Vector3(1062.1, 9.15, -52.3),
	],
}
## The way the start faces (the path leads this way at the spawn), as a yaw about Y.
const SPAWN_YAW: float = 0.3

const CORN_GONE: float = 1.3
const CORN_WHOLE: float = 3.5
## The model's door leaves and how far to turn each so that it runs along +X from its hinge, as `Door` expects.
const DOORS: Dictionary[String, float] = {
	"azs_door_wc": 0.0,
}
## The artist's wall along the water runs straight across the far end of the broken bridge. Above this height and
## between these model X positions it is cut away (the deck has its own side walls).
const BRIDGE_EXIT_WALL: String = "env_seg02_bounds_river_s"
const BRIDGE_EXIT_X: Vector2 = Vector2(1491.0, 1502.0)
const BRIDGE_EXIT_FLOOR_Y: float = 4.0
## The artist's invisible walls along the bridge: taken out, whoever steps over its edge falls (MapBoundsConfig.deadly).
const BRIDGE_SIDE_WALLS: String = "bridge2_walls_edge_*"
## Without them one steps off the first metres of the bridge onto the river bank and walks out of the map along it. The
## fence of the walkway goes on there instead, post by post, to where it is a long way down (its feet, model coordinates).
const CORNER_FENCE_LEFT: PackedVector3Array = [
	Vector3(1498.83, 9.36, -58.16), Vector3(1501.35, 9.3, -57.45), Vector3(1500.98, 9.66, -54.95), Vector3(1500.66, 9.84, -52.45),
	Vector3(1500.36, 10.02, -49.95),
]
const CORNER_FENCE_RIGHT: PackedVector3Array = [
	Vector3(1511.95, 9.3, -56.85), Vector3(1511.05, 9.66, -54.5), Vector3(1510.7, 9.84, -52.05), Vector3(1510.35, 10.02, -49.6),
]
const CORNER_FENCE_MODEL: String = "fence_deco_w_055"
const CORNER_FENCE_LENGTH: float = 2.5
## As high as the artist's walls over the same fence elsewhere.
const CORNER_FENCE_WALL: float = 4.0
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
	_open_bridge_sides(holder)
	for door_name: String in DOORS:
		MapDoors.hang(holder, door_name, door_name.trim_prefix("azs_").to_pascal_case(), DOORS[door_name])
	return holder


static func _place_model(parent: Node3D, scene: PackedScene, holder_name: String) -> Node3D:
	var holder: Node3D = Node3D.new()
	holder.name = holder_name
	holder.transform = Transform3D(Basis(Vector3.UP, TURN), OFFSET)
	var model: Node3D = scene.instantiate() as Node3D
	holder.add_child(model)
	MapPropFixes.apply_to(model)
	two_sided_collision(model)
	_calm_neon(model)
	RiverWater.apply_to(model, RIVER_FLOW)
	MapDress.materials(model)
	PsxMaterial.apply_to(model)
	# Grass, reeds, bushes, tree crowns and the fields move in the wind; stalks right in front of the eyes dither away,
	# so riding through the corn never puts the view inside a leaf (the artist's note for the field).
	WindSway.apply_to(model, Vector2(CORN_GONE, CORN_WHOLE))
	build_lights_and_led(holder)
	parent.add_child(holder)
	return holder


static func _calm_neon(model: Node3D) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			var material: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
			if material != null and material.emission_enabled and material.emission_energy_multiplier > NEON_GLOW:
				material.emission_energy_multiplier = NEON_GLOW


static func _open_bridge_sides(holder: Node3D) -> void:
	for wall: Node in holder.find_children(BRIDGE_SIDE_WALLS, "", true, false):
		wall.get_parent().remove_child(wall)
		wall.free()
	var model: MeshInstance3D = holder.find_child(CORNER_FENCE_MODEL, true, false) as MeshInstance3D
	if model == null:
		push_error("RiversideKit: no fence '%s' in the model" % CORNER_FENCE_MODEL)
		return
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "CornerFence"
	for line: PackedVector3Array in [CORNER_FENCE_LEFT, CORNER_FENCE_RIGHT]:
		for index: int in line.size() - 1:
			var from: Vector3 = line[index]
			var along: Vector3 = line[index + 1] - from
			var side: Vector3 = along.cross(Vector3.UP).normalized()
			var panel: MeshInstance3D = MeshInstance3D.new()
			panel.mesh = model.mesh
			panel.transform = Transform3D(Basis(along / CORNER_FENCE_LENGTH, Vector3.UP, side), from)
			body.add_child(panel)
			var box: BoxShape3D = BoxShape3D.new()
			box.size = Vector3(along.length(), CORNER_FENCE_WALL, 0.08)
			var holds: CollisionShape3D = CollisionShape3D.new()
			holds.shape = box
			holds.transform = Transform3D(Basis(along.normalized(), side.cross(along.normalized()), side), from + along * 0.5 + Vector3.UP * CORNER_FENCE_WALL * 0.45)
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
		var at: Transform3D = MapDoors.in_holder(collision, holder)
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
		# A level may have lit a lamp of its own kind there already (FarmLights).
		if not anchor.has_node(^"Light"):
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
	var glow: float = _glow_size(light, item_name)
	if glow > 0.0:
		MapDress.glow(light, glow)
	anchor.add_child(light)


## The halo of a lamp (metres across): street lamps, park lamps and the dim bulb have one.
static func _glow_size(light: Light3D, item_name: String) -> float:
	if light is SpotLight3D:
		return 3.4
	if item_name.begins_with("light_p_"):
		return 1.9
	return 0.8 if item_name.begins_with("light_d_") else 0.0
