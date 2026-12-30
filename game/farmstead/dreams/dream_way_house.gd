class_name DreamWayHouse
extends DreamWay
## The forks in the endless flat: the doors of a corridor (DreamDoor). Under one lies clean light: through its room and the one
## behind it one comes to the next corridor. Under one or two others there are the legs of somebody in it: who opens those has
## him run out of the dark. The rest is locked.

## Doors so far along the corridor are taken (metres).
const NEAR: float = 2.6
const FAR: float = 23.0
## In a new corridor, or in the same one again.
const NEW_AFTER: float = 0.35
const SAME_AFTER: float = 2.6
const SLAMS_AFTER: float = 1.1
## Behind the sleeper a door falls shut when they are so far from it and look elsewhere.
const SHUTS_FROM: float = 5.5
## In the second corridor a door stands ajar, later in so many of a hundred.
const AJAR_CHANCE: float = 0.3

## The door that is right now (nothing: `has_right` is false), and whether the sleeper went through it.
var right_door: Vector3i = Vector3i.ZERO
var has_right: bool = false

## A door ajar was pushed open: the room without sense has them (DreamTrapRoom).
var is_trap_open: bool = false

var _house: DreamHouse
var _corridors: int = 0
var _trap_door: Vector3i = Vector3i.ZERO
var _row: int = 1 << 20
var _needs_new: bool = true
var _in_row_for: float = 0.0
var _offered: Array[Vector3i] = []
var _search: DreamPath
var _slams: Dictionary[Vector3i, float] = {}
var _is_begun: bool = false
## They have just come through a right door: the next one shows itself.
var _greets: bool = false
var _came_by: Vector3i = Vector3i.MAX


func gain() -> float:
	return DreamScale.DOOR


func begin() -> void:
	_house = world.scenery as DreamHouse
	_is_begun = true


func right_place() -> Vector3:
	return _place_of(right_door, 0.0) if has_right else Vector3.INF


func right_way() -> Vector3:
	return Vector3(0.0, 0.0, right_door.z) if has_right else Vector3.ZERO


# ---- Arman at the right door (DreamLesson) -----------------------------------------------------------------------

## The door they came into this room by (null: gone), when they went through a right one.
func door_behind() -> DreamDoor:
	return _house.standing().get(_came_by)


func before_right_door(metres: float) -> Vector3:
	return _place_of(right_door, -metres)


func _right_door_now() -> DreamDoor:
	return _house.standing().get(right_door) if has_right else null


## It answers him as it answers the sleeper.
func answer_for_somebody() -> void:
	var door: DreamDoor = _right_door_now()
	if door != null:
		door.answer(world)


func open_for_somebody() -> void:
	var door: DreamDoor = _right_door_now()
	if door != null and not door.is_open:
		door.open(world)


## It falls to behind him, and is still the right one.
func shut_after_somebody() -> void:
	var door: DreamDoor = _right_door_now()
	if door != null:
		door.shut(world, false)


# ---- the doors ---------------------------------------------------------------------------------------------------

## A place before a door, `into` metres towards the room (below 0: in the corridor).
func _place_of(key: Vector3i, into: float) -> Vector3:
	return Vector3(_house.door_x(key.x, key.y, key.z), 0.0, key.y * DreamScenery.PIECE + key.z * (DreamHouse.CORRIDOR + DreamHouse.HALF_WALL + into))


func _tick(delta: float) -> void:
	if not _is_begun:
		return
	_use_doors(delta)
	_let_it_greet()
	_slam(delta)
	if _search != null or not _offered.is_empty():
		_find_right()
		return
	var feet: Vector3 = world.walker.position
	var row: int = DreamHouse.row_of(feet.z)
	if not _house.is_in_corridor(feet) or not (_needs_new or row != _row):
		_in_row_for = 0.0
		return
	_in_row_for += delta
	if _in_row_for >= (NEW_AFTER if row != _row else SAME_AFTER):
		_in_row_for = 0.0
		_offer(row, feet)


## The shut doors of this corridor whose room leads on, the nearest first, with some chance in it.
func _offer(row: int, feet: Vector3) -> void:
	for key: Vector3i in _house.kinds.keys():
		_house.set_kind(key, DreamDoor.Kind.LOCKED)
	has_right = false
	_row = row
	var worth: Dictionary[Vector3i, float] = {}
	for key: Vector3i in _house.standing():
		var off: float = absf(_house.door_x(key.x, key.y, key.z) - feet.x)
		if key.y == row and not _house.doors[key].is_open and off > NEAR and off < FAR and _house.is_room(key.x, row + key.z, -key.z) and _house.is_corridor(key.x, row + key.z):
			worth[key] = off + _rng.randf_range(0.0, 9.0)
	_offered.assign(worth.keys())
	_offered.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return worth[a] < worth[b])


## The first one behind which one can walk to the next corridor is right.
func _find_right() -> void:
	if _search == null:
		var key: Vector3i = _offered[0]
		var beyond: Vector3i = Vector3i(key.x, key.y + key.z, -key.z)
		_search = DreamPath.to(world, _place_of(key, 0.75), _place_of(beyond, 0.75), DreamPath.FINE)
	if not _search.advance():
		return
	if not _search.is_there:
		_offered.remove_at(0)
		_search = null
		return
	_search = null
	right_door = _offered[0]
	has_right = true
	_needs_new = false
	_house.set_kind(right_door, DreamDoor.Kind.RIGHT)
	_offered.clear()
	_choose_false()
	if _greets and _house.standing().has(right_door):
		_greets = false
		_house.doors[right_door].greet()


## While the right one has its moment the false ones are dark.
func _let_it_greet() -> void:
	var right: DreamDoor = _right_door_now()
	if right == null or not right.is_greeting():
		return
	var turn: int = 0
	for key: Vector3i in _house.standing():
		if _house.doors[key].kind == DreamDoor.Kind.FALSE:
			_house.doors[key].rest(0.6 + 1.9 * turn)
			turn += 1


func _choose_false() -> void:
	var others: Array[Vector3i] = []
	var at: float = _house.door_x(right_door.x, right_door.y, right_door.z)
	for key: Vector3i in _house.standing():
		if key.y == _row and key != right_door and not _house.doors[key].is_open and absf(_house.door_x(key.x, key.y, key.z) - at) < FAR * 0.7:
			others.append(key)
	var wanted: int = 2 if _rng.randf() < 0.7 else 1
	for count: int in mini(wanted, others.size()):
		var key: Vector3i = others[_rng.randi() % others.size()]
		others.erase(key)
		_house.set_kind(key, DreamDoor.Kind.FALSE)
	_corridors += 1
	if not others.is_empty() and (_corridors == 2 or (_corridors > 2 and _rng.randf() < AJAR_CHANCE)):
		_house.set_kind(others[_rng.randi() % others.size()], DreamDoor.Kind.TRAP)


## Out of the hall: they stand in the corridor again, before the door they had opened, and it is locked.
func leave_trap() -> void:
	is_trap_open = false
	_house.set_kind(_trap_door, DreamDoor.Kind.LOCKED)
	if _house.standing().has(_trap_door):
		_house.doors[_trap_door].shut(world, true)
	world.walker.place(_place_of(_trap_door, -0.75) + Vector3.UP * 0.1)
	world.walker.rotation.y = 0.0 if _trap_door.z > 0 else PI
	_needs_new = true


func _use_doors(delta: float) -> void:
	var feet: Vector3 = world.walker.position
	var look: Vector3 = world.walker.forward()
	for key: Vector3i in _house.standing():
		var door: DreamDoor = _house.doors[key]
		var off: Vector3 = door.side_of(world, feet)
		if door.is_open:
			if flat(off).length() > SHUTS_FROM and look.dot((_place_of(key, 0.0) - flat(feet)).normalized()) < 0.3 and not _slams.has(key):
				door.shut(world, false)
			elif key == right_door and has_right and off.z > 0.45 and off.z < 6.0 and absf(off.x) < 5.0:
				_go_through()
				return
			continue
		door.heed(world, feet, look, delta)
		if door.push(world, feet, look, delta) and off.z < 0.0:
			if door.kind == DreamDoor.Kind.TRAP:
				_trap_door = key
				is_trap_open = true
				return
			if door.kind == DreamDoor.Kind.FALSE:
				_slams[key] = SLAMS_AFTER
				_greets = false
				_tell(false, _place_of(key, 1.6))


func _go_through() -> void:
	_came_by = right_door
	has_right = false
	_needs_new = true
	_greets = true
	_house.set_kind(right_door, DreamDoor.Kind.PLAIN)
	_tell(true)


## A false door falls shut again and stays so; the light comes under other ones.
func _slam(delta: float) -> void:
	for key: Vector3i in _slams.keys():
		_slams[key] -= delta
		if _slams[key] <= 0.0:
			_slams.erase(key)
			_house.set_kind(key, DreamDoor.Kind.LOCKED)
			if _house.standing().has(key):
				_house.doors[key].shut(world, true)
			_needs_new = true
