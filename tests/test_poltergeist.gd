extends GutTest
## Doors and furniture of the farm that move by themselves (Poltergeist): when they may, which of them, that nobody is pushed, shut in or
## surprised twice by the same, and that a save and a late guest have them where they stand.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FAR: Vector3 = Vector3(20.0, 0.1, -20.0)

var _level: Node3D
var _furniture: Openables
var _ghost: Poltergeist
var _player: Player


func before_each() -> void:
	ScareDirector.forget_the_evening()
	_level = add_child_autofree(LEVEL.instantiate()) as Node3D
	_level.story.set_physics_process(false)
	_level.scares.set_physics_process(false)
	_level.scares.director.set_physics_process(false)
	_level.hunters.farmer.set_physics_process(false)
	_level.hunters.farmer.global_position = Vector3(130.0, 0.1, -95.0)
	_furniture = _level.furniture
	_ghost = Poltergeist.of(_level)
	_ghost.set_physics_process(false)
	_player = add_child_autofree(PLAYER.instantiate()) as Player
	_player.set_physics_process(false)
	_put(FAR, FAR + Vector3.RIGHT)
	await wait_physics_frames(3)


func after_each() -> void:
	ScareDirector.forget_the_evening()


func _put(feet: Vector3, looks_at: Vector3) -> void:
	_player.global_position = feet
	var way: Vector3 = looks_at - feet
	_player.rotation.y = atan2(-way.x, -way.z)
	_player.reset_physics_interpolation()


func _part(id: String) -> Openables.Part:
	for part: Openables.Part in _furniture.parts:
		if part.id == id:
			return part
	return null


func _all(furniture: String, open: bool) -> void:
	for part: Openables.Part in _furniture.parts_of(furniture):
		_furniture._apply(part.index, Openables.State.OPEN if open else Openables.State.SHUT, false)
	await wait_seconds(0.8)


## Before a piece, so far off, looking at it or away.
func _stand_before(id: String, off: float, looks: bool) -> void:
	var at: Vector3 = Poltergeist.before(_part(id))
	var out: Vector3 = (_part(id).node.get_parent() as Node3D).global_basis * _part(id).rest.basis.z.normalized()
	var feet: Vector3 = at + out * off
	feet.y = _floor_under(feet)
	_put(feet, at if looks else feet + out)


func _floor_under(at: Vector3) -> float:
	var hit: Dictionary = _level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 4.0, 1))
	return (hit.get("position", at) as Vector3).y


func test_every_drawer_of_a_unit_comes_out_at_once() -> void:
	await _all("house_sink_m", false)
	_stand_before("house_sink_m_a2", 1.9, true)
	await wait_physics_frames(8)
	watch_signals(_ghost)
	assert_true(_ghost.play(Poltergeist.Kind.DRAWERS, _player))
	assert_signal_emitted_with_parameters(_ghost, "stirred", [Poltergeist.Kind.DRAWERS])
	await wait_seconds(0.8)
	var out: int = _furniture.parts.filter(func(part: Openables.Part) -> bool: return part.kind == &"drawer" and part.share > 0.99).size()
	assert_gte(out, 3)


func test_a_wardrobe_creaks_open_only_behind_a_back() -> void:
	await _all("house_wife_wardrobe", false)
	_stand_before("house_wife_wardrobe_a", 2.2, true)
	await wait_physics_frames(8)
	var plan: Poltergeist.Plan = _ghost._plan(Poltergeist.Kind.CREAK, _player)
	assert_false(plan != null and _furniture.furniture_of(plan.parts[0].id) == "house_wife_wardrobe", "not before the eyes")
	_stand_before("house_wife_wardrobe_a", 2.2, false)
	await wait_physics_frames(8)
	assert_true(_ghost.play(Poltergeist.Kind.CREAK, _player))


func test_the_locked_cupboard_opens_for_nobodys_hand_and_stands_open_when_nobody_looks() -> void:
	var box: Openables.Part = _part("house_wall_box_a")
	box.prompt.interact(_player)
	assert_eq(box.state, Openables.State.SHUT)
	_stand_before("house_wall_box_a", 2.5, true)
	await wait_physics_frames(8)
	assert_null(_ghost._plan(Poltergeist.Kind.STANDS_OPEN, _player), "somebody looks at it from %s" % _player.view_transform())
	_stand_before("house_wall_box_a", 2.5, false)
	await wait_physics_frames(8)
	assert_true(_ghost.play(Poltergeist.Kind.STANDS_OPEN, _player))
	await wait_physics_frames(3)
	assert_eq(box.state, Openables.State.OPEN)
	assert_almost_eq(box.share, 1.0, 0.01, "at once: nobody saw it go")


func test_an_open_door_is_thrown_shut_but_never_onto_somebody() -> void:
	var door: Door = _ghost._doors.filter(func(one: Door) -> bool: return one.name == "BedroomDoor")[0]
	door.swing(true, door.middle() + door.global_basis.z, 0.05)
	await wait_seconds(0.3)
	assert_true(door.is_wide())
	var way: Vector3 = Poltergeist.doorway(door)
	_put(way + Vector3.DOWN, way + Vector3.FORWARD)
	await wait_physics_frames(8)
	assert_false(_ghost.move("BedroomDoor", false, 0.12, Poltergeist.Voice.SLAM), "somebody stands in it")
	_put(way + Vector3(0.0, -1.0, 4.0), way)
	await wait_physics_frames(8)
	var noise: NoiseSystem = add_child_autofree(NoiseSystem.new()) as NoiseSystem
	watch_signals(noise)
	assert_true(_ghost.move("BedroomDoor", false, 0.12, Poltergeist.Voice.SLAM))
	assert_signal_emitted(noise, "noise_made", "the farmer hears it")
	await wait_seconds(0.4)
	assert_false(door.is_open)
	assert_false(door.is_locked, "nobody is locked in")


func test_the_lockers_come_open_one_after_another_towards_whoever_looks_once() -> void:
	await _all("hangar_lockers", false)
	_stand_before("hangar_lockers_d", 3.5, true)
	await wait_physics_frames(8)
	assert_true(_ghost.play(Poltergeist.Kind.ROW, _player))
	var order: PackedStringArray = []
	_furniture.moved.connect(func(part: Openables.Part) -> void: order.append(part.id))
	for tick: int in 200:
		_ghost._run_steps(1.0 / 60.0)
	assert_eq(order.size(), 4)
	var nearer: float = INF
	for id: String in order:
		var far: float = Poltergeist.before(_part(id)).distance_to(_player.global_position)
		assert_lte(far, nearer)
		nearer = far
	assert_true(_ghost.get_state()["row_has_been"])
	for time: int in 20:
		_ghost.stir()
		assert_ne(_ghost._last, Poltergeist.Kind.ROW, "once an evening")


func test_a_piece_somebody_hides_in_is_left_alone() -> void:
	var spot: HideSpot = _furniture._shelters.keys()[0]
	var furniture: String = _furniture._shelters[spot]
	_all(furniture, false)
	spot.occupants.append(1)
	assert_false(_ghost.move(furniture, true))
	spot.occupants.clear()
	await wait_seconds(0.8)


func test_it_waits_minutes_and_stands_still_while_anything_goes_on() -> void:
	assert_between(_ghost._next_in, Poltergeist.BETWEEN.x, Poltergeist.BETWEEN.y)
	var before: float = _ghost._next_in
	_level.story.phase = FarmsteadStory.Phase.LOOK
	_ghost._quiet_for = Poltergeist.AFTER_ANYTHING
	_level.hunters.farmer.show()
	_level.hunters.farmer.global_position = _player.global_position + Vector3(4.0, 0.0, 0.0)
	_ghost._physics_process(5.0)
	assert_eq(_ghost._next_in, before, "not while he is by")
	assert_eq(_ghost._quiet_for, 0.0)
	_level.hunters.farmer.global_position = Vector3(130.0, 0.1, -95.0)
	if not _level.scares.director.is_free():
		pending("the story still talks")
		return
	_ghost._physics_process(Poltergeist.AFTER_ANYTHING + 1.0)
	_ghost._physics_process(5.0)
	assert_lt(_ghost._next_in, before)


func test_never_the_same_kind_twice_running() -> void:
	await _all("house_sink_m", false)
	_stand_before("house_sink_m_a2", 1.9, true)
	await wait_physics_frames(8)
	var last: int = -1
	for time: int in 12:
		if _ghost.stir():
			assert_ne(_ghost._last, last)
			last = _ghost._last
		await wait_physics_frames(8)
	assert_ne(last, -1, "something came at all")


func test_a_save_has_the_furniture_by_name_and_an_old_one_harms_nothing() -> void:
	_furniture.drift(_part("house_wall_box_a"), true, 0.0)
	var saved: Dictionary = _furniture.get_state()
	assert_has(saved["open"], "house_wall_box_a")
	_furniture.drift(_part("house_wall_box_a"), false, 0.0)
	_furniture.set_state(saved)
	assert_eq(_part("house_wall_box_a").state, Openables.State.OPEN)
	_furniture.set_state({"open": [1, 1, 0, 1]})
	assert_eq(_part("house_wall_box_a").state, Openables.State.SHUT, "as the map has it")
	_ghost.set_state({"row_has_been": true})
	assert_true(_ghost.get_state()["row_has_been"])
