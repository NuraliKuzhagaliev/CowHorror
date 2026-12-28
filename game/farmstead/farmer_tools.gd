class_name FarmerTools
extends RefCounted
## What the farmer works with (`WorkShow`): his axe, his bucket, the strokes on the barn wall, the chips that fly and the
## slops that run. Built from a few flat faces like his lantern (`FarmsteadFarmer.dress`), sized for his hands.

## The axe: from the grip (the origin) up its own Y to the middle of the head; the edge looks along -Z.
const AXE_REACH: float = 0.86
const STROKE: Vector3 = Vector3(0.022, 0.26, 0.012)
const BUCKET_HIGH: float = 0.4
const BUCKET_WIDE: Vector2 = Vector2(0.15, 0.2)
const SIDES: int = 9
const WOOD: Color = Color(0.34, 0.23, 0.13)
const WOOD_WORN: Color = Color(0.46, 0.34, 0.2)
const IRON: Color = Color(0.13, 0.12, 0.12)
const EDGE: Color = Color(0.62, 0.62, 0.6)
const TIN: Color = Color(0.36, 0.38, 0.38)
const TIN_RUST: Color = Color(0.32, 0.2, 0.12)
const SLOPS: Color = Color(0.3, 0.13, 0.08)
const CHALK: Color = Color(0.86, 0.85, 0.78)


static func axe() -> MeshInstance3D:
	var st: SurfaceTool = _begin()
	# The handle, thicker at the end he holds.
	_box(st, Vector3(0.0, -0.09, 0.0), Vector2(0.03, 0.045), Vector3(0.0, 0.3, 0.008), Vector2(0.022, 0.032), WOOD_WORN, WOOD)
	_box(st, Vector3(0.0, 0.3, 0.008), Vector2(0.022, 0.032), Vector3(0.0, AXE_REACH + 0.09, 0.0), Vector2(0.02, 0.034), WOOD, WOOD)
	# The head: a thick poll behind, a wide thin edge before.
	var poll: Array[Vector3] = _ring(0.09, 0.05, 0.036)
	var eye: Array[Vector3] = _ring(-0.03, 0.055, 0.036)
	var edge: Array[Vector3] = _ring(-0.2, 0.13, 0.003)
	_skin(st, poll, eye, IRON, IRON)
	_skin(st, eye, edge, IRON, EDGE)
	_face(st, poll[3], poll[2], poll[1], poll[0], IRON)
	_face(st, edge[0], edge[1], edge[2], edge[3], EDGE)
	return _end(st, "Axe")


## Four corners of the head at this depth, half as high and as thick as said.
static func _ring(z: float, high: float, thick: float) -> Array[Vector3]:
	return [
		Vector3(-thick, AXE_REACH - high, z), Vector3(thick, AXE_REACH - high, z), Vector3(thick, AXE_REACH + high, z),
		Vector3(-thick, AXE_REACH + high, z),
	]


## Hangs by its handle: the origin is where the hand is, the bucket under it.
static func bucket() -> MeshInstance3D:
	var st: SurfaceTool = _begin()
	var top: float = -0.2
	var bottom: float = top - BUCKET_HIGH
	for index: int in SIDES:
		var a: Vector3 = _round(index)
		var b: Vector3 = _round(index + 1)
		var low: Array[Vector3] = [a * BUCKET_WIDE.x + Vector3.UP * bottom, b * BUCKET_WIDE.x + Vector3.UP * bottom]
		var high: Array[Vector3] = [a * BUCKET_WIDE.y + Vector3.UP * top, b * BUCKET_WIDE.y + Vector3.UP * top]
		var tint: Color = TIN if index % 3 != 0 else TIN.lerp(TIN_RUST, 0.6)
		_quad(st, [low[0], low[1], high[1], high[0]], [TIN_RUST, TIN_RUST, tint, tint])
		_quad(st, [low[1] * Vector3(0.94, 1.0, 0.94), low[0] * Vector3(0.94, 1.0, 0.94), high[0] * Vector3(0.94, 1.0, 0.94), high[1] * Vector3(0.94, 1.0, 0.94)], [IRON, IRON, TIN_RUST, TIN_RUST])
		_quad(st, [low[1], low[0], Vector3.UP * bottom, Vector3.UP * bottom], [TIN_RUST, TIN_RUST, IRON, IRON])
		# What is in it.
		var full: float = top - 0.09
		_quad(st, [a * 0.17 + Vector3.UP * full, b * 0.17 + Vector3.UP * full, Vector3.UP * full, Vector3.UP * full], [SLOPS, SLOPS, SLOPS, SLOPS], true)
	# The handle, an arch of three pieces.
	var arch: Array[Vector3] = [Vector3(-BUCKET_WIDE.y, top, 0.0), Vector3(-0.09, 0.0, 0.0), Vector3(0.09, 0.0, 0.0), Vector3(BUCKET_WIDE.y, top, 0.0)]
	for index: int in 3:
		_box(st, arch[index], Vector2(0.008, 0.008), arch[index + 1], Vector2(0.008, 0.008), IRON, IRON)
	return _end(st, "Bucket")


## The strokes on the wall: so many places for them, none shown yet.
static func strokes(most: int) -> MultiMeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = STROKE
	var chalk: StandardMaterial3D = StandardMaterial3D.new()
	chalk.albedo_color = CHALK
	chalk.roughness = 1.0
	box.material = chalk
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = box
	many.instance_count = most
	many.visible_instance_count = 0
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.name = "Tally"
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Chips that fly off the block at a blow.
static func chips() -> CPUParticles3D:
	var chip: CPUParticles3D = _pieces("Chips", Vector3(0.03, 0.012, 0.055), WOOD_WORN.lightened(0.15))
	chip.amount = 16
	chip.lifetime = 0.9
	chip.one_shot = true
	chip.explosiveness = 1.0
	chip.direction = Vector3.UP
	chip.spread = 60.0
	chip.initial_velocity_min = 1.6
	chip.initial_velocity_max = 3.6
	chip.angular_velocity_max = 500.0
	return chip


## What runs out of the bucket.
static func slops() -> CPUParticles3D:
	var drop: CPUParticles3D = _pieces("Slops", Vector3(0.035, 0.09, 0.035), SLOPS)
	drop.amount = 26
	drop.lifetime = 0.45
	drop.direction = Vector3.DOWN
	drop.spread = 7.0
	drop.initial_velocity_min = 0.6
	drop.initial_velocity_max = 1.1
	drop.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drop.emission_sphere_radius = 0.045
	return drop


static func _pieces(called: String, size: Vector3, tint: Color) -> CPUParticles3D:
	var made: CPUParticles3D = CPUParticles3D.new()
	made.name = called
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	var matter: StandardMaterial3D = StandardMaterial3D.new()
	matter.albedo_color = tint
	box.material = matter
	made.mesh = box
	made.gravity = Vector3.DOWN * 9.8
	made.emitting = false
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


# ---- faces -----------------------------------------------------------------------------------------------------------

static func _begin() -> SurfaceTool:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st


static func _end(st: SurfaceTool, called: String) -> MeshInstance3D:
	st.generate_normals()
	var matter: StandardMaterial3D = StandardMaterial3D.new()
	matter.vertex_color_use_as_albedo = true
	matter.roughness = 0.85
	matter.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(matter)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = called
	node.mesh = st.commit()
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return node


static func _round(index: int) -> Vector3:
	var angle: float = TAU * index / SIDES
	return Vector3(cos(angle), 0.0, sin(angle))


## Corners in turn; the outside is where they run clockwise.
static func _quad(st: SurfaceTool, at: Array[Vector3], tint: Array[Color], flips: bool = false) -> void:
	for index: int in ([0, 2, 1, 0, 3, 2] if flips else [0, 1, 2, 0, 2, 3]):
		st.set_color(tint[index])
		st.add_vertex(at[index])


static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	_quad(st, [a, b, c, d], [tint, tint, tint, tint])


## The four sides between two rings of corners.
static func _skin(st: SurfaceTool, from: Array[Vector3], to: Array[Vector3], tint_from: Color, tint_to: Color) -> void:
	for index: int in 4:
		var next: int = (index + 1) % 4
		_quad(st, [from[index], from[next], to[next], to[index]], [tint_from, tint_from, tint_to, tint_to])


## A bar from one point to another, half as wide (across, deep) at each end as said.
static func _box(st: SurfaceTool, from: Vector3, wide_from: Vector2, to: Vector3, wide_to: Vector2, tint_from: Color, tint_to: Color) -> void:
	var along: Vector3 = (to - from).normalized()
	var deep: Vector3 = Vector3.BACK if absf(along.z) < 0.9 else Vector3.UP
	var across: Vector3 = along.cross(deep).normalized()
	deep = across.cross(along).normalized()
	var ends: Array[Array] = [[], []]
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
		ends[0].append(from + across * wide_from.x * corner.x + deep * wide_from.y * corner.y)
		ends[1].append(to + across * wide_to.x * corner.x + deep * wide_to.y * corner.y)
	var low: Array[Vector3] = []
	var high: Array[Vector3] = []
	low.assign(ends[0])
	high.assign(ends[1])
	_skin(st, low, high, tint_from, tint_to)
	_face(st, low[3], low[2], low[1], low[0], tint_from)
	_face(st, high[0], high[1], high[2], high[3], tint_to)
