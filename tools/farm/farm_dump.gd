extends Node
## Not shipped. Writes the farm as the game builds it for tools/farm/farm_faults.py: every visible triangle and every face of collision in the
## world, with the pieces that open shut.
## godot --headless --path . res://tools/farm/farm_dump.tscn -- OUT_FOLDER

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _out: FileAccess
var _said: Array[Dictionary] = []


func _ready() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	add_child(NoiseSystem.new())
	add_child(Notebook.new())
	var level: Node3D = (load("res://levels/farmstead/farmstead.tscn") as PackedScene).instantiate() as Node3D
	add_child(level)
	var player: Player = PLAYER.instantiate() as Player
	add_child(player)
	player.global_position = level.get(&"spawn_point")
	player.set_physics_process(false)
	var furniture: Openables = level.get(&"furniture") as Openables
	for part: Openables.Part in furniture.parts:
		furniture.set_open(part, false)
	await get_tree().create_timer(2.0).timeout
	_out = FileAccess.open(folder + "/farm.bin", FileAccess.WRITE)
	var leaves: Dictionary[Node, Openables.Part] = {}
	for part: Openables.Part in furniture.parts:
		leaves[part.node] = part
	for node: Node in level.find_children("*", "MeshInstance3D", true, false):
		var seen: MeshInstance3D = node as MeshInstance3D
		if seen.is_visible_in_tree() and seen.mesh != null and seen.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			_write_mesh(level, seen, seen.mesh, seen.global_transform, leaves.get(seen))
	for node: Node in level.find_children("*", "MultiMeshInstance3D", true, false):
		var many: MultiMeshInstance3D = node as MultiMeshInstance3D
		if many.is_visible_in_tree() and many.multimesh != null:
			_say(level, many, "multi", "", PackedVector3Array())
	for node: Node in level.find_children("*", "CollisionShape3D", true, false):
		var shape: CollisionShape3D = node as CollisionShape3D
		var body: CollisionObject3D = shape.get_parent() as CollisionObject3D
		if body is StaticBody3D and shape.shape != null and not shape.disabled and body.collision_layer & 1 != 0:
			_say(level, body, "solid", "", _placed(_faces_of(shape.shape), shape.global_transform))
	var index: FileAccess = FileAccess.open(folder + "/farm.json", FileAccess.WRITE)
	index.store_string(JSON.stringify(_said))
	index.close()
	_out.close()
	print("DUMP %d pieces" % _said.size())
	get_tree().quit()


func _write_mesh(level: Node, seen: MeshInstance3D, mesh: Mesh, place: Transform3D, part: Openables.Part) -> void:
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var corners: PackedVector3Array = points
		if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
			corners = PackedVector3Array()
			for index: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
				corners.append(points[index])
		var material: Material = mesh.surface_get_material(surface)
		_say(level, seen, "seen", material.resource_name if material != null else "", _placed(corners, place))
		if part != null:
			_said[-1]["leaf"] = {"id": part.id, "kind": String(part.kind), "reach": part.reach, "waits": Openables.WAITS.get(part.id, ""), "origin": _list(place.origin), "x": _list(place.basis.x), "y": _list(place.basis.y), "z": _list(place.basis.z)}


static func _list(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


static func _placed(points: PackedVector3Array, place: Transform3D) -> PackedVector3Array:
	return place * points


static func _faces_of(shape: Shape3D) -> PackedVector3Array:
	if shape is ConcavePolygonShape3D:
		return (shape as ConcavePolygonShape3D).get_faces()
	return shape.get_debug_mesh().get_faces() if not shape is BoxShape3D else _box((shape as BoxShape3D).size)


static func _box(size: Vector3) -> PackedVector3Array:
	var made: BoxMesh = BoxMesh.new()
	made.size = size
	return made.get_faces()


func _say(level: Node, node: Node, what: String, material: String, corners: PackedVector3Array) -> void:
	_said.append({"node": String(level.get_path_to(node)), "what": what, "material": material, "first": _out.get_position() / 12, "corners": corners.size()})
	_out.store_buffer(corners.to_byte_array())
