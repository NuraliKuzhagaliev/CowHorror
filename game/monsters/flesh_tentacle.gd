class_name FleshTentacle
extends Node3D
## One very long flesh leg of the cow, coming out of somewhere she is not seen. It is her own leg: the pieces are cut out
## of the spider model (`zorka_spider_legs_s3`, the front left one), straightened, and the middle piece is repeated until
## the limb is as long as it has to be. Same triangles, same texture, same claw, only longer.
##
## The limb is skinned to a row of bones along its length. The owner gives its centre line as points in the world, from
## the root to the tip (`lay`); what does not fit between them stays hidden below the root. Cosmetic: every peer lays its
## own from the same numbers.

const LEGS_MESH: String = "zorka_spider_legs_s3"
const PIECES: Array[String] = ["spider_leg_1_upper.L", "spider_leg_1_mid.L", "spider_leg_1_claw.L"]
## The length of the claw piece from its joint to its tip (metres, measured on the model).
const CLAW_LENGTH: float = 1.086
## Metres between two bones.
const STEP: float = 0.2
## Every next copy of the middle piece is turned about the limb, so the copies do not read as copies.
const TURN_PER_PIECE: float = 2.4
## How much thicker the root is than the cow's own leg; the last metres are exactly hers.
const ROOT_GIRTH: float = 2.4
const THIN_LENGTH: float = 4.0
## A swelling that runs along the limb: its size, its length (radians a metre) and its speed (radians a second).
const PULSE: float = 0.1
const PULSE_LENGTH: float = 1.6
const PULSE_SPEED: float = 5.0

## The whole limb, root to tip (metres).
var length: float = 0.0
## Seconds that drive the swelling (the scene's clock, the same on every peer).
var clock: float = 0.0
## How thick it is against the cow's own leg.
var girth: float = 1.0

## The flesh of a limb by the length that was asked for: every limb of that length wears the same.
static var _cut_to: Dictionary[float, Cut] = {}

var _skeleton: Skeleton3D
var _mesh: MeshInstance3D


## A limb as it was cut and sewn: how long it came out, its mesh, and what its bones carry.
class Cut:
	extends RefCounted
	var length: float
	var mesh: ArrayMesh
	var skin: Skin


## Cuts a limb of this length now, so that one is there at once when it is needed (a dozen milliseconds each otherwise).
static func prepare(wanted: float) -> void:
	if not _cut_to.has(wanted):
		_cut_to[wanted] = _cut_limb(wanted)


## A limb at least `wanted` metres long, not yet laid (hidden).
static func create(wanted: float) -> FleshTentacle:
	var made: FleshTentacle = FleshTentacle.new()
	made.name = "FleshTentacle"
	made.visible = false
	made._build(wanted)
	return made


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func bone_count() -> int:
	return _skeleton.get_bone_count()


## Where a bone is in the world (tests).
func bone_at(index: int) -> Vector3:
	return _skeleton.get_bone_pose_position(index)


## Lays the limb along `points` (world, root first, tip last). Everything that is longer than the line goes on past its
## first point, straight back along the way it came from.
func lay(points: PackedVector3Array) -> void:
	if points.size() < 2:
		return
	visible = true
	var count: int = _skeleton.get_bone_count()
	var places: PackedVector3Array = _walk_back(points, count)
	var box: AABB = AABB(places[count - 1], Vector3.ZERO)
	var across: Vector3 = Vector3.RIGHT
	for index: int in count:
		var before: Vector3 = places[maxi(index - 1, 0)]
		var after: Vector3 = places[mini(index + 1, count - 1)]
		var along: Vector3 = (after - before).normalized()
		# The same side stays up from bone to bone, so the skin never twists.
		across = (across - along * across.dot(along))
		if across.length() < 0.01:
			across = along.cross(Vector3.FORWARD)
		across = across.normalized()
		_skeleton.set_bone_pose_position(index, places[index])
		_skeleton.set_bone_pose_rotation(index, Basis(across, along, across.cross(along)).get_rotation_quaternion())
		var swell: float = girth * (1.0 + PULSE * sin(float(index) * STEP * PULSE_LENGTH - clock * PULSE_SPEED))
		_skeleton.set_bone_pose_scale(index, Vector3(swell, 1.0, swell))
		box = box.expand(places[index])
	_mesh.custom_aabb = box.grow(1.0)


## One place per bone: the last at the end of the line, the others `STEP` apart going back along it.
func _walk_back(points: PackedVector3Array, count: int) -> PackedVector3Array:
	var places: PackedVector3Array = []
	places.resize(count)
	var corner: int = points.size() - 1
	var at: Vector3 = points[corner]
	var left: float = fmod(length, STEP)
	for index: int in range(count - 1, -1, -1):
		while corner > 0 and at.distance_to(points[corner - 1]) < left:
			left -= at.distance_to(points[corner - 1])
			corner -= 1
			at = points[corner]
		var heading: Vector3 = (points[corner - 1] - at) if corner > 0 else (points[0] - points[1])
		at += heading.normalized() * left
		places[index] = at
		left = STEP
	return places


func _build(wanted: float) -> void:
	prepare(wanted)
	var cut: Cut = _cut_to[wanted]
	length = cut.length
	_skeleton = Skeleton3D.new()
	_skeleton.name = "Skeleton3D"
	add_child(_skeleton)
	for index: int in cut.skin.get_bind_count():
		_skeleton.add_bone("limb_%d" % index)
	_mesh = MeshInstance3D.new()
	_mesh.name = "Flesh"
	_mesh.mesh = cut.mesh
	_mesh.skin = cut.skin
	OwnPaint.give(_mesh, 0, _material())
	_skeleton.add_child(_mesh)
	_mesh.skeleton = NodePath("..")


static func _cut_limb(wanted: float) -> Cut:
	var pieces: Array[Dictionary] = _cut_pieces()
	var middle: float = float(pieces[1]["length"])
	var copies: int = maxi(ceili((wanted - float(pieces[0]["length"]) - CLAW_LENGTH) / middle), 1)
	var made: Cut = Cut.new()
	made.length = float(pieces[0]["length"]) + middle * copies + CLAW_LENGTH
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var uvs: PackedVector2Array = []
	_append(pieces[0], 0.0, 0.0, made.length, vertices, normals, uvs)
	var at: float = float(pieces[0]["length"])
	for copy: int in copies:
		_append(pieces[1], at, TURN_PER_PIECE * float(copy + 1), made.length, vertices, normals, uvs)
		at += middle
	# The claw is the part that bends round a leg: more corners, the same surface.
	_append(_split(_split(pieces[2])), at, 0.0, made.length, vertices, normals, uvs)
	made.skin = Skin.new()
	var bones: int = floori(made.length / STEP) + 1
	for index: int in bones:
		made.skin.add_bind(index, Transform3D(Basis.IDENTITY, Vector3(0.0, -float(index) * STEP, 0.0)))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var carried: Array = _weigh(vertices, bones)
	arrays[Mesh.ARRAY_BONES] = carried[0]
	arrays[Mesh.ARRAY_WEIGHTS] = carried[1]
	made.mesh = ArrayMesh.new()
	made.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


## The surface of the cow's own legs in her combat form (`ZorkaForm`), whole.
static func _material() -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = ZorkaForm.DECAY_PARTS_SHADER
	material.set_shader_parameter(&"use_texture", true)
	material.set_shader_parameter(&"alpha_cut", 0.5)
	material.set_shader_parameter(&"reveal", 1.0)
	material.set_shader_parameter(&"albedo_tex", load(ZorkaClips.TEXTURE_DIR + ZorkaClips.PARTS_TEXTURE))
	return material


## Each vertex is carried by the two bones it lies between.
static func _weigh(vertices: PackedVector3Array, bones: int) -> Array:
	var indexes: PackedInt32Array = []
	var weights: PackedFloat32Array = []
	for vertex: Vector3 in vertices:
		var place: float = clampf(vertex.y / STEP, 0.0, float(bones - 1))
		var low: int = floori(place)
		var high: int = mini(low + 1, bones - 1)
		indexes.append_array([low, high, 0, 0])
		weights.append_array([1.0 - (place - low), place - low, 0.0, 0.0])
	return [indexes, weights]


static func _append(piece: Dictionary, from: float, turn: float, whole: float, vertices: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array) -> void:
	var spin: Basis = Basis(Vector3.UP, turn)
	var corners: PackedVector3Array = piece["vertices"]
	var lit: PackedVector3Array = piece["normals"]
	for index: int in corners.size():
		var corner: Vector3 = spin * corners[index]
		var along: float = from + corner.y
		var thick: float = lerpf(ROOT_GIRTH, 1.0, clampf(along / maxf(whole - THIN_LENGTH, 0.1), 0.0, 1.0))
		vertices.append(Vector3(corner.x * thick, along, corner.z * thick))
		normals.append(spin * lit[index])
	uvs.append_array(piece["uvs"] as PackedVector2Array)


## The three pieces of the cow's leg as plain triangles, each straightened onto +Y with its joint at the origin.
static func _cut_pieces() -> Array[Dictionary]:
	var model: Node3D = (load(ZorkaClips.MODEL_DIR + ZorkaClips.MODEL_FILES[ZorkaClips.Kind.SPIDER]) as PackedScene).instantiate() as Node3D
	var skeleton: Skeleton3D = model.find_child("Skeleton3D", true, false) as Skeleton3D
	var legs: MeshInstance3D = model.find_child(LEGS_MESH, true, false) as MeshInstance3D
	var arrays: Array = legs.mesh.surface_get_arrays(0)
	var joints: PackedVector3Array = []
	var binds: PackedInt32Array = []
	for piece_name: String in PIECES:
		var bind: int = _bind_of(legs.skin, skeleton, piece_name)
		binds.append(bind)
		joints.append(legs.skin.get_bind_pose(bind).affine_inverse().origin)
	joints.append(_tip_of(arrays, binds[2], joints[2]))
	var out: Array[Dictionary] = []
	var across: Vector3 = Vector3.ZERO
	var heading: Vector3 = Vector3.ZERO
	for index: int in PIECES.size():
		var way: Vector3 = (joints[index + 1] - joints[index]).normalized()
		across = way.cross(Vector3.FORWARD).normalized() if index == 0 else Quaternion(heading, way) * across
		heading = way
		out.append(_cut(arrays, binds[index], joints[index], Basis(across, way, across.cross(way))))
		out[index]["length"] = joints[index].distance_to(joints[index + 1])
	model.free()
	return out


static func _bind_of(skin: Skin, skeleton: Skeleton3D, bone_name: String) -> int:
	for bind: int in skin.get_bind_count():
		if String(skin.get_bind_name(bind)) == bone_name or skin.get_bind_bone(bind) == skeleton.find_bone(bone_name):
			return bind
	return -1


## The farthest point of the claw from its joint.
static func _tip_of(arrays: Array, bind: int, joint: Vector3) -> Vector3:
	var best: Vector3 = joint
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for index: int in points.size():
		if _carrier(arrays, index) == bind and points[index].distance_to(joint) > best.distance_to(joint):
			best = points[index]
	return best


## The bind that carries most of a vertex (the art weighs every vertex to one bone).
static func _carrier(arrays: Array, vertex: int) -> int:
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var per: int = bones.size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var best: int = 0
	for slot: int in per:
		if weights[vertex * per + slot] > weights[vertex * per + best]:
			best = slot
	return bones[vertex * per + best]


static func _cut(arrays: Array, bind: int, joint: Vector3, frame: Basis) -> Dictionary:
	var to_piece: Basis = frame.inverse()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var lit: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var mapped: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var uvs: PackedVector2Array = []
	for index: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
		if _carrier(arrays, index) == bind:
			vertices.append(to_piece * (points[index] - joint))
			normals.append(to_piece * lit[index])
			uvs.append(mapped[index])
	return {"vertices": vertices, "normals": normals, "uvs": uvs}


## Every triangle cut into four.
static func _split(piece: Dictionary) -> Dictionary:
	var points: PackedVector3Array = piece["vertices"]
	var lit: PackedVector3Array = piece["normals"]
	var mapped: PackedVector2Array = piece["uvs"]
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var uvs: PackedVector2Array = []
	for corner: int in range(0, points.size(), 3):
		# 0 1 2 are the corners, 3 4 5 the middles of 01, 12, 20.
		var p: PackedVector3Array = points.slice(corner, corner + 3)
		var n: PackedVector3Array = lit.slice(corner, corner + 3)
		var t: PackedVector2Array = mapped.slice(corner, corner + 3)
		for side: int in 3:
			var next: int = (side + 1) % 3
			p.append((p[side] + p[next]) * 0.5)
			n.append((n[side] + n[next]).normalized())
			t.append((t[side] + t[next]) * 0.5)
		for pick: int in [0, 3, 5, 3, 1, 4, 5, 4, 2, 3, 4, 5]:
			vertices.append(p[pick])
			normals.append(n[pick])
			uvs.append(t[pick])
	return {"vertices": vertices, "normals": normals, "uvs": uvs}
