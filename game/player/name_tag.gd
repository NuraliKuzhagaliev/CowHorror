class_name NameTag
extends Label3D
## The name over a friend's head. Two who stand close to each other, or one behind the other, have their names one above the
## other on this screen: the nearer one's stays where it is, the next goes up until both can be read.

const GROUP: StringName = &"name_tags"
## Between two names, in shares of a line's height.
const GAP: float = 0.12
## The letters fill so much of the line.
const LETTERS: float = 0.8
## They glide apart and together again so quickly.
const FOLLOW: float = 9.0

## One name as the eye has it: its middle and half its size, as slopes from the middle of the picture (x right, y up).
class Seen:
	var middle: Vector2
	var half: Vector2

	func _init(at: Vector2, size: Vector2) -> void:
		middle = at
		half = size


func _ready() -> void:
	add_to_group(GROUP)
	# After the camera and the bodies have moved.
	process_priority = 70


func _process(delta: float) -> void:
	var eye: Camera3D = get_viewport().get_camera_3d()
	if eye == null or not is_visible_in_tree():
		return
	var tags: Array[NameTag] = []
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var tag: NameTag = node as NameTag
		if tag.is_visible_in_tree() and tag.get_viewport() == get_viewport() and _depth(eye, tag) > 0.3:
			tags.append(tag)
	if not tags.has(self):
		return
	tags.sort_custom(func(a: NameTag, b: NameTag) -> bool: return _depth(eye, a) < _depth(eye, b))
	var seen: Array[Seen] = []
	for tag: NameTag in tags:
		seen.append(tag._seen_from(eye))
	var mine: int = tags.find(self)
	var goal: float = lifts(seen)[mine] * _depth(eye, self) / pixel_size
	offset.y = lerpf(offset.y, goal, 1.0 - exp(-FOLLOW * delta))


## How far up each of them goes (in the same slopes), the nearest first.
static func lifts(seen: Array[Seen]) -> PackedFloat32Array:
	var out: PackedFloat32Array = []
	var placed: Array[Seen] = []
	for one: Seen in seen:
		var at: Vector2 = one.middle
		# From below up: whoever is in the way pushes it over them.
		var below: Array[Seen] = placed.duplicate()
		below.sort_custom(func(a: Seen, b: Seen) -> bool: return a.middle.y < b.middle.y)
		for other: Seen in below:
			var room: float = (one.half.y + other.half.y) * (1.0 + GAP)
			if absf(at.x - other.middle.x) < one.half.x + other.half.x and absf(at.y - other.middle.y) < room - 0.0001:
				at.y = other.middle.y + room
		placed.append(Seen.new(at, one.half))
		out.append(at.y - one.middle.y)
	return out


func _seen_from(eye: Camera3D) -> Seen:
	var at: Vector3 = eye.global_transform.affine_inverse() * global_position
	var deep: float = maxf(-at.z, 0.01)
	var size: Vector2 = Vector2(get_aabb().size.x, font_size * pixel_size * LETTERS)
	return Seen.new(Vector2(at.x, at.y) / deep, size * 0.5 / deep)


static func _depth(eye: Camera3D, tag: NameTag) -> float:
	return -(eye.global_transform.affine_inverse() * tag.global_position).z
