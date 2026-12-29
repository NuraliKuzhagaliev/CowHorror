class_name DreamTrapRoom
extends DreamTrap
## In the endless flat: a door ajar, a bluish light in the gap. Behind it is a hall without sense, its door high up under the
## ceiling: one falls, slowly, as one does in a dream. A door at the bottom leads back into the same corridors.

enum Style { NURSERY, POOL }

## The hall lies so far below the corridors.
const DEPTH: float = -60.0
const FALLS_FROM: float = -90.0
const FALL_SPEED: float = 6.0
const SIZE: Vector3 = Vector3(24.0, 13.5, 20.0)
## The sill of the high door, and the door at the bottom, in the wall at +X.
const SILL: Vector3 = Vector3(-5.0, 10.4, 0.0)
const LOW_DOOR: Vector3 = Vector3(12.0, 0.0, 11.0)

var _way: DreamWayHouse
var _hall: Node3D
var _style: Style = Style.POOL
var _low: DreamDoor
var _has_landed: bool = false


func watch(way: DreamWayHouse) -> void:
	_way = way


func _takes() -> bool:
	return _way != null and _way.is_trap_open


func _enter() -> void:
	_style = Style.NURSERY if _style == Style.POOL else Style.POOL
	_has_landed = false
	world.falls_from = FALLS_FROM
	world.walker.falls_at_most = FALL_SPEED
	_hall = Node3D.new()
	_hall.name = "Hall"
	_hall.position = Vector3(roundf(world.walker.position.x), DEPTH, roundf(world.walker.position.z))
	world.add_child(_hall)
	_build_hall()
	blinked.emit()
	world.walker.place(_hall.position + SILL + Vector3(0.0, 0.1, 0.45))
	world.walker.rotation.y = PI
	world.sound.emit(&"abyss", world.walker.position)


func _hold(delta: float) -> void:
	var at: Vector3 = world.walker.position - _hall.position
	if not _has_landed:
		if at.y < 1.0:
			_has_landed = true
			world.sound.emit(&"slam", _hall.position + SILL + Vector3.UP)
		return
	if _low.push(world, world.walker.position, world.walker.forward(), delta):
		_go_back()


## Through the low door, and they stand in the corridor again, before the door they had opened. It is shut.
func _go_back() -> void:
	if _hall == null:
		return
	blinked.emit()
	world.falls_from = DreamWorld.FALL_DEPTH
	world.walker.falls_at_most = INF
	_way.leave_trap()
	_hall.queue_free()
	_hall = null
	_let_go()
	# Another door may stand ajar at once: whoever opens it is taken.
	_rests = 0.0


func _build_hall() -> void:
	const HALF: float = SIZE.x / 2.0
	var is_pool: bool = _style == Style.POOL
	var wall_of: StringName = &"dream_tile" if is_pool else &"mat_fh_wallpaper"
	# The paper is stretched over the whole height: its pattern is huge.
	var tile: float = 2.0 if is_pool else SIZE.y
	var build: DreamBuilder = DreamBuilder.new()
	build.box(Vector3(-HALF, -0.3, 0.0), Vector3(HALF, 0.0, SIZE.z), &"dream_tile" if is_pool else &"mat_fh_floor", 2.0 if is_pool else 6.0)
	build.box(Vector3(-HALF, SIZE.y, 0.0), Vector3(HALF, SIZE.y + 0.3, SIZE.z), &"dream_tile" if is_pool else &"mat_fh_ceiling", 2.0)
	# The wall with the high door, the one opposite, the two beside, one of them with the low door.
	DreamScenery.wall(build, false, -0.1, -HALF, HALF, SIZE.y, 0.1, [Vector4(SILL.x + HALF - 0.5, SILL.x + HALF + 0.5, SILL.y, SILL.y + 2.1)], wall_of, tile)
	DreamScenery.wall(build, false, SIZE.z + 0.1, -HALF, HALF, SIZE.y, 0.1, [], wall_of, tile)
	DreamScenery.wall(build, true, -HALF - 0.1, 0.0, SIZE.z, SIZE.y, 0.1, [], wall_of, tile)
	DreamScenery.wall(build, true, HALF + 0.1, 0.0, SIZE.z, SIZE.y, 0.1, [Vector4(LOW_DOOR.z - 0.5, LOW_DOOR.z + 0.5, 0.0, 2.1)], wall_of, tile)
	# A stump of a sill: there is nowhere to step to.
	build.box(SILL + Vector3(-0.6, -0.12, -0.1), SILL + Vector3(0.6, 0.0, 0.6), &"mat_wood_planks", 1.0)
	build.box(Vector3(HALF + 0.3, 0.0, LOW_DOOR.z - 0.7), Vector3(HALF + 0.4, 2.3, LOW_DOOR.z + 0.7), &"dream_dark", 1.0)
	build.box(SILL + Vector3(-0.7, 0.0, -0.4), SILL + Vector3(0.7, 2.3, -0.3), &"dream_dark", 1.0)
	if is_pool:
		_pool(build)
	else:
		_nursery(build)
	world.show_built(build, _hall)
	var pale: Color = Color(0.62, 0.86, 0.8) if is_pool else DreamHouse.WARM
	for x: float in [-5.0, 5.0]:
		world.scenery.lamp(_hall, Vector3(x, 8.0, SIZE.z / 2.0), pale, 1.7, 19.0)
	world.scenery.lamp(_hall, LOW_DOOR + Vector3(-0.9, 0.5, 0.0), DreamDoor.WARM, 0.6, 3.5)
	var high: DreamDoor = DreamDoor.create(world.scenery, Vector3i.ZERO)
	high.position = SILL + Vector3(0.0, 0.0, -0.1)
	_hall.add_child(high)
	_low = DreamDoor.create(world.scenery, Vector3i.ZERO)
	_low.position = LOW_DOOR + Vector3(0.1, 0.0, 0.0)
	_low.rotation.y = PI / 2.0
	_hall.add_child(_low)
	_low.set_kind(DreamDoor.Kind.PLAIN)


## A bed, a table and a chair, five times as large as they should be.
static func _nursery(build: DreamBuilder) -> void:
	const WOOD: StringName = &"mat_wood_planks"
	build.box(Vector3(-11.5, 0.0, 8.0), Vector3(-6.5, 1.8, 18.0), WOOD, 5.0)
	build.box(Vector3(-11.3, 1.8, 8.2), Vector3(-6.7, 2.5, 17.8), &"mat_bloody_clothes", 5.0)
	build.box(Vector3(1.0, 3.0, 5.5), Vector3(6.4, 3.3, 9.0), WOOD, 5.0)
	for x: float in [1.3, 5.8]:
		for z: float in [5.8, 8.4]:
			build.box(Vector3(x, 0.0, z), Vector3(x + 0.35, 3.0, z + 0.35), WOOD, 5.0)
	build.box(Vector3(-3.4, 2.0, 13.0), Vector3(-1.0, 2.25, 15.4), WOOD, 5.0)
	for x: float in [-3.4, -1.25]:
		for z: float in [13.0, 15.15]:
			build.box(Vector3(x, 0.0, z), Vector3(x + 0.25, 4.6 if z > 14.0 else 2.0, z + 0.25), WOOD, 5.0)
	build.box(Vector3(-3.4, 3.4, 15.2), Vector3(-1.0, 4.6, 15.4), WOOD, 5.0)
	build.bulb(Vector3(0.0, SIZE.y, SIZE.z / 2.0), 3.0, true, 5.0)


## An empty bath: columns, water over the ankles, ladders that lead nowhere.
static func _pool(build: DreamBuilder) -> void:
	build.patch(Vector3(0.0, 0.0, SIZE.z / 2.0), SIZE.x, SIZE.z, 0.0, &"dream_water", 0.22)
	for x: float in [0.5, 6.5]:
		for z: float in [6.5, 14.0]:
			build.box(Vector3(x - 0.7, 0.0, z - 0.7), Vector3(x + 0.7, SIZE.y, z + 0.7), &"dream_tile", 2.0)
	for x: float in [-9.0, 9.0]:
		for rail: float in [0.0, 0.5]:
			build.limb(Vector3(x + rail, 0.0, SIZE.z - 0.35), Vector3(x + rail, 5.0, SIZE.z - 0.35), 0.025, 0.025, &"mat_metal_rust")
		for rung: int in 12:
			build.limb(Vector3(x, 0.4 + rung * 0.4, SIZE.z - 0.35), Vector3(x + 0.5, 0.4 + rung * 0.4, SIZE.z - 0.35), 0.016, 0.016, &"mat_metal_rust")
	for x: float in [-5.0, 5.0]:
		for z: float in [6.5, 10.0, 13.5]:
			build.tubes(Vector3(x, SIZE.y - 1.4, z), Vector3.BACK, 3.0, int(x > 0.0 and z == 10.0), true)
