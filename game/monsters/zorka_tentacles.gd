class_name ZorkaTentacles
extends Node3D
## The red tentacles of Zorka's combat form, built in code (no model file): eight walking tentacles out of her flanks and
## belly and two whips out of her back. Every frame each tentacle is a curve from its root on the body to its tip, with
## a writhing wave along it, drawn as one low-poly tube mesh with the PS1 shader.
##
## Walking is procedural, like `LimbAnimator`: it works from how the body really moves on this peer, so every peer
## animates the same from the replicated position with no network traffic. A tip stays planted on the ground until the
## body has moved so far that it pulls, then it steps ahead along the motion; the two diagonal groups take turns, like a
## spider. `reach_for` sends the whips and the two front tentacles at a target; `retract` brings them back.
##
## Child of `ZorkaForm` (same transform as the body node, forward = -Z). `ZorkaForm` sets `progress` (0 to 1, see
## `ZorkaCombat`) and `body` (the transform of the model: lift, swell, yaw) every frame before this node draws.

## A tip planted on the ground (index of the tentacle, 0 or 1 = which group).
signal planted(index: int, group: int)

const WALKERS: int = 8
const WHIPS: int = 2
## Where the tentacles come out, in the model's own space (+Z = the head, metres; the hide of S0 is 0.47 m to a side).
const WALKER_ROOTS: Array[Vector3] = [
	Vector3(0.40, 0.80, 0.55), Vector3(0.43, 0.76, 0.17), Vector3(0.43, 0.76, -0.22), Vector3(0.40, 0.80, -0.62),
	Vector3(-0.40, 0.80, 0.55), Vector3(-0.43, 0.76, 0.17), Vector3(-0.43, 0.76, -0.22), Vector3(-0.40, 0.80, -0.62),
]
const WHIP_ROOTS: Array[Vector3] = [Vector3(0.14, 1.42, 0.05), Vector3(-0.14, 1.42, -0.35)]
## Sideways reach of a planted tip from the middle line (m) and how far forward or back of its root it rests.
const FOOT_SPREAD: float = 1.5
const FOOT_STRETCH: float = 1.3
## A tip steps when it is this far from where it should be (m), plus a share of the speed.
const STEP_DISTANCE: float = 0.5
const STEP_PER_SPEED: float = 0.06
## Seconds a step takes at rest and at the fastest, and how high the tip lifts.
const STEP_SECONDS_SLOW: float = 0.32
const STEP_SECONDS_FAST: float = 0.15
const STEP_HEIGHT: float = 0.4
## The tip aims this many seconds ahead of the motion.
const STEP_LEAD: float = 0.22
## Beyond this lag a tip steps at once, whatever its group does (a teleport or a sharp turn).
const FORCE_STEP_DISTANCE: float = 2.6

## Tube: points along a tentacle, sides of the tube, radius at the root and at the tip.
const POINTS: int = 12
const SIDES: int = 6
const WALKER_RADIUS: float = 0.11
const WHIP_RADIUS: float = 0.085
const TIP_RADIUS: float = 0.016
## The root is this much thicker than the tube (a torn, swollen stump on the hide).
const ROOT_BULGE: float = 0.8
const ROOT_COLOR: Color = Color(0.32, 0.015, 0.025)
const TIP_COLOR: Color = Color(0.72, 0.07, 0.05)
## Every this many rings a darker band: the tentacles look ringed and wet.
const BAND_EVERY: int = 3
const BAND_DARK: float = 0.62

## Writhing: amplitude (m) while walking, while bursting out, and of the whips; speed of the wave.
const WRITHE_WALK: float = 0.05
const WRITHE_BURST: float = 0.3
const WRITHE_WHIP: float = 0.28
const WRITHE_SPEED: float = 7.0
## Seconds to reach a target or to let it go.
const REACH_SECONDS: float = 0.25

## 0 = hidden, 1 = the full combat form (`ZorkaCombat`).
var progress: float = 0.0
## The transform of the model relative to this node: lift, swell, the half turn of the models.
var body: Transform3D = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
## Where each tip is now (world), for tests and the kill scene.
var tips: PackedVector3Array = PackedVector3Array()
## Steps that ended, for tests.
var steps_done: int = 0
var reach_target: Node3D
## Seconds since the change began, from `ZorkaForm`: the writhing runs on it, so every peer waves in step.
var clock: float = 0.0

var _feet: PackedVector3Array = PackedVector3Array()
var _step_from: PackedVector3Array = PackedVector3Array()
var _step_to: PackedVector3Array = PackedVector3Array()
var _step_t: PackedFloat32Array = PackedFloat32Array()
var _stepping: Array[bool] = []
var _have_feet: bool = false
var _reach: float = 0.0
var _last_origin: Vector3 = Vector3.ZERO
var _have_last: bool = false
var _velocity: Vector3 = Vector3.ZERO
var _mesh: ArrayMesh = ArrayMesh.new()
var _instance: MeshInstance3D
var _material: ShaderMaterial


func _ready() -> void:
	var count: int = WALKERS + WHIPS
	tips.resize(count)
	_feet.resize(WALKERS)
	_step_from.resize(WALKERS)
	_step_to.resize(WALKERS)
	_step_t.resize(WALKERS)
	_stepping.resize(WALKERS)
	_stepping.fill(false)
	_material = ShaderMaterial.new()
	_material.shader = PsxMaterial.SHADER
	_material.set_shader_parameter(&"albedo", Color.WHITE)
	_material.set_shader_parameter(&"use_vertex_color", true)
	_material.set_shader_parameter(&"roughness", 0.55)
	_instance = MeshInstance3D.new()
	_instance.name = "TentacleMesh"
	_instance.mesh = _mesh
	_instance.material_override = _material
	_instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	# The tube is rebuilt from world points every frame: it lives in world space, outside the body's interpolation.
	_instance.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_instance.top_level = true
	add_child(_instance)
	_instance.global_transform = Transform3D.IDENTITY
	_instance.visible = false


## Sends the whips and the two front tentacles at `target` (its chest height). Visual only.
func reach_for(target: Node3D) -> void:
	reach_target = target


## Brings the reaching tentacles back to walking.
func retract() -> void:
	reach_target = null


## Whether walker `index` has its tip on the ground now (not stepping).
func is_planted(index: int) -> bool:
	return _have_feet and not _stepping[index] and ZorkaCombat.plant(progress) >= 1.0 and not (is_reacher(index) and _reach > 0.0)


func is_reaching() -> bool:
	return reach_target != null and is_instance_valid(reach_target)


## The tentacles that reach: the whips and the front one of each side.
static func is_reacher(index: int) -> bool:
	return index >= WALKERS or index == 0 or index == 4


## The group of a walker: diagonal neighbours share it, the groups take turns.
static func group_of(index: int) -> int:
	return (index % 4 + (1 if index >= 4 else 0)) % 2


func _process(delta: float) -> void:
	var frame: Transform3D = _frame()
	_measure(frame.origin, delta)
	_reach = move_toward(_reach, 1.0 if is_reaching() else 0.0, delta / REACH_SECONDS)
	if progress <= 0.0 and _reach <= 0.0:
		_instance.visible = false
		_have_feet = false
		return
	_instance.visible = true
	if not _have_feet:
		_place_feet(frame)
	_walk(frame, delta)
	_draw(frame)


## The world transform the body is drawn at this frame.
func _frame() -> Transform3D:
	if is_physics_interpolated_and_enabled():
		return get_global_transform_interpolated()
	return global_transform


func _measure(origin: Vector3, delta: float) -> void:
	if _have_last and delta > 0.0:
		var moved: Vector3 = (origin - _last_origin) * Vector3(1.0, 0.0, 1.0)
		if moved.length() > FORCE_STEP_DISTANCE * 2.0:
			moved = Vector3.ZERO
		_velocity = _velocity.lerp(moved / delta, clampf(delta * 8.0, 0.0, 1.0))
	_last_origin = origin
	_have_last = true


## Where walker `index` rests under the body (local to this node, on the ground).
func rest_point(index: int) -> Vector3:
	var root: Vector3 = WALKER_ROOTS[index]
	# Each tentacle a little different (fixed per index, the same on every peer): no neat spider legs.
	var spread: float = FOOT_SPREAD * (1.0 + 0.14 * sin(float(index) * 2.3 + 0.4))
	var stretch: float = FOOT_STRETCH * (1.0 + 0.12 * cos(float(index) * 1.9))
	var model_spot: Vector3 = Vector3(signf(root.x) * spread, 0.0, root.z * stretch + 0.12)
	var local: Vector3 = body.basis.orthonormalized() * model_spot
	local.y = 0.0
	return local


func _place_feet(frame: Transform3D) -> void:
	for index: int in WALKERS:
		_feet[index] = _ground(frame * rest_point(index), frame.origin.y)
		_stepping[index] = false
	_have_feet = true


func _walk(frame: Transform3D, delta: float) -> void:
	var speed: float = _velocity.length()
	var threshold: float = STEP_DISTANCE + speed * STEP_PER_SPEED
	var seconds: float = lerpf(STEP_SECONDS_SLOW, STEP_SECONDS_FAST, clampf(speed / 6.0, 0.0, 1.0))
	var busy: Array[bool] = [false, false]
	for index: int in WALKERS:
		if _stepping[index]:
			busy[group_of(index)] = true
	for index: int in WALKERS:
		var wanted: Vector3 = frame * rest_point(index) + _velocity * STEP_LEAD
		if _stepping[index]:
			_step_t[index] = minf(_step_t[index] + delta / seconds, 1.0)
			if _step_t[index] >= 1.0:
				_stepping[index] = false
				_feet[index] = _step_to[index]
				steps_done += 1
				planted.emit(index, group_of(index))
			continue
		var lag: float = (_feet[index] - wanted).length()
		var other_busy: bool = busy[1 - group_of(index)]
		if (lag > threshold and not other_busy) or lag > FORCE_STEP_DISTANCE:
			_stepping[index] = true
			_step_t[index] = 0.0
			_step_from[index] = _feet[index]
			_step_to[index] = _ground(wanted + _velocity * seconds * 0.5, frame.origin.y)
			busy[group_of(index)] = true


## Where a planted tip is drawn now.
func _foot_now(index: int) -> Vector3:
	if not _stepping[index]:
		return _feet[index]
	var t: float = _step_t[index]
	return _step_from[index].lerp(_step_to[index], t) + Vector3.UP * STEP_HEIGHT * sin(t * PI)


## The ground under a point, or `fallback` height without a world to ask.
func _ground(point: Vector3, fallback: float) -> Vector3:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if is_inside_tree() else null
	if space != null:
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			Vector3(point.x, fallback + 1.6, point.z), Vector3(point.x, fallback - 1.6, point.z), 1
		)
		var hit: Dictionary = space.intersect_ray(ray)
		if not hit.is_empty():
			return hit["position"] as Vector3
	return Vector3(point.x, fallback, point.z)


func _draw(frame: Transform3D) -> void:
	var to_local: Transform3D = Transform3D.IDENTITY
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()
	var count: int = WALKERS + WHIPS
	for index: int in count:
		var out: float = ZorkaCombat.extend(progress, index, count)
		if is_reacher(index):
			out = maxf(out, _reach)
		if out <= 0.001:
			tips[index] = frame * (body * _root_of(index))
			continue
		var points: PackedVector3Array = _curve(frame, index, out)
		tips[index] = points[points.size() - 1]
		var thickness: float = 1.0 + 0.15 * sin(float(index) * 3.7)
		var radius: float = (WHIP_RADIUS if index >= WALKERS else WALKER_RADIUS) * thickness * (0.45 + 0.55 * minf(out, 1.0))
		_tube(points, radius, to_local, vertices, normals, colors, indices)
	_mesh.clear_surfaces()
	if vertices.is_empty():
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


func _root_of(index: int) -> Vector3:
	return WALKER_ROOTS[index] if index < WALKERS else WHIP_ROOTS[index - WALKERS]


## The points of a tentacle in world space: a curve from the root to the tip, cut at `out`, with a writhing wave.
func _curve(frame: Transform3D, index: int, out: float) -> PackedVector3Array:
	var root: Vector3 = frame * (body * _root_of(index))
	var outward: Vector3 = (frame.basis * (body.basis * Vector3(signf(_root_of(index).x), 0.0, 0.0))).normalized()
	var phase: float = float(index) * 1.7
	var air: Vector3 = _air_tip(root, outward, index, phase, frame)
	var tip: Vector3 = air
	if index < WALKERS:
		tip = air.lerp(_foot_now(index), ZorkaCombat.plant(progress))
	if is_reacher(index) and _reach > 0.0 and is_reaching():
		tip = tip.lerp(_reach_point(index), _reach)
	var span: float = root.distance_to(tip)
	var c1: Vector3 = root + outward * span * 0.35 + Vector3.UP * span * 0.25
	var c2: Vector3 = tip + Vector3.UP * span * 0.55 + outward * span * 0.1
	if index >= WALKERS:
		c1 = root + Vector3.UP * span * 0.4 + outward * 0.2
		c2 = tip - outward * span * 0.15
	var writhe: float = lerpf(WRITHE_BURST, WRITHE_WALK, ZorkaCombat.plant(progress))
	if index >= WALKERS:
		writhe = WRITHE_WHIP
	if is_reacher(index):
		writhe = lerpf(writhe, WRITHE_WALK, _reach)
	var points: PackedVector3Array = PackedVector3Array()
	points.resize(POINTS)
	for k: int in POINTS:
		var t: float = float(k) / float(POINTS - 1) * minf(out, 1.0)
		var point: Vector3 = _bezier(root, c1, c2, tip, t)
		var envelope: float = sin(t * PI) * (0.4 + 0.6 * t)
		var wave: float = sin(t * 9.0 - clock * WRITHE_SPEED + phase)
		var wave2: float = cos(t * 6.0 - clock * WRITHE_SPEED * 0.7 + phase * 1.3)
		point += (outward.cross(Vector3.UP) * wave + Vector3.UP * wave2 * 0.6) * writhe * envelope
		points[k] = point
	# A tentacle that is still coming out is shorter than its curve: stretch the last point a little past the cut.
	if out > 1.0:
		points[POINTS - 1] = points[POINTS - 2].lerp(points[POINTS - 1], out)
	return points


## Where a tip is when it is not on the ground: out and up from its root, waving.
func _air_tip(root: Vector3, outward: Vector3, index: int, phase: float, frame: Transform3D) -> Vector3:
	var forward: Vector3 = -frame.basis.z.normalized()
	var swing: float = sin(clock * 3.1 + phase)
	if index >= WALKERS:
		return root + Vector3.UP * (0.75 + 0.25 * swing) + outward * 0.45 + forward * (1.0 + 0.3 * cos(clock * 2.3 + phase))
	return root + outward * 1.2 + Vector3.UP * (0.35 + 0.35 * swing) + forward * 0.3 * cos(clock * 2.7 + phase)


## Where reacher `index` grips the target: around the chest, each a little apart.
func _reach_point(index: int) -> Vector3:
	var at: Vector3 = reach_target.global_position + Vector3.UP * 1.1
	var spread: Dictionary[int, Vector3] = {
		0: Vector3(0.22, -0.35, 0.0), 4: Vector3(-0.22, -0.35, 0.0),
		WALKERS: Vector3(0.18, 0.3, 0.1), WALKERS + 1: Vector3(-0.18, 0.15, -0.1),
	}
	return at + reach_target.global_basis * spread.get(index, Vector3.ZERO)


static func _bezier(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: float) -> Vector3:
	var u: float = 1.0 - t
	return a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t


## Adds a tapered tube along `points` (world) to the mesh arrays (local).
func _tube(
	points: PackedVector3Array, radius: float, to_local: Transform3D, vertices: PackedVector3Array,
	normals: PackedVector3Array, colors: PackedColorArray, indices: PackedInt32Array
) -> void:
	var first: int = vertices.size()
	var count: int = points.size()
	var side: Vector3 = Vector3.RIGHT
	for k: int in count:
		var along: Vector3 = (points[mini(k + 1, count - 1)] - points[maxi(k - 1, 0)]).normalized()
		if along.length() < 0.5:
			along = Vector3.UP
		# Carry the side vector along the curve so the tube does not twist.
		side = (side - along * side.dot(along))
		if side.length() < 0.01:
			side = along.cross(Vector3.FORWARD if absf(along.y) > 0.9 else Vector3.UP)
		side = side.normalized()
		var up: Vector3 = along.cross(side).normalized()
		var t: float = float(k) / float(count - 1)
		var r: float = lerpf(radius, TIP_RADIUS, pow(t, 0.8))
		# A swollen, darker root where it tore out of the hide.
		r *= 1.0 + ROOT_BULGE * maxf(1.0 - t * 5.0, 0.0)
		var colour: Color = ROOT_COLOR.lerp(TIP_COLOR, pow(t, 0.7))
		# Uneven, wet-looking flesh: each ring a little lighter or darker (fixed, the same on every peer).
		colour = colour * (1.0 + 0.16 * sin(float(k) * 2.9 + radius * 40.0))
		colour.a = 1.0
		if k % BAND_EVERY == BAND_EVERY - 1:
			colour = colour * BAND_DARK
			colour.a = 1.0
		for s: int in SIDES:
			var angle: float = TAU * float(s) / float(SIDES)
			var normal: Vector3 = side * cos(angle) + up * sin(angle)
			vertices.append(to_local * (points[k] + normal * r))
			normals.append((to_local.basis * normal).normalized())
			colors.append(colour)
	for k: int in count - 1:
		for s: int in SIDES:
			var a: int = first + k * SIDES + s
			var b: int = first + k * SIDES + (s + 1) % SIDES
			var c: int = a + SIDES
			var d: int = b + SIDES
			indices.append(a)
			indices.append(c)
			indices.append(b)
			indices.append(b)
			indices.append(c)
			indices.append(d)
