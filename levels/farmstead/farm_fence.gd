class_name FarmFence
extends Node3D
## The farm can be entered two ways only (the owner, 2026-12-22): through the gate, which the pickup rams at the end, and
## through a low gap under the fence, where the team comes out of the corn and crawls in on all fours (crouched). The
## artist's fence has eight fallen sections and a hole; the farmer has nailed sheets of roofing iron over them, and over
## the hole down to the gap. A bike does not fit: walking one, nobody can crouch, and riders get off in front of it.
##
## The host also tells who is still outside the fence: `outside()`, `crawled_in`, `waiting_started` (docs/MAP_EDGES.md).

## Host: this player has got into the yard (through the gap, or any way).
signal crawled_in(player: Player)
## Host: the team stands at the gap (the level began, or began again, with somebody outside the fence). Whoever is
## still outside when the wait is over is the corn's: that rule and its 60 s are the monsters' (docs/MAP_EDGES.md).
signal waiting_started
## Host: after waiting_started, the last living player outside has got in.
signal everyone_in

## The gap (x, z of its middle on the south side of the fence; the artist's `marker_farm_fence_hole` is at x 76). The one
## place to change when the owner's map comes.
const GAP_AT: Vector2 = Vector2(76.0, 0.0)
## Wide enough for one body, as high as a crouched body and a hand more, not a standing one (Stance: 1.10 and 1.75 m).
const GAP_WIDTH: float = 1.0
const GAP_HEIGHT: float = 1.25
## The team stands this far out from the gap, in the corn.
const WAIT_OUT: float = 6.5
## Riders get off this far in front of the fence.
const DISMOUNT_OUT: float = 3.0
## The yard inside the fence (x, z; the fence runs round it on these lines).
const YARD: Rect2 = Rect2(0.0, -110.0, 140.0, 110.0)
## The holes of the artist's fence (from a probe across its lines every 0.25 m): side, from, to (along the side).
## South and north run along X, west and east along Z.
const HOLES: Array[Vector3] = [
	Vector3(0, 20.0, 23.5), Vector3(0, 74.5, 77.75), Vector3(0, 114.0, 117.75),
	Vector3(1, 30.75, 34.75), Vector3(1, 99.0, 103.25),
	Vector3(2, -91.0, -87.5), Vector3(2, -43.75, -39.75),
	Vector3(3, -98.0, -94.5), Vector3(3, -23.5, -19.75),
]
## Where each side runs (z for south and north, x for west and east) and which way is out.
const SIDES: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(-110.0, -1.0), Vector2(0.0, -1.0), Vector2(140.0, 1.0)]
## The sheets are nailed to the outside of the posts.
const ON_POSTS: float = 0.15
const SHEET_HEIGHT: float = 2.3
const SHEET_THICK: float = 0.06
## Over the sheets nobody climbs either: as high as the artist's walls over the fence.
const WALL_HEIGHT: float = 4.0
## The sheet over the gap is torn loose at the bottom and bent out, as if somebody had lifted it to get through.
const FLAP_TILT: float = deg_to_rad(28.0)
const FLAP_DROP: float = 0.35
const SHEET_COLOUR: Color = Color(0.38, 0.36, 0.33)
## The sheets come from this piece of the model (corrugated iron).
const SHEET_MODEL: String = "farm_garage_gate_left"

static var current: FarmFence

var _sheet: Material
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


static func create(level: Node3D, farm: Node3D) -> FarmFence:
	var fence: FarmFence = FarmFence.new()
	fence.name = "FarmFence"
	var model: MeshInstance3D = farm.find_child(SHEET_MODEL, true, false) as MeshInstance3D
	fence._sheet = model.get_active_material(0) if model != null else null
	# A child of the farm, so that the farmer's navigation counts the sheets in.
	farm.add_child(fence)
	fence._close_the_holes()
	fence._build_dismount(level)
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

func _close_the_holes() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Sheets"
	add_child(body)
	for hole: Vector3 in HOLES:
		var side: Vector2 = SIDES[int(hole.x)]
		var from: float = hole.y - 0.3
		var to: float = hole.z + 0.3
		# GAP_AT must lie in one of the holes: the artist's own fence cannot be opened elsewhere.
		if int(hole.x) == 0 and GAP_AT.x > from and GAP_AT.x < to:
			# The gap stays open under the sheet that hangs over it.
			var left: float = GAP_AT.x - GAP_WIDTH * 0.5
			var right: float = GAP_AT.x + GAP_WIDTH * 0.5
			_sheet_along(body, int(hole.x), side, from, left, 0.0, SHEET_HEIGHT)
			_sheet_along(body, int(hole.x), side, right, to, 0.0, SHEET_HEIGHT)
			_sheet_along(body, int(hole.x), side, left, right, GAP_HEIGHT, SHEET_HEIGHT, FLAP_TILT)
		else:
			_sheet_along(body, int(hole.x), side, from, to, 0.0, SHEET_HEIGHT)


## One sheet across a side from `from` to `to` (along it), between two heights; its wall goes up to WALL_HEIGHT.
## `tilt` bends a sheet out at the bottom (the flap over the gap; south side only), round its top edge.
func _sheet_along(body: StaticBody3D, index: int, side: Vector2, from: float, to: float, low: float, high: float, tilt: float = 0.0) -> void:
	var along_x: bool = index < 2
	var middle: float = (from + to) * 0.5
	var centre: Vector3 = Vector3(middle, 0.0, side.x) if along_x else Vector3(side.x, 0.0, middle)
	centre += (Vector3(0.0, 0.0, side.y) if along_x else Vector3(side.y, 0.0, 0.0)) * ON_POSTS
	var size: Vector3 = Vector3(to - from, high - low, SHEET_THICK) if along_x else Vector3(SHEET_THICK, high - low, to - from)
	var look: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	look.mesh = box
	look.position = centre + Vector3.UP * (low + high) * 0.5
	if tilt != 0.0:
		# Longer than the opening, so that its torn edge hangs a little lower than the gap is high.
		box.size.y += FLAP_DROP
		var hinge: Vector3 = centre + Vector3.UP * high
		look.transform = Transform3D(Basis(Vector3.RIGHT, -tilt * side.y), hinge) * Transform3D(Basis(), Vector3.DOWN * box.size.y * 0.5)
	if _sheet != null:
		look.material_override = _sheet
	else:
		var plain: StandardMaterial3D = StandardMaterial3D.new()
		plain.albedo_color = SHEET_COLOUR
		look.material_override = plain
	add_child(look)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var block: BoxShape3D = BoxShape3D.new()
	block.size = Vector3(size.x, WALL_HEIGHT - low, size.z)
	shape.shape = block
	shape.position = centre + Vector3.UP * (low + WALL_HEIGHT) * 0.5
	body.add_child(shape)


## Riders get off before the fence and walk their bikes: those do not go under it.
func _build_dismount(level: Node3D) -> void:
	var zone: WalkBikeZone = WalkBikeZone.new()
	zone.name = "GapWalkBikes"
	zone.box = AABB(Vector3(GAP_AT.x - 5.0, -2.0, GAP_AT.y - 1.0), Vector3(10.0, 6.0, 1.0 + DISMOUNT_OUT))
	level.add_child(zone)
