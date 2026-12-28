class_name FarmFence
extends Node3D
## The farm can be entered two ways only (the owner, 2026-12-22): through the main gate, which stands chained until the
## pickup rams it, and through a low gap in the wrought iron of the south fence, where the team comes out of the corn
## and crawls in crouched, one at a time. The artist's fence is closed everywhere else. A bike does not fit: riders get
## off in front of it and leave it there.
##
## The host also tells who is still outside the fence: `outside()`, `crawled_in`, `waiting_started` (docs/MAP_EDGES.md).

## Host: this player has got into the yard (through the gap, or any way).
signal crawled_in(player: Player)
## Host: the team stands at the gap (the level began, or began again, with somebody outside the fence). Whoever is
## still outside when the wait is over is the corn's: that rule and its 60 s are the monsters' (docs/MAP_EDGES.md).
signal waiting_started
## Host: after waiting_started, the last living player outside has got in.
signal everyone_in

## The gap: x, z of its middle (the artist's `marker_fence_crawl_out` and `_in` lie on either side of it).
const GAP_AT: Vector2 = Vector2(76.0, 0.0)
const GAP_WIDTH: float = 1.2
## The artist's invisible wall over the gap begins at 1.10 m, exactly the height of a crouched body, and so stopped it;
## the bent bars one sees hang from 1.16 m. The wall is raised to them. Standing (1.75 m) nobody gets through.
const LINTEL_WAS: float = 1.1
const GAP_HEIGHT: float = 1.18
const WALL: String = "env_farm_fence"
## Before the gap, where the team stands when it gets off the bikes and where a restart at the fence puts it.
const WAIT_OUT: float = 6.5
const GAP_LIGHT: float = 5.0
## Riders get off this far in front of the fence.
const DISMOUNT_OUT: float = 6.0
## Whoever is this near to the gap has come to the fence (FarmGapRule counts from then).
const NEAR_GAP: float = 14.0
## The yard inside the fence (x, z; the fence runs round it on these lines).
const YARD: Rect2 = Rect2(0.0, -110.0, 140.0, 110.0)

static var current: FarmFence

var _inside: Dictionary[int, bool] = {}
var _started: bool = false
## Host: between waiting_started and everyone_in.
var is_waiting: bool = false


## Inside the fence.
static func is_inside(point: Vector3) -> bool:
	return YARD.has_point(Vector2(point.x, point.z))


## Where the team waits in front of the gap (ground height is the level's business).
static func wait_spot() -> Vector3:
	return Vector3(GAP_AT.x, 0.0, GAP_AT.y + WAIT_OUT)


## Just inside the gap.
static func inside_spot() -> Vector3:
	return Vector3(GAP_AT.x, 0.0, GAP_AT.y - 1.5)


## True when `point` is at the gap already, not still in the corn on the way to it.
static func is_near_gap(point: Vector3) -> bool:
	return Vector2(point.x, point.z).distance_to(GAP_AT) <= NEAR_GAP


static func create(level: Node3D, farm: Node3D) -> FarmFence:
	var fence: FarmFence = FarmFence.new()
	fence.name = "FarmFence"
	farm.add_child(fence)
	_raise_the_lintel(farm)
	fence._build_dismount(level)
	fence._light_the_gap()
	FenceSnag.create(fence)
	return fence


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


## Host: the living players outside the fence.
func outside() -> Array[Player]:
	var found: Array[Player] = []
	for player: Player in _players():
		if not player.is_dead and not is_inside(player.global_position):
			found.append(player)
	return found


func _physics_process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	var team: Array[Player] = _players()
	if team.is_empty():
		return
	if not _started:
		_started = true
		is_waiting = not outside().is_empty()
		if is_waiting:
			waiting_started.emit()
	for player: Player in team:
		var peer: int = player.get_multiplayer_authority()
		var now_in: bool = is_inside(player.global_position)
		if now_in and not _inside.get(peer, now_in):
			crawled_in.emit(player)
		_inside[peer] = now_in
	if is_waiting and outside().is_empty():
		is_waiting = false
		everyone_in.emit()


func _players() -> Array[Player]:
	var found: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.multiplayer == multiplayer and player.is_inside_tree():
			found.append(player)
	return found


# ---- the fence ---------------------------------------------------------------------------------------

static func _raise_the_lintel(farm: Node3D) -> void:
	var wall: Node = farm.find_child(WALL, true, false)
	var shapes: Array[Node] = [] if wall == null else wall.find_children("*", "CollisionShape3D", true, false)
	var moved: int = 0
	for node: Node in shapes:
		var shape: ConcavePolygonShape3D = (node as CollisionShape3D).shape as ConcavePolygonShape3D
		if shape == null:
			continue
		var faces: PackedVector3Array = shape.get_faces()
		for index: int in faces.size():
			var is_over_the_gap: bool = absf(faces[index].x - GAP_AT.x) <= GAP_WIDTH and absf(faces[index].z - GAP_AT.y) <= 0.2
			if is_over_the_gap and absf(faces[index].y - LINTEL_WAS) < 0.01:
				faces[index].y = GAP_HEIGHT
				moved += 1
		var raised: ConcavePolygonShape3D = shape.duplicate() as ConcavePolygonShape3D
		raised.set_faces(faces)
		(node as CollisionShape3D).shape = raised
	if moved == 0:
		push_error("FarmFence: no wall over the gap in '%s'" % WALL)


## The tall lamp over the gap glows, but its light does not reach the ground: this is where it falls.
func _light_the_gap() -> void:
	var light: SpotLight3D = SpotLight3D.new()
	light.name = "GapLight"
	light.light_color = Color(1.0, 0.68, 0.36)
	light.light_energy = GAP_LIGHT
	light.spot_range = 9.0
	light.spot_angle = 34.0
	light.spot_attenuation = 0.8
	add_child(light)
	light.position = Vector3(GAP_AT.x + 0.8, 5.2, GAP_AT.y + 3.2)
	light.look_at_from_position(light.position, Vector3(GAP_AT.x, 0.3, GAP_AT.y + 0.2))


## Riders get off before the fence; the bikes stay there.
func _build_dismount(level: Node3D) -> void:
	var zone: WalkBikeZone = WalkBikeZone.new()
	zone.name = "GapWalkBikes"
	zone.leaves_bikes = true
	zone.box = AABB(Vector3(GAP_AT.x - 9.0, -2.0, GAP_AT.y - 1.0), Vector3(18.0, 6.0, 1.0 + DISMOUNT_OUT))
	level.add_child(zone)
