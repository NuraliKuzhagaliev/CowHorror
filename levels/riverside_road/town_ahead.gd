class_name TownAhead
extends Node3D
## The town goes on past the end of the evening map (docs/MAP_EDGES.md). Both ends of the artist's stretch have the same
## cross section (road, bike path, promenade, river, the far bank), so what lies at its beginning, before the big bridge,
## is drawn once more after its end: the same meshes and materials, a little turned so that the bike path runs on without
## a kink. Only to be looked at: no collision, no lights of its own, hidden at night.

## The middle of the bike path at the beginning of the stretch and at its end (world), and the turn between them.
const BEGINNING: Vector3 = Vector3(4.7, 0.0, 612.9)
const END: Vector3 = Vector3(-3.0, 0.0, -1.35)
const TURN: float = deg_to_rad(5.0)
## What is repeated: from the beginning (z) up to just before the bridge; long ground and rows of houses go on under it.
const FROM_Z: float = 613.2
const PROPS_TO_Z: float = 428.0
const GROUND_TO_Z: float = 330.0
## A mesh longer than this along the way is cut to the repeated part, a shorter one is taken or left whole.
const LONG: float = 30.0
## The artist's bare strips after the end: the repeated town lies in their place. Their first metres (down to this world z)
## stay, a little lower, under the wedge that the turn leaves open across the river.
const BARE_STRIPS: String = "env_seg01_ground_east_*"
const STRIPS_TO_Z: float = -40.0
const STRIPS_SINK: float = 0.12
## Not repeated: things of the bridge, and the cars (CityTraffic has its own).
const LEFT_OUT: Array[String] = ["bridge", "veh_", "led_", "traffic_"]
## A hair lower than the map itself, so that where both lie the map is seen.
const SINK: float = 0.03


static func create(level: Node3D, stretch: Node3D) -> TownAhead:
	var ahead: TownAhead = TownAhead.new()
	ahead.name = "TownAhead"
	var turn: Basis = Basis(Vector3.UP, TURN)
	ahead.transform = Transform3D(turn, END + Vector3.DOWN * SINK - turn * BEGINNING)
	for node: Node in stretch.find_children("*", "MeshInstance3D", true, false):
		if String(node.name).match(BARE_STRIPS):
			_shorten(node as MeshInstance3D, stretch)
		else:
			ahead._repeat(node as MeshInstance3D, stretch)
	level.add_child(ahead)
	return ahead


static func _shorten(strip: MeshInstance3D, stretch: Node3D) -> void:
	var rest: ArrayMesh = cut(strip.mesh, stretch.transform * MapDoors.in_holder(strip, stretch), INF, STRIPS_TO_Z)
	strip.visible = rest != null
	if rest == null:
		return
	var looks: Array[Material] = []
	for surface: int in rest.get_meta(&"surfaces") as Array[int]:
		looks.append(strip.get_active_material(surface))
	strip.mesh = rest
	for surface: int in looks.size():
		strip.set_surface_override_material(surface, looks[surface])
	strip.position.y -= STRIPS_SINK


func _repeat(source: MeshInstance3D, stretch: Node3D) -> void:
	if source.mesh == null or not source.visible or LEFT_OUT.any(
			func(word: String) -> bool: return String(source.name).contains(word)):
		return
	# The level itself stands at the origin: the place of the mesh in it is its place in the world.
	var at: Transform3D = stretch.transform * MapDoors.in_holder(source, stretch)
	var box: AABB = at * source.mesh.get_aabb()
	var shown: Mesh = source.mesh
	if box.size.z > LONG:
		shown = cut(source.mesh, at, FROM_Z, GROUND_TO_Z)
	elif box.get_center().z > FROM_Z or box.get_center().z < PROPS_TO_Z:
		return
	if shown == null:
		return
	var copy: MeshInstance3D = MeshInstance3D.new()
	copy.mesh = shown
	copy.transform = at
	copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	copy.material_override = source.material_override
	if shown == source.mesh:
		for surface: int in shown.get_surface_count():
			copy.set_surface_override_material(surface, source.get_surface_override_material(surface))
	else:
		var surfaces: Array = shown.get_meta(&"surfaces") as Array
		for surface: int in surfaces.size():
			copy.set_surface_override_material(surface, source.get_active_material(surfaces[surface]))
	add_child(copy)


## The part of a mesh between two lines across the way (world z); null when nothing of it lies there. Triangles that the
## near line runs through are split on it. `surfaces` (a meta) says which surface of the whole each kept one was.
static func cut(whole: Mesh, at: Transform3D, from_z: float, to_z: float) -> ArrayMesh:
	var made: ArrayMesh = ArrayMesh.new()
	var kept: Array[int] = []
	# The world z of a corner, without the rest of the transform.
	var row: Vector3 = Vector3(at.basis.x.z, at.basis.y.z, at.basis.z.z)
	for surface: int in whole.get_surface_count():
		var arrays: Array = whole.surface_get_arrays(surface)
		var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = []
		if arrays[Mesh.ARRAY_INDEX] != null:
			order = arrays[Mesh.ARRAY_INDEX]
		else:
			order = PackedInt32Array(range(corners.size()))
		var inside: PackedInt32Array = []
		var split: PackedInt32Array = []
		for index: int in range(0, order.size(), 3):
			var a: float = row.dot(corners[order[index]]) + at.origin.z
			var b: float = row.dot(corners[order[index + 1]]) + at.origin.z
			var c: float = row.dot(corners[order[index + 2]]) + at.origin.z
			var near: float = maxf(a, maxf(b, c))
			if (a + b + c) / 3.0 < to_z or minf(a, minf(b, c)) >= from_z:
				continue
			(inside if near <= from_z else split).append_array([order[index], order[index + 1], order[index + 2]])
		arrays[Mesh.ARRAY_INDEX] = inside
		_split(arrays, split, func(corner: Vector3) -> float: return row.dot(corner) + at.origin.z - from_z)
		if (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			continue
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		kept.append(surface)
	made.set_meta(&"surfaces", kept)
	return null if kept.is_empty() else made


## Adds to `arrays` what lies behind the line of each triangle of `order`. `past` is the distance of a corner over it.
static func _split(arrays: Array, order: PackedInt32Array, past: Callable) -> void:
	var inside: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for index: int in range(0, order.size(), 3):
		var part: PackedInt32Array = []
		for side: int in 3:
			var from: int = order[index + side]
			var to: int = order[index + (side + 1) % 3]
			var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var a: float = past.call(corners[from])
			var b: float = past.call(corners[to])
			if a <= 0.0:
				part.append(from)
			if a * b < 0.0:
				part.append(_corner_between(arrays, from, to, a / (a - b)))
		for corner: int in range(1, part.size() - 1):
			inside.append_array([part[0], part[corner], part[corner + 1]])
	arrays[Mesh.ARRAY_INDEX] = inside


## A new corner on the edge between two; returns its number.
static func _corner_between(arrays: Array, from: int, to: int, share: float) -> int:
	var count: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for kind: int in Mesh.ARRAY_INDEX:
		if arrays[kind] == null:
			continue
		# A tangent is four numbers, the other lists hold one value for each corner.
		var width: int = 4 if kind == Mesh.ARRAY_TANGENT else 1
		if arrays[kind].size() != count * width:
			continue
		for number: int in width:
			arrays[kind].append(lerp(arrays[kind][from * width + number], arrays[kind][to * width + number], share))
	return count
