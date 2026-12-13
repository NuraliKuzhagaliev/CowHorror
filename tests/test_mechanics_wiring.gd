extends GutTest
## The hooks of the monster pass wired into the farm (chapters 4 and 5): which doors the farmer may break,
## where the weak barriers and the lit places are, and that none of it can lock a team in.

const LEVEL: PackedScene = preload("res://levels/farm/farm.tscn")
const DOOR: PackedScene = preload("res://game/interaction/door.tscn")

const PUZZLE_DOORS: Array[String] = ["NicheDoor", "BackDoor", "CellarDoor", "ClosetDoor", "GeneratorShedDoor"]
const PLAIN_DOORS: Array[String] = [
	"HatchDoor", "MilkingDoor", "KitchenDoor", "OfficeDoor", "KitchenHallDoor", "LivingHallDoor",
	"BedroomDoor", "StudyDoor", "KitchenLivingDoor", "ColdDoor",
]

var _level: Node3D
var _noise: NoiseSystem
var _deaths: DeathDirector
var _book: Notebook


func before_all() -> void:
	SeedService.seed_value = 4242
	_noise = NoiseSystem.new()
	_deaths = DeathDirector.new()
	_book = Notebook.new()
	add_child(_noise)
	add_child(_deaths)
	add_child(_book)
	_level = LEVEL.instantiate()
	add_child(_level)
	await wait_physics_frames(4)


func after_all() -> void:
	_level.free()
	_noise.free()
	_deaths.free()
	_book.free()


# ---- doors ----------------------------------------------------------------------------------------

func test_puzzle_doors_are_unbreakable_and_plain_doors_are_marked_breakable() -> void:
	for node_name: String in PUZZLE_DOORS:
		var puzzle: Door = _level.get_node(node_name) as Door
		assert_not_null(puzzle, node_name)
		assert_false(puzzle.breakable_by_monsters, "%s is a puzzle door: the farmer must not bypass it" % node_name)
	for node_name: String in PLAIN_DOORS:
		var plain: Door = _level.get_node(node_name) as Door
		assert_not_null(plain, node_name)
		assert_true(plain.breakable_by_monsters, "%s is no puzzle" % node_name)


func test_every_locked_door_of_the_farm_is_a_puzzle_door_today() -> void:
	# Documented limit: no plain door starts locked, so the farmer meets a breakable lock only if a level
	# script locks one. If this fails a new locked door was added: decide breakable or not.
	for node: Node in get_tree().get_nodes_in_group(Door.GROUP):
		var door: Door = node as Door
		if _level.is_ancestor_of(door) and door.is_locked:
			assert_true(PUZZLE_DOORS.has(String(door.name)), "%s starts locked" % door.name)


func _door_scene(locked: bool, breakable: bool) -> Door:
	var door: Door = DOOR.instantiate() as Door
	door.is_locked = locked
	door.breakable_by_monsters = breakable
	door.position = Vector3(300.0, 0.0, 300.0)
	add_child_autofree(Node3D.new()).add_child(door)
	return door


func test_a_broken_door_stays_open_and_unlocked_through_the_checkpoint() -> void:
	var door: Door = _door_scene(true, true)
	await wait_physics_frames(2)
	var locked_state: Dictionary = door.get_state()
	assert_true(door.monster_open(door.global_position + Vector3(0.0, 0.0, 1.5), true))
	await wait_physics_frames(2)
	var broken_state: Dictionary = door.get_state()
	assert_true(broken_state["open"])
	assert_false(broken_state["locked"])
	door.set_state(locked_state)
	await wait_physics_frames(2)
	assert_true(door.is_locked, "a checkpoint from before the break has the lock back")
	assert_false(door.is_open)
	door.set_state(broken_state)
	await wait_physics_frames(2)
	assert_false(door.is_locked, "a checkpoint from after the break keeps it broken")
	assert_true(door.is_open)


func test_a_puzzle_door_is_never_forced_by_a_monster_that_cannot_break_it() -> void:
	var door: Door = _door_scene(true, false)
	await wait_physics_frames(2)
	assert_false(door.monster_open(door.global_position, false))
	assert_true(door.is_locked)


func test_the_farmer_breaks_a_locked_plain_door_of_the_farm_but_not_a_puzzle_one() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	ground.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position = Vector3(300.0, -0.5, 300.0)
	var builder: GrayBuilder = GrayBuilder.new(add_child_autofree(Node3D.new()), add_child_autofree(Node3D.new()))
	var plain: Door = builder.door("PlainLocked", Vector3(300.0, 0.0, 298.8), true, 0.0, true)
	var puzzle: Door = builder.door("PuzzleLocked", Vector3(310.0, 0.0, 298.8), true, 0.0, false)
	var farmer: Farmer = Farmer.new()
	farmer.position = Vector3(300.0, 0.05, 300.0)
	add_child_autofree(farmer)
	await wait_physics_frames(3)
	watch_signals(_noise)
	farmer._goal = Vector3(300.0, 0.0, 290.0)
	farmer._patrol_until = 0.0
	await wait_seconds(3.0)
	assert_true(plain.is_locked, "still holding after 3 s")
	await wait_seconds(2.2)
	assert_false(plain.is_locked)
	assert_true(plain.is_open)
	assert_gte(get_signal_emit_count(_noise, "noise_made"), 4, "a bang every second while he works")
	farmer.global_position = Vector3(310.0, 0.05, 300.0)
	farmer._goal = Vector3(310.0, 0.0, 290.0)
	farmer._patrol_until = 0.0
	await wait_seconds(5.5)
	assert_true(puzzle.is_locked)
	assert_false(puzzle.is_open)


# ---- weak barriers --------------------------------------------------------------------------------

func _barriers() -> Array[WeakBarrier]:
	var found: Array[WeakBarrier] = []
	for node: Node in get_tree().get_nodes_in_group(WeakBarrier.GROUP):
		if _level.is_ancestor_of(node):
			found.append(node as WeakBarrier)
	return found


func test_the_farm_has_three_weak_barriers() -> void:
	var names: Array[String] = []
	for barrier: WeakBarrier in _barriers():
		names.append(String(barrier.name))
	names.sort()
	assert_eq(names, ["BarnNorthPlanks", "GateCrates", "YardHayStack"])


func test_a_barrier_never_stands_on_anything_a_player_needs() -> void:
	var needed: Array[Vector3] = []
	for node: Node in get_tree().get_nodes_in_group(&"items"):
		if _level.is_ancestor_of(node):
			needed.append((node as Node3D).global_position)
	for node: Node in get_tree().get_nodes_in_group(Door.GROUP):
		if _level.is_ancestor_of(node):
			needed.append((node as Node3D).global_position)
	for checkpoint: GatedCheckpoint in _level.checkpoints.values():
		needed.append(checkpoint.global_position)
	needed.append(_level.spawn_point)
	needed.append(FarmLayout.HATCH)
	needed.append(FarmLayout.GATE_CENTRE)
	needed.append(FarmLayout.FEEDING_BELL)
	for barrier: WeakBarrier in _barriers():
		for spot: Vector3 in needed:
			var local: Vector3 = barrier.to_local(spot)
			var gap: float = maxf(maxf(absf(local.x) - barrier.size.x / 2.0, absf(local.z) - barrier.size.z / 2.0), 0.0)
			assert_gt(gap, 2.5, "%s is clear of %s" % [barrier.name, spot])


func test_the_barn_stays_enterable_without_the_planks() -> void:
	var map: RID = (_level.monsters as FarmMonsters).farmer_region.get_navigation_map()
	var inside: Vector3 = NavigationServer3D.map_get_closest_point(map, Vector3(0.0, 0.0, -10.0))
	var doorway: Vector3 = NavigationServer3D.map_get_closest_point(map, Vector3(0.0, 0.0, 2.0))
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, doorway, inside, true)
	assert_gt(path.size(), 1, "the far-end doorway is the way in; the planks are only a second one")
	var planks: WeakBarrier = _level.barn.north_planks
	assert_not_null(planks)
	assert_eq(planks.collision_layer, 1, "solid until broken")


func test_a_broken_barrier_opens_the_planks_for_everybody() -> void:
	var planks: WeakBarrier = _level.barn.north_planks
	var saved: Dictionary = planks.get_state()
	planks.break_down()
	assert_true(planks.is_broken)
	assert_eq(planks.collision_layer, 0)
	planks.set_state(saved)
	assert_false(planks.is_broken)


# ---- lit places -----------------------------------------------------------------------------------

func test_the_farm_has_lit_places_that_follow_the_lamps() -> void:
	var pools: int = 0
	for node: Node in get_tree().get_nodes_in_group(LitArea.GROUP):
		if _level.is_ancestor_of(node):
			pools += 1
	assert_eq(pools, 7 + 3, "seven floodlight pools, the barn, the house and the cellar")
	var yard: Vector3 = Vector3(-20.0, 1.0, 10.0)
	var lamp: OmniLight3D = _level.yard.floodlights[0]
	lamp.visible = false
	assert_false(LitArea.any_contains(get_tree(), yard), "before the power is on the yard is dark")
	lamp.visible = true
	assert_true(LitArea.any_contains(get_tree(), yard), "under a burning floodlight a player is lit")
	lamp.visible = false
	var barn_lamp: OmniLight3D = _level.barn.lamps[0]
	barn_lamp.visible = true
	assert_true(LitArea.any_contains(get_tree(), Vector3(0.0, 1.0, -14.0)), "the lit barn")
	barn_lamp.visible = false
