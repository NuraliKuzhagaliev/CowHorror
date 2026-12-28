class_name FenceBreak
extends Node3D
## A piece of the artist's fence along the field, boarded up with old planks, that something breaks through: it bulges and
## rattles, then every post and plank flies over the road, comes down, bounces and lies there from then on. Only looks,
## reckoned by every peer from the same clock and the same dice; the map's invisible wall behind it stays.
## Space of the node: the origin is on the middle of the road, X along it, -Z the way everything flies.

const FENCE: String = "env_loc03_field_fence"
const WIRE: String = "env_loc03_field_fence_wire"
const PLANK: Texture2D = preload("res://assets/swarm/old_plank.png")
const HALF_LONG: float = 13.5
const PLANK_SIZE: Vector3 = Vector3(1.0, 0.17, 0.032)
const ROWS: Array[float] = [0.28, 0.66, 1.04, 1.36]
## The bulge before it gives way: metres, and how long it takes.
const BULGE: float = 0.42
const GROANS: float = 2.4
const FLIES_FOR: float = 6.0
const GRAVITY: float = 9.8

class Piece:
	var home: Transform3D
	var size: Vector3
	var velocity: Vector3
	var spin: Vector3
	var delay: float
	## A post of the map, or null for a plank (drawn by the MultiMesh at its index).
	var post: MeshInstance3D
	var post_middle: Vector3
	var at: Transform3D
	var is_down: bool = false

var is_broken: bool = false

var _pieces: Array[Piece] = []
var _planks: MultiMeshInstance3D
var _wire: MeshInstance3D
var _ground: Callable
var _clock: float = -INF


## `ground` returns the height of the ground (space of this node) at a point of it.
static func create(parent: Node3D, at: Transform3D, map: Node3D, ground: Callable) -> FenceBreak:
	var made: FenceBreak = FenceBreak.new()
	made.name = "FenceBreak"
	made._ground = ground
	parent.add_child(made)
	made.global_transform = at
	made._cut_out(map)
	return made


func _cut_out(map: Node3D) -> void:
	var fence: MeshInstance3D = map.find_child(FENCE, true, false) as MeshInstance3D
	var wire: MeshInstance3D = map.find_child(WIRE, true, false) as MeshInstance3D
	if fence == null:
		push_error("FenceBreak: the map has no %s" % FENCE)
		return
	var reach: AABB = AABB(Vector3(-HALF_LONG, -4.0, 2.0), Vector3(HALF_LONG * 2.0, 8.0, 10.0))
	var section: MeshInstance3D = MeshCut.take(fence, self, reach, "Posts")
	if wire != null:
		_wire = MeshCut.take(wire, self, reach, "Wire")
	if section == null:
		return
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 411
	var posts: Array[Vector3] = _split_posts(section, dice)
	section.queue_free()
	_board_up(posts, dice)
	_show(-INF)


## Each post is a mesh of its own; returns where their feet are, along the road.
func _split_posts(section: MeshInstance3D, dice: RandomNumberGenerator) -> Array[Vector3]:
	var to_here: Transform3D = global_transform.affine_inverse() * section.global_transform
	var along: Array[float] = []
	for surface: int in section.mesh.get_surface_count():
		for point: Vector3 in section.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			along.append((to_here * point).x)
	along.sort()
	var groups: Array[Vector2] = []
	for x: float in along:
		if groups.is_empty() or x - groups[-1].y > 1.0:
			groups.append(Vector2(x, x))
		else:
			groups[-1].y = x
	var feet: Array[Vector3] = []
	for index: int in groups.size():
		var box: AABB = AABB(Vector3(groups[index].x - 0.1, -4.0, 2.0), Vector3(groups[index].y - groups[index].x + 0.2, 8.0, 10.0))
		var post: MeshInstance3D = MeshCut.take(section, self, box, "Post%d" % index)
		if post == null:
			continue
		post.reparent(self)
		var bounds: AABB = post.transform * post.mesh.get_aabb()
		var piece: Piece = Piece.new()
		piece.post = post
		piece.post_middle = post.mesh.get_aabb().get_center()
		piece.home = Transform3D(post.transform.basis, bounds.get_center())
		piece.size = bounds.size
		_throw(piece, dice, 0.75)
		_pieces.append(piece)
		feet.append(Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z))
	return feet


## Old boards nailed across from post to post, two halves each: that is how they break.
func _board_up(posts: Array[Vector3], dice: RandomNumberGenerator) -> void:
	var first: int = _pieces.size()
	for index: int in posts.size() - 1:
		var from: Vector3 = posts[index]
		var to: Vector3 = posts[index + 1]
		for row: int in ROWS.size():
			if dice.randf() < 0.1:
				continue
			var tilt: float = dice.randf_range(-0.06, 0.06)
			var breaks_at: float = dice.randf_range(0.35, 0.65)
			var up: float = ROWS[row] + dice.randf_range(-0.05, 0.05)
			for half: int in 2:
				var a: float = 0.0 if half == 0 else breaks_at
				var b: float = breaks_at if half == 0 else 1.0
				var start: Vector3 = from.lerp(to, a) + Vector3.UP * (up + tilt * (a - 0.5))
				var end: Vector3 = from.lerp(to, b) + Vector3.UP * (up + tilt * (b - 0.5))
				var piece: Piece = Piece.new()
				var x: Vector3 = (end - start).normalized()
				var z: Vector3 = x.cross(Vector3.UP).normalized()
				piece.home = Transform3D(Basis(x, z.cross(x), z), (start + end) / 2.0 - Vector3(0.0, 0.0, 0.1))
				piece.size = Vector3(start.distance_to(end) * 1.01, PLANK_SIZE.y * dice.randf_range(0.8, 1.15), PLANK_SIZE.z)
				_throw(piece, dice, 1.0)
				_pieces.append(piece)
	_planks = MultiMeshInstance3D.new()
	_planks.name = "Planks"
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3.ONE
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_texture = PLANK
	paint.albedo_color = Color(0.78, 0.76, 0.74)
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	paint.uv1_scale = Vector3(3.0, 2.0, 1.0)
	paint.roughness = 1.0
	box.material = paint
	many.mesh = box
	many.instance_count = _pieces.size() - first
	_planks.multimesh = many
	_planks.custom_aabb = AABB(Vector3(-24.0, -8.0, -40.0), Vector3(48.0, 20.0, 52.0))
	_planks.set_meta(&"first", first)
	add_child(_planks)


func _throw(piece: Piece, dice: RandomNumberGenerator, share: float) -> void:
	# The middle of the hole goes first and farthest.
	var middle: float = 1.0 - clampf(absf(piece.home.origin.x) / HALF_LONG, 0.0, 1.0)
	piece.delay = (1.0 - middle) * 0.35 + dice.randf_range(0.0, 0.08)
	piece.velocity = Vector3(dice.randf_range(-3.0, 3.0), dice.randf_range(2.5, 7.5), -dice.randf_range(4.0, 9.0) - 6.0 * middle) * share
	piece.spin = Vector3(dice.randf_range(-9.0, 9.0), dice.randf_range(-7.0, 7.0), dice.randf_range(-9.0, 9.0))
	piece.at = piece.home


## The clock of the swarm (seconds; 0: it gives way). A peer that comes later gets the end of it.
func advance(clock: float, delta: float) -> void:
	if _pieces.is_empty():
		return
	if clock < 0.0:
		_show(clock)
	elif clock <= FLIES_FOR + 0.5:
		if not is_broken:
			_give_way()
		_fly(clock, delta)
	elif not is_broken or _clock < FLIES_FOR:
		finish()
	_clock = clock


## Broken long ago (a checkpoint, a late joiner).
func finish() -> void:
	if _pieces.is_empty():
		return
	if not is_broken:
		_give_way()
	var step: float = 1.0 / 60.0
	for tick: int in int(FLIES_FOR / step):
		_fly(tick * step, step, false)
	_draw()
	_clock = INF


func restore() -> void:
	is_broken = false
	_clock = -INF
	for piece: Piece in _pieces:
		piece.at = piece.home
		piece.is_down = false
	if _wire != null:
		_wire.visible = true
	_show(-INF)


func _give_way() -> void:
	is_broken = true
	if _wire != null:
		_wire.visible = false


## Before it gives way: pushed from behind, harder and harder, each board against its nails.
func _show(clock: float) -> void:
	var push: float = clampf(1.0 + clock / GROANS, 0.0, 1.0) if is_finite(clock) else 0.0
	push *= push
	for index: int in _pieces.size():
		var piece: Piece = _pieces[index]
		var middle: float = 1.0 - clampf(absf(piece.home.origin.x) / HALF_LONG, 0.0, 1.0)
		var shiver: float = sin(clock * 61.0 + index * 1.9) * 0.05 + sin(clock * 37.0 + index * 0.7) * 0.04 if push > 0.0 else 0.0
		var high: float = 0.5 + 0.5 * clampf(piece.home.origin.y + 1.0, 0.0, 1.0)
		var out: float = (BULGE * smoothstep(0.0, 0.7, middle) * high + shiver) * push
		piece.at = Transform3D(piece.home.basis * Basis(Vector3.RIGHT, -out * 0.5), piece.home.origin + Vector3(0.0, 0.0, -out))
	_draw()


func _fly(clock: float, delta: float, draws: bool = true) -> void:
	for piece: Piece in _pieces:
		if piece.is_down or clock < piece.delay:
			continue
		var velocity: Vector3 = piece.velocity
		velocity.y -= GRAVITY * delta
		velocity *= 1.0 - 0.25 * delta
		piece.at.origin += velocity * delta
		if piece.spin.length_squared() > 0.0001:
			piece.at.basis = Basis(piece.spin.normalized(), piece.spin.length() * delta) * piece.at.basis
		var floor_at: float = float(_ground.call(piece.at.origin)) + piece.size.z * 0.5
		var lowest: float = _half_height(piece)
		if piece.at.origin.y - lowest <= floor_at and velocity.y < 0.0:
			piece.at.origin.y = floor_at + lowest
			if velocity.length() < 1.6:
				_lie_down(piece, floor_at)
			velocity = Vector3(velocity.x * 0.6, -velocity.y * 0.28, velocity.z * 0.6)
			piece.spin *= 0.45
			# It falls over onto its flat side.
			piece.at.basis = piece.at.basis.orthonormalized().slerp(_flat(piece), 0.35)
		piece.velocity = velocity
	if draws:
		_draw()


## How far its lowest corner is under its middle as it is turned now.
static func _half_height(piece: Piece) -> float:
	var b: Basis = piece.at.basis.orthonormalized()
	return absf(b.x.y) * piece.size.x * 0.5 + absf(b.y.y) * piece.size.y * 0.5 + absf(b.z.y) * piece.size.z * 0.5


## Turned the same way round, but on its flat side.
static func _flat(piece: Piece) -> Basis:
	var x: Vector3 = piece.at.basis.x if piece.size.x >= piece.size.y else piece.at.basis.y
	var level: Vector3 = Vector3(x.x, 0.0, x.z)
	level = level.normalized() if level.length() > 0.05 else Vector3.RIGHT
	if piece.size.x >= piece.size.y:
		return Basis(level, Vector3.UP.cross(level), Vector3.UP).orthonormalized()
	return Basis(level.cross(Vector3.UP), level, Vector3.UP).orthonormalized()


func _lie_down(piece: Piece, floor_at: float) -> void:
	piece.is_down = true
	piece.at.basis = _flat(piece)
	piece.at.origin.y = floor_at + _half_height(piece)


func _draw() -> void:
	var first: int = int(_planks.get_meta(&"first")) if _planks != null else _pieces.size()
	for index: int in _pieces.size():
		var piece: Piece = _pieces[index]
		if piece.post != null:
			piece.post.transform = Transform3D(piece.at.basis, piece.at.origin - piece.at.basis * piece.post_middle)
		elif _planks != null:
			_planks.multimesh.set_instance_transform(index - first, Transform3D(piece.at.basis.orthonormalized().scaled_local(piece.size), piece.at.origin))
