class_name CutsceneProps
extends RefCounted
## The placeholder figures and props a cutscene can spawn (raw graybox: no new art). Each is a plain
## Node3D that the CutscenePlayer owns and frees; none has collision, so nothing can bump into them.

const KINDS: Array[StringName] = [&"arman", &"cow_shape", &"eye", &"mound", &"star", &"ground", &"backdrop", &"dot"]
const FLAT_BLACK: Color = Color(0.02, 0.02, 0.025)

## Props a chapter adds (`register_kind`): kind -> builder `func(extra: Dictionary) -> Node3D`.
static var _registered: Dictionary[StringName, Callable] = {}


## Adds (or replaces) a prop kind of a chapter, registered from its level's `_ready` on every peer like its scenes.
## A built-in kind cannot be taken over.
static func register_kind(kind: StringName, builder: Callable) -> void:
	if KINDS.has(kind) or not builder.is_valid():
		push_error("CutsceneProps.register_kind: %s is a built-in kind or the builder is invalid" % kind)
		return
	_registered[kind] = builder


static func is_registered(kind: StringName) -> bool:
	return _registered.has(kind)


## A new prop of this kind, or null for an unknown kind. `extra` carries the kind's options.
static func make(kind: StringName, extra: Dictionary = {}) -> Node3D:
	if _registered.has(kind):
		return _registered[kind].call(extra) as Node3D
	match kind:
		&"arman":
			return _arman(bool(extra.get("torch", false)))
		&"cow_shape":
			var cow: Node3D = _cow_shape(extra.get("colour", FLAT_BLACK) as Color)
			cow.scale = Vector3.ONE * float(extra.get("scale", 1.0))
			return cow
		&"backdrop":
			# A lit wall of dusk colour behind a silhouette, so that the dark shape can be seen against it.
			var wall: Node3D = Node3D.new()
			_part(wall, extra.get("size", Vector3(500.0, 160.0, 1.0)) as Vector3, Vector3.ZERO, extra.get("colour", Color(0.5, 0.22, 0.1)) as Color, true)
			return wall
		&"dot":
			var point: Node3D = Node3D.new()
			_part(point, Vector3(0.7, 0.7, 0.7), Vector3.ZERO, Color(0.95, 0.95, 1.0), true)
			return point
		&"eye":
			return _eye()
		&"mound":
			return _box(Vector3(30.0, 6.0, 30.0), extra.get("colour", Color(0.12, 0.12, 0.09)) as Color, 0.0)
		&"star":
			return _star()
		&"ground":
			var floor_root: Node3D = Node3D.new()
			_part(floor_root, extra.get("size", Vector3(1500.0, 1.0, 1500.0)) as Vector3, Vector3.ZERO, extra.get("colour", Color(0.05, 0.05, 0.04)) as Color)
			return floor_root
	push_warning("CutsceneProps: unknown prop kind %s" % kind)
	return null


## Arman, the shared character rig; with `torch` he carries the flashlight beam of chapter 1.
static func _arman(torch: bool) -> Node3D:
	var arman: ArmanNpc = ArmanNpc.new()
	if torch:
		var light: SpotLight3D = SpotLight3D.new()
		light.name = "Torch"
		light.position = Vector3(0.3, 1.1, -0.4)
		light.spot_range = 22.0
		light.spot_angle = 30.0
		light.light_energy = 2.5
		arman.add_child(light)
	return arman


## A cow made of boxes (body, head, legs): the silhouette, in one flat colour.
static func _cow_shape(colour: Color) -> Node3D:
	var root: Node3D = Node3D.new()
	_part(root, Vector3(1.1, 1.0, 2.4), Vector3(0.0, 1.35, 0.0), colour)
	_part(root, Vector3(0.6, 0.65, 0.8), Vector3(0.0, 1.6, -1.5), colour)
	for x: float in [-0.4, 0.4]:
		for z: float in [-0.9, 0.9]:
			_part(root, Vector3(0.22, 0.9, 0.22), Vector3(x, 0.45, z), colour)
	return root


## One big eye: a dark socket, a pale ball. Its `blink` scales the ball down and up.
static func _eye() -> Node3D:
	var root: Node3D = Node3D.new()
	_part(root, Vector3(0.9, 0.55, 0.15), Vector3.ZERO, Color(0.06, 0.04, 0.03))
	var ball: MeshInstance3D = MeshInstance3D.new()
	ball.name = "Ball"
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.2
	sphere.height = 0.4
	ball.mesh = sphere
	ball.position = Vector3(0.0, 0.0, 0.1)
	ball.scale = Vector3(1.4, 1.0, 0.7)
	ball.material_override = _flat(Color(0.85, 0.8, 0.7), true)
	root.add_child(ball)
	var pupil: MeshInstance3D = MeshInstance3D.new()
	var pupil_mesh: SphereMesh = SphereMesh.new()
	pupil_mesh.radius = 0.09
	pupil_mesh.height = 0.18
	pupil.mesh = pupil_mesh
	pupil.position = Vector3(0.0, 0.0, 0.2)
	pupil.material_override = _flat(Color(0.02, 0.01, 0.01), true)
	ball.add_child(pupil)
	return root


static func _box(size: Vector3, colour: Color, lift: float) -> Node3D:
	var root: Node3D = Node3D.new()
	_part(root, size, Vector3(0.0, size.y * 0.5 + lift, 0.0), colour)
	return root


## A falling star: a thin bright streak.
static func _star() -> Node3D:
	var root: Node3D = Node3D.new()
	_part(root, Vector3(0.4, 0.4, 20.0), Vector3.ZERO, Color(1.0, 0.95, 0.8), true)
	return root


static func _part(parent: Node3D, size: Vector3, at: Vector3, colour: Color, glow: bool = false) -> MeshInstance3D:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = at
	mesh.material_override = _flat(colour, glow)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	return mesh


static func _flat(colour: Color, glow: bool) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	if glow:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
