class_name HairStrands
extends RefCounted
## The rig has two bones for hair that reaches the waist, so it could only fold once, like two planks on a hinge. This
## hangs a finer chain into the skeleton: two bones one after the other down the nape, then three strands side by side of
## three bones each. The hair of the mesh is weighted to them by where it lies. At rest nothing moves by a hair: the new
## bones only take over what the two old ones carried. The mesh is made once and kept.

## The rig's own hair bones, from the head down.
const OLD: Array[StringName] = [&"hair_01", &"hair_02"]
## Rows in one piece at the nape; below them each strand has its own bones.
const TRUNK: int = 2
const STRANDS: int = 3
## How far the outer strands lie from the middle one (m, in the rest pose).
const APART: float = 0.11
## The joints between the root and hair_02, and from hair_02 to the ends, as shares of these lengths.
const NAPE_SHARE: float = 0.5
const LOWER_SHARES: Array[float] = [0.0, 0.34, 0.68]
## From hair_02 to the ends of the hair (m).
const LOWER_LENGTH: float = 0.40
const INFLUENCES: int = 4


## One bone of the chain.
class Joint:
	var bone: int = -1
	## The joint it hangs from (an index of the list), -1 for the root.
	var above: int = -1
	var row: int = 0
	## -1, 0 or 1: the left, the middle and the right strand; 0 at the nape.
	var side: int = 0
	## Where it is and which way it goes at rest (skeleton space), and how long it is.
	var origin: Vector3 = Vector3.ZERO
	var along: Vector3 = Vector3.DOWN
	var length: float = 0.0


static var _meshes: Dictionary[Mesh, ArrayMesh] = {}
static var _skins: Dictionary[Skin, Skin] = {}


## Builds the chain into a skeleton with long hair and hangs its hair on it; the joints, each after the one it hangs from.
static func grow(skeleton: Skeleton3D) -> Array[Joint]:
	var joints: Array[Joint] = _joints(skeleton)
	for joint: Joint in joints:
		if joint.above >= 0:
			joint.bone = _add_bone(skeleton, joint, joints[joint.above])
	for node: Node in skeleton.find_children("*", "MeshInstance3D", true, false):
		_hang(node as MeshInstance3D, skeleton, joints)
	return joints


## The middle line of the hair at rest, from the root to the ends (skeleton space).
static func line(skeleton: Skeleton3D) -> PackedVector3Array:
	var root: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone(OLD[0])).origin
	var lower: Transform3D = skeleton.get_bone_global_rest(skeleton.find_bone(OLD[1]))
	var out: PackedVector3Array = [root, root.lerp(lower.origin, NAPE_SHARE)]
	for share: float in LOWER_SHARES:
		out.append(lower.origin + lower.basis.y.normalized() * LOWER_LENGTH * share)
	out.append(lower.origin + lower.basis.y.normalized() * LOWER_LENGTH)
	return out


static func _joints(skeleton: Skeleton3D) -> Array[Joint]:
	var middle: PackedVector3Array = line(skeleton)
	var out: Array[Joint] = []
	for row: int in middle.size() - 1:
		for side: int in ([0] if row < TRUNK else [-1, 0, 1]) as Array[int]:
			var joint: Joint = Joint.new()
			joint.row = row
			joint.side = side
			joint.origin = middle[row] + Vector3.RIGHT * APART * side
			joint.along = (middle[row + 1] - middle[row]).normalized()
			joint.length = middle[row].distance_to(middle[row + 1])
			joint.above = -1 if row == 0 else _index(row - 1, side)
			out.append(joint)
	out[0].bone = skeleton.find_bone(OLD[0])
	return out


## Where the joint of a row and a side stands in the list.
static func _index(row: int, side: int) -> int:
	return row if row < TRUNK else TRUNK + (row - TRUNK) * STRANDS + side + 1


static func _add_bone(skeleton: Skeleton3D, joint: Joint, above: Joint) -> int:
	var bone: int = skeleton.add_bone("hair_strand_%d_%d" % [joint.row, joint.side + 1])
	skeleton.set_bone_parent(bone, above.bone)
	skeleton.set_bone_rest(bone, skeleton.get_bone_global_rest(above.bone).affine_inverse() * Transform3D(Basis.IDENTITY, joint.origin))
	skeleton.reset_bone_pose(bone)
	return bone


static func _hang(part: MeshInstance3D, skeleton: Skeleton3D, joints: Array[Joint]) -> void:
	var full: ArrayMesh = part.mesh as ArrayMesh
	if full == null or part.skin == null:
		return
	var old: Array[int] = [_bind_of(part.skin, skeleton, OLD[0]), _bind_of(part.skin, skeleton, OLD[1])]
	if old[0] < 0 or old[1] < 0:
		return
	# From the mesh to the skeleton at rest.
	var placed: Transform3D = skeleton.get_bone_global_rest(joints[0].bone) * part.skin.get_bind_pose(old[0])
	if not _meshes.has(full):
		_meshes[full] = _reweighted(full, old, part.skin.get_bind_count(), placed, joints)
	if not _skins.has(part.skin):
		_skins[part.skin] = _with_strands(part.skin, skeleton, placed, joints)
	part.mesh = _meshes[full]
	part.skin = _skins[part.skin]


static func _bind_of(skin: Skin, skeleton: Skeleton3D, bone: StringName) -> int:
	for bind: int in skin.get_bind_count():
		var named: StringName = skin.get_bind_name(bind)
		if named == bone or (named == &"" and skin.get_bind_bone(bind) == skeleton.find_bone(bone)):
			return bind
	return -1


static func _with_strands(skin: Skin, skeleton: Skeleton3D, placed: Transform3D, joints: Array[Joint]) -> Skin:
	var out: Skin = skin.duplicate() as Skin
	for joint: Joint in joints.slice(1):
		out.add_named_bind(skeleton.get_bone_name(joint.bone), Transform3D(Basis.IDENTITY, joint.origin).affine_inverse() * placed)
	return out


## The same mesh with the weights of the two old bones shared out among the chain. `first` is the first new bind.
static func _reweighted(full: ArrayMesh, old: Array[int], first: int, placed: Transform3D, joints: Array[Joint]) -> ArrayMesh:
	var out: ArrayMesh = ArrayMesh.new()
	for surface: int in full.get_surface_count():
		var arrays: Array = full.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var each: int = floori(float(bones.size()) / maxi(points.size(), 1))
		for index: int in points.size():
			var shares: Dictionary[int, float] = {}
			var hair: float = 0.0
			for slot: int in range(index * each, (index + 1) * each):
				if bones[slot] in old:
					hair += weights[slot]
				elif weights[slot] > 0.0:
					shares[bones[slot]] = weights[slot]
			if hair <= 0.0:
				continue
			var lies: Dictionary[int, float] = shared_out(placed * points[index], joints)
			for joint: int in lies:
				shares[old[0] if joint == 0 else first + joint - 1] = lies[joint] * hair
			_write(shares, bones, weights, index * each, each)
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		var flags: int = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if each == 8 else 0
		out.add_surface_from_arrays(full.surface_get_primitive_type(surface), arrays, [], {}, flags)
		out.surface_set_material(surface, full.surface_get_material(surface))
		out.surface_set_name(surface, full.surface_get_name(surface))
	return out


## The strongest influences of a vertex, their sum made one.
static func _write(shares: Dictionary[int, float], bones: PackedInt32Array, weights: PackedFloat32Array, at: int, each: int) -> void:
	var order: Array[int] = shares.keys()
	order.sort_custom(func(a: int, b: int) -> bool: return shares[a] > shares[b])
	order.resize(mini(order.size(), mini(each, INFLUENCES)))
	var sum: float = 0.0
	for bind: int in order:
		sum += shares[bind]
	for slot: int in each:
		bones[at + slot] = order[slot] if slot < order.size() else 0
		weights[at + slot] = shares[order[slot]] / sum if slot < order.size() else 0.0


## Which joints carry a point of the hair (skeleton space, rest pose), and how much each: it goes over smoothly from the
## middle of one bone to the middle of the next, and from one strand to its neighbour.
static func shared_out(point: Vector3, joints: Array[Joint]) -> Dictionary[int, float]:
	var rows: int = joints[-1].row + 1
	var row: float = rows - 1.0
	for index: int in rows:
		var joint: Joint = joints[_index(index, 0)]
		var down: float = (point - joint.origin).dot(joint.along) / joint.length
		if down < 1.0 or index == rows - 1:
			row = clampf(index + down - 0.5, 0.0, rows - 1.0)
			break
	var side: float = clampf(point.x / APART, -1.0, 1.0)
	var out: Dictionary[int, float] = {}
	for near_row: int in [floori(row), ceili(row)] as Array[int]:
		var by_row: float = 1.0 - absf(row - near_row)
		for near_side: int in [floori(side), ceili(side)] as Array[int]:
			var joint: int = _index(near_row, near_side) if near_row >= TRUNK else near_row
			var by_side: float = 1.0 - absf(side - near_side)
			if floori(side) == ceili(side):
				by_side = 0.5
			out[joint] = out.get(joint, 0.0) + by_row * by_side * (0.5 if floori(row) == ceili(row) else 1.0)
	return out
