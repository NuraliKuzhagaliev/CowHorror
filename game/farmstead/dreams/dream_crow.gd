class_name DreamCrow
extends Node3D
## A scarecrow of the dream in the corn whose head turns on its post: a pale face of sackcloth in a dark hood, so that one sees
## from afar whether it looks at one, past one or away. It looks to -Z. Its mouth can tear open, and it can be gone from its
## post (`undress`).

const NECK: Vector3 = Vector3(0.03, 1.86, 0.0)
## The middle of the face over the neck.
const FACE_UP: float = 0.21
## How many times higher the mouth is when it is torn open.
const TORN: float = 5.5

## 0 sewn shut, 1 torn open.
var gape: float = 0.0:
	set(value):
		gape = value
		_mouth.scale.y = lerpf(1.0, TORN, value)

var _head: Node3D
var _mouth: Node3D
var _coat: Node3D


func _init() -> void:
	name = "Crow"
	var materials: Dictionary[StringName, Material] = DreamKit.materials()
	var post: DreamBuilder = DreamBuilder.new()
	DreamScenery.crow_post(post, Vector3.ZERO)
	post.commit(self, materials)
	_coat = _part(self, Vector3.ZERO)
	var coat: DreamBuilder = DreamBuilder.new()
	DreamScenery.crow_coat(coat, Vector3.ZERO)
	coat.commit(_coat, materials)
	_head = _part(self, NECK)
	var head: DreamBuilder = DreamBuilder.new()
	DreamScenery.crow_head(head, Vector3.ZERO)
	head.commit(_head, materials)
	_mouth = _part(_head, DreamScenery.CROW_MOUTH)
	var mouth: DreamBuilder = DreamBuilder.new()
	DreamScenery.crow_mouth(mouth, Vector3.ZERO)
	mouth.commit(_mouth, materials)


static func _part(parent: Node3D, at: Vector3) -> Node3D:
	var part: Node3D = Node3D.new()
	part.position = at
	parent.add_child(part)
	return part


## Turns the head to a way (in the space of whatever it stands in, level), all of it or a `share`.
func look(way: Vector3, share: float = 1.0) -> void:
	if Vector2(way.x, way.z).length() > 0.01:
		_head.rotation.y = lerp_angle(_head.rotation.y, wrapf(atan2(-way.x, -way.z) - rotation.y, -PI, PI), clampf(share, 0.0, 1.0))


## The head hangs to one side (radians), and nods.
func tilt_head(aside: float, down: float = 0.0) -> void:
	_head.rotation = Vector3(down, _head.rotation.y, aside)


## Where its face looks to, level, in the space of whatever it stands in.
func looks_to() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, rotation.y + _head.rotation.y)


## The middle of its face, in the world.
func face() -> Vector3:
	return _head.to_global(Vector3(0.0, FACE_UP, -0.2))


func head() -> Node3D:
	return _head


## Only the post and the crossbar are left.
func undress(is_gone: bool = true) -> void:
	_coat.visible = not is_gone
	# Not the light that falls on it.
	for part: Node in _head.find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).visible = not is_gone
