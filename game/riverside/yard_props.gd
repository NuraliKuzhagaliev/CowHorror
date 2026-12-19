class_name YardProps
extends RefCounted
## The clutter of the petrol station's yard (art_source/props/build_yard.py). Places are in the artist's model
## coordinates: along the shop's end and back walls and under its front window, clear of the way
## from the bikes to the door.

const FOLDER: String = "res://assets/models/props/yard/%s.glb"
const GROUND: float = 9.2
## The shop stands turned on the map: everything by it is placed in its own frame, u along its front and w out of
## its front door. Its outer walls are at u = +-WALL_U and w = WALL_BACK / WALL_FRONT.
const SHOP_CENTRE: Vector3 = Vector3(1577.3, GROUND, -102.1)
const SHOP_YAW: float = -0.147
const WALL_U: float = 7.02
const WALL_BACK: float = -4.52
const WALL_FRONT: float = 4.49
## Model, side of the shop, u, w, turn (degrees, on top of the shop's), height, gap to the wall.
## For a side ("east", "back", "front") the coordinate across the wall is worked out from the model's own size.
const PLACES: Array[Array] = [
	# The east end, where things were unloaded: fuel barrels, a can, old tyres, a crate on its pallet.
	["barrel_rust", "east", 0.0, 3.7, 0.0, 0.0, 0.06], ["barrel_blue", "east", 0.0, 3.0, 40.0, 0.0, 0.06],
	["barrel_rust", "east", 0.0, 3.35, 110.0, 0.0, 0.7], ["jerrycan", "east", 0.0, 2.35, 90.0, 0.06, 0.08],
	["tyres", "east", 0.0, 0.9, 90.0, 0.06, 0.06],
	["pallet", "east", 0.0, -1.7, 0.0, 0.0, 0.06], ["crate", "east", 0.0, -1.75, 4.0, 0.12, 0.3],
	# Behind the shop: the empties and the rubbish, all against the wall.
	["crate", "back", 5.6, 0.0, 0.0, 0.0, 0.06], ["crate", "back", 5.6, 0.0, 5.0, 0.62, 0.06],
	["boxes", "back", 4.2, 0.0, 0.0, 0.0, 0.06], ["pallet", "back", 2.3, 0.0, 0.0, 0.0, 0.05],
	["trash_bags", "back", -0.4, 0.0, 180.0, 0.0, 0.05], ["bin", "back", -1.45, 0.0, 0.0, 0.0, 0.06],
	# In front, under the window: a bench with its back to the wall and a bin by its end.
	["bench", "front", 4.7, 0.0, 0.0, 0.0, 0.07], ["bin", "front", 3.45, 0.0, 0.0, 0.0, 0.07],
	# A can left on the island beside the pump.
	["jerrycan", "", 3.2, 11.45, 90.0, 0.16, 0.0],
]


## `station` is the holder of the second map, whose space is the model's.
static func add_to(station: Node3D) -> void:
	var props: Node3D = Node3D.new()
	props.name = "YardProps"
	station.add_child(props)
	for place: Array in PLACES:
		var model: Node3D = (load(FOLDER % place[0]) as PackedScene).instantiate() as Node3D
		_paint(model)
		PsxMaterial.apply_to(model)
		var turn: float = deg_to_rad(float(place[4]))
		var at: Vector3 = Vector3(float(place[2]), float(place[5]), float(place[3]))
		var size: AABB = bounds_of(model, Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO))
		var gap: float = float(place[6])
		match str(place[1]):
			"east":
				at.x = WALL_U + gap - size.position.x
			"back":
				at.z = WALL_BACK - gap - size.end.z
			"front":
				at.z = WALL_FRONT + gap - size.position.z
		model.position = shop_frame() * at
		model.rotation.y = SHOP_YAW + turn
		model.set_meta(&"side", place[1])
		model.set_meta(&"gap", gap)
		props.add_child(model)
		_make_solid(model)


static func shop_frame() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, SHOP_YAW), SHOP_CENTRE)


## The tight box of a model's vertices seen through `through`. A turned box of a box would be much too wide.
static func bounds_of(model: Node3D, through: Transform3D) -> AABB:
	var box: AABB = AABB()
	var first: bool = true
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for vertex: Vector3 in mesh.mesh.get_faces():
			var at: Vector3 = through * (mesh.transform * vertex)
			box = AABB(at, Vector3.ZERO) if first else box.expand(at)
			first = false
	return box


## The colours are in the vertices: the imported material has to be told to use them.
static func _paint(model: Node3D) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			var material: StandardMaterial3D = mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			if material != null:
				material.vertex_color_use_as_albedo = true


## A box round the whole thing, so that nobody walks or rides into the middle of it.
static func _make_solid(model: Node3D) -> void:
	var bounds: AABB = bounds_of(model, Transform3D.IDENTITY)
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var form: BoxShape3D = BoxShape3D.new()
	form.size = bounds.size
	shape.shape = form
	shape.position = bounds.get_center()
	body.add_child(shape)
	model.add_child(body)
