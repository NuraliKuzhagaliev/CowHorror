class_name MugLook
extends Node3D
## Arman's enamel mug on its string, as each peer draws it: it hangs from a handlebar (or a belt), swings when the bike turns,
## brakes and runs over the seams of the road, and clinks when it swings against the frame. It says who is it, so it is heard
## as soon as somebody rides faster than softly (MugGame.QUIET).

## From the string's knot at the bar to the ear of the mug, and the mug itself (metres).
## A big camping mug, bigger than life: in a picture of 640 by 360 one has to see from behind who has it.
const STRING: float = 0.05
const RADIUS: float = 0.07
const HEIGHT: float = 0.125
const SIDES: int = 10
const WALL: float = 0.003
const EAR_OUT: float = 0.045
const EAR_TUBE: float = 0.008
const ENAMEL: Color = Color(0.86, 0.85, 0.78)
const INSIDE: Color = Color(0.93, 0.92, 0.88)
const RIM: Color = Color(0.06, 0.09, 0.26)
const RUST: Color = Color(0.22, 0.1, 0.05)
const CORD: Color = Color(0.45, 0.13, 0.1)
## The dent: which side of it, and how deep (metres).
const DENT_SIDE: int = 3
const DENT: float = 0.018
## It hangs on its ear, so the mug lies a little on its side (radians).
const HANGS: float = 1.05

## The swing: how quickly it swings back, how soon it dies, what a change of speed does to it, and how far it goes (radians).
const PENDULUM: float = 95.0
const DAMPING: float = 2.6
const FROM_SPEED: float = 1.6
const MOST: float = 1.0
## Riding it clinks this often: at the quietest speed that is heard and at full speed (a second), and each clink kicks it.
const CLINKS: Vector2 = Vector2(0.9, 2.1)
const KICK: float = 2.4
const CLINK_DB: float = -15.0
const CLINK_REACH: float = 24.0
## Hung on somebody: loud, and it swings wildly.
const HUNG_DB: float = 0.0
const HUNG_REACH: float = 45.0
const HUNG_KICK: float = 9.0
const SOUND: String = "enamel_clink"
const TICK: String = "tag_tick"

## What it hangs from and where, and how fast that goes (m/s); null: it is not drawn.
var anchor: Node3D
var at: Vector3 = Vector3.ZERO
var pace: float = 0.0
## No sound of it on the road: a hand is on it.
var is_hushed: bool = false

var _swing: Vector2 = Vector2.ZERO
var _rate: Vector2 = Vector2.ZERO
var _last_at: Vector3 = Vector3.INF
var _last_way: Vector3 = Vector3.ZERO
var _clink_in: float = 1.0
static var _mesh: ArrayMesh


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var shown: MeshInstance3D = MeshInstance3D.new()
	shown.name = "Mug"
	shown.mesh = mesh()
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.35
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	shown.material_override = paint
	add_child(shown)


func _process(delta: float) -> void:
	visible = is_instance_valid(anchor) and anchor.is_inside_tree() and anchor.is_visible_in_tree()
	if not visible or delta <= 0.0:
		_last_at = Vector3.INF
		return
	var held: Transform3D = RigMeasure.shown(anchor)
	var knot: Vector3 = held * at
	_feel(knot, held.basis.orthonormalized(), minf(delta, 0.05))
	var upright: Basis = Basis(Vector3.UP, held.basis.get_euler().y)
	global_transform = Transform3D(upright * Basis.from_euler(Vector3(_swing.x, 0.0, _swing.y)), knot)


## The handlebar's own movement throws it about, and riding makes it clink.
func _feel(knot: Vector3, turned: Basis, delta: float) -> void:
	var way: Vector3 = (knot - _last_at) / delta if _last_at.is_finite() else Vector3.ZERO
	if way.length() > 20.0:
		way = _last_way
	var push: Vector3 = turned.inverse() * (way - _last_way)
	_last_at = knot
	_last_way = _last_way.lerp(way, 1.0 - exp(-12.0 * delta))
	_rate += Vector2(-push.z, push.x).limit_length(1.5) * FROM_SPEED * delta * 60.0 * 0.2
	_rate -= (_swing * PENDULUM + _rate * DAMPING) * delta
	_swing = (_swing + _rate * delta).limit_length(MOST)
	if is_hushed or absf(pace) <= MugGame.QUIET:
		_clink_in = minf(_clink_in, 0.35)
		return
	_clink_in -= delta
	if _clink_in <= 0.0:
		var share: float = clampf(inverse_lerp(MugGame.QUIET, BikeDash.SPEED, absf(pace)), 0.0, 1.0)
		_clink_in = randf_range(0.65, 1.35) / lerpf(CLINKS.x, CLINKS.y, share)
		_kick(KICK * (0.6 + share))
		WorldSfx.play_at(self, SOUND, knot, CLINK_DB + 5.0 * share, randf_range(1.15, 1.3), CLINK_REACH)


## How far it swings to the side now (radians).
func swing() -> float:
	return _swing.y


## Somebody has hung it here.
func ring_out() -> void:
	_kick(HUNG_KICK)
	WorldSfx.play_at(self, SOUND, _place(), HUNG_DB, 1.0, HUNG_REACH)


## One dry tick of it, not a clink: it is near, and somebody holds it back.
func tick() -> void:
	_kick(KICK)
	WorldSfx.play_at(self, TICK, _place(), 2.0, 0.9, CLINK_REACH)


## A press with nobody in reach: it rattles under the hand.
func rattle() -> void:
	_kick(KICK * 1.5)
	WorldSfx.play_at(self, TICK, _place(), -6.0, 1.25, 6.0)


func _place() -> Vector3:
	return RigMeasure.shown(anchor) * at if is_instance_valid(anchor) and anchor.is_inside_tree() else global_position


func _kick(strength: float) -> void:
	_rate += Vector2(randf_range(-1.0, 1.0), 1.0 if randf() < 0.5 else -1.0).normalized() * strength


# ---- the mug itself ---------------------------------------------------------------------------------------------------

## The string, then the mug on its ear: its middle axis lies across, the open end a little up.
static func mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	_tube(tool, Vector3.ZERO, Vector3(0.0, -STRING, 0.0), 0.002, CORD)
	# In the mug's own space it stands upright, the ear to +X.
	var lie: Basis = Basis(Vector3.FORWARD, -HANGS)
	var ear_top: Vector3 = Vector3(RADIUS + EAR_OUT, HEIGHT * 0.62, 0.0)
	var place: Transform3D = Transform3D(lie, Vector3(0.0, -STRING, 0.0) - lie * ear_top)
	var rings: Array = []
	for step: Array in [[0.0, 0.93, ENAMEL], [0.05, 1.0, ENAMEL], [0.5, 1.0, ENAMEL], [0.93, 1.0, ENAMEL], [1.0, 1.07, RIM]]:
		rings.append([_ring(float(step[0]) * HEIGHT, float(step[1]) * RADIUS, 1.0 if step[0] == 0.5 else 0.35, place), step[2]])
	for index: int in rings.size() - 1:
		_band(tool, rings[index][0], rings[index + 1][0], rings[index + 1][1])
	var inner_top: Array[Vector3] = _ring(HEIGHT, RADIUS * 1.02 - WALL, 0.0, place)
	var inner_low: Array[Vector3] = _ring(WALL * 2.0, RADIUS * 0.9, 0.5, place)
	_band(tool, rings[-1][0], inner_top, RIM)
	_band(tool, inner_top, inner_low, INSIDE)
	_disc(tool, inner_low, place * Vector3(0.0, WALL * 2.0, 0.0), INSIDE)
	_disc(tool, rings[0][0], place * Vector3.ZERO, RUST)
	var ear: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-0.002, 0.8), Vector2(EAR_OUT * 0.8, 0.8), Vector2(EAR_OUT, 0.62), Vector2(EAR_OUT * 0.8, 0.3), Vector2(-0.002, 0.24)]:
		ear.append(place * Vector3(RADIUS + corner.x, HEIGHT * corner.y, 0.0))
	for index: int in ear.size() - 1:
		_tube(tool, ear[index], ear[index + 1], EAR_TUBE, RIM)
	tool.generate_normals()
	_mesh = tool.commit()
	return _mesh


static func _ring(height: float, radius: float, dented: float, place: Transform3D) -> Array[Vector3]:
	var ring: Array[Vector3] = []
	for index: int in SIDES:
		var far: float = radius - (DENT * dented if index == DENT_SIDE else 0.0)
		ring.append(place * Vector3(cos(TAU * index / SIDES) * far, height, sin(TAU * index / SIDES) * far))
	return ring


static func _band(tool: SurfaceTool, low: Array[Vector3], high: Array[Vector3], colour: Color) -> void:
	for index: int in low.size():
		var next: int = (index + 1) % low.size()
		# Enamel is chipped off at the dent.
		tool.set_color(RUST if colour == ENAMEL and index == DENT_SIDE and low[index].distance_to(high[index]) > HEIGHT * 0.4 else colour)
		for corner: Vector3 in [low[index], high[index], high[next], low[index], high[next], low[next]]:
			tool.add_vertex(corner)


static func _disc(tool: SurfaceTool, ring: Array[Vector3], middle: Vector3, colour: Color) -> void:
	tool.set_color(colour)
	for index: int in ring.size():
		for corner: Vector3 in [middle, ring[index], ring[(index + 1) % ring.size()]]:
			tool.add_vertex(corner)


static func _tube(tool: SurfaceTool, from: Vector3, to: Vector3, radius: float, colour: Color) -> void:
	tool.set_color(colour)
	var along: Vector3 = (to - from).normalized()
	var side: Vector3 = along.cross(Vector3.BACK if absf(along.z) < 0.9 else Vector3.UP).normalized() * radius
	var other: Vector3 = along.cross(side.normalized()) * radius
	var corners: Array[Vector3] = [side + other, side - other, -side - other, -side + other]
	for index: int in 4:
		var next: int = (index + 1) % 4
		for corner: Vector3 in [from + corners[index], to + corners[index], to + corners[next], from + corners[index], to + corners[next], from + corners[next]]:
			tool.add_vertex(corner)
