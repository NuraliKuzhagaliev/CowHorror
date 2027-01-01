class_name BloodMarks
extends Node3D
## The old blood of a place: where somebody was dragged, held on and slid down. A level asks for its table
## (`BloodPlaces`); every peer lays the same marks by itself, they are only looked at. A mark is a place in the air and the
## way one looks from it: it lies on the first solid thing met there, so it never floats, whatever the walls are.

enum Kind { POOL, SPATTER, DRAG, HAND, SLIDE, DRIPS }

const PICTURES: Dictionary[Kind, Texture2D] = {
	Kind.POOL: preload("res://assets/blood/pool.png"), Kind.SPATTER: preload("res://assets/blood/spatter.png"),
	Kind.DRAG: preload("res://assets/blood/drag.png"), Kind.HAND: preload("res://assets/blood/hand.png"),
	Kind.SLIDE: preload("res://assets/blood/slide.png"), Kind.DRIPS: preload("res://assets/blood/drips.png"),
}
## How wide each is as it is drawn (metres); how high follows from the picture.
const WIDTHS: Dictionary[Kind, float] = {
	Kind.POOL: 1.3, Kind.SPATTER: 1.2, Kind.DRAG: 0.62, Kind.HAND: 0.31, Kind.SLIDE: 0.31, Kind.DRIPS: 0.55,
}
const REACH: float = 7.0
## How deep a mark goes into what it lies on, and how far it is seen.
const DEPTH: float = 0.4
const SEEN_TO: float = 17.0
const FADES: float = 5.0
const WORLD: int = 1
## One length of a trail; they lie over each other a little.
const TRAIL_STEP: float = 2.2


class Mark:
	extends RefCounted
	var kind: Kind
	var from: Vector3
	var toward: Vector3
	## Where the top of the picture points, along the surface.
	var up: Vector3
	var size: float
	var is_mirrored: bool

	func _init(of_kind: Kind, at: Vector3, way: Vector3, top: Vector3, scale_of: float = 1.0, mirrored: bool = false) -> void:
		kind = of_kind
		from = at
		toward = way
		up = top
		size = scale_of
		is_mirrored = mirrored


## On the floor under `at`, its top turned to `heading` (degrees, 0 is -Z).
static func on_floor(kind: Kind, at: Vector3, heading: float = 0.0, size: float = 1.0) -> Mark:
	return Mark.new(kind, at, Vector3.DOWN, Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(heading)), size)


## On the wall one looks at from `at` when facing `heading`; `lean` turns the picture (degrees).
static func on_wall(kind: Kind, at: Vector3, heading: float, size: float = 1.0, lean: float = 0.0, mirrored: bool = false) -> Mark:
	var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(heading))
	return Mark.new(kind, at, way, Vector3.UP.rotated(way, deg_to_rad(lean)), size, mirrored)


static func on_ceiling(kind: Kind, at: Vector3, heading: float = 0.0, size: float = 1.0) -> Mark:
	return Mark.new(kind, at, Vector3.UP, Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(heading)), size)


## Somebody was pulled from the first of these points to the last.
static func trail(points: Array[Vector3]) -> Array[Mark]:
	var made: Array[Mark] = []
	for index: int in points.size() - 1:
		var way: Vector3 = points[index + 1] - points[index]
		var flat: Vector3 = Vector3(way.x, 0.0, way.z)
		var count: int = maxi(roundi(flat.length() / TRAIL_STEP), 1)
		for step: int in count:
			made.append(Mark.new(Kind.DRAG, points[index] + way * ((step + 0.5) / count), Vector3.DOWN, flat.normalized(), 1.0, step % 2 == 1))
	return made


static func create(level: Node3D, marks: Array[Mark]) -> BloodMarks:
	var made: BloodMarks = BloodMarks.new()
	made.name = "BloodMarks"
	level.add_child(made)
	made._lay(marks)
	return made


## The walls are there for a question only after a step of the physics.
func _lay(marks: Array[Mark]) -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	for index: int in marks.size():
		var decal: Decal = _decal(marks[index])
		if decal == null:
			push_warning("Blood mark %d of %s finds nothing to lie on" % [index, get_parent().name])
		else:
			decal.name = "Mark%d" % index
			add_child(decal)


func _decal(mark: Mark) -> Decal:
	var start: Vector3 = (get_parent() as Node3D).to_global(mark.from)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(start, start + mark.toward * REACH, WORLD)
	query.hit_from_inside = false
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	# On a door or anything else that moves it would stay in the air.
	if hit.is_empty() or hit["collider"] is AnimatableBody3D or not hit["collider"] is StaticBody3D:
		return null
	var out: Vector3 = (hit["normal"] as Vector3).normalized()
	var down: Vector3 = -(mark.up - out * mark.up.dot(out)).normalized()
	var decal: Decal = Decal.new()
	var picture: Texture2D = PICTURES[mark.kind]
	var wide: float = WIDTHS[mark.kind] * mark.size
	decal.texture_albedo = picture
	decal.size = Vector3(wide, DEPTH, wide * picture.get_height() / picture.get_width())
	decal.cull_mask = WORLD
	decal.upper_fade = 0.1
	decal.lower_fade = 0.1
	# Not round the corner onto what stands at right angles to it.
	decal.normal_fade = 0.5
	decal.distance_fade_enabled = true
	decal.distance_fade_begin = SEEN_TO
	decal.distance_fade_length = FADES
	var side: Vector3 = out.cross(down)
	decal.transform = Transform3D(Basis(side, out, down), to_local(hit["position"]))
	if mark.is_mirrored:
		# A left hand, and trails that are not all the same: half a turn of a trail, a mirrored hand.
		decal.size.x = wide * 0.92
		if mark.kind == Kind.DRAG:
			decal.transform.basis = Basis(-side, out, -down)
	return decal
