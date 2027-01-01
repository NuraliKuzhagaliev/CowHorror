extends GutTest
## What a shoe is on, asked where the artist's model says what it is; the same board always creaks; cars know nothing of it.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const WORLD: int = 1

var _farm: Node3D


func before_all() -> void:
	_farm = LEVEL.instantiate() as Node3D
	add_child(_farm)
	await wait_physics_frames(4)


func after_all() -> void:
	_farm.free()


func _hit(at: Vector3, down: float = 1.2) -> Dictionary:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * down, WORLD)
	return _farm.get_world_3d().direct_space_state.intersect_ray(ray)


func test_the_farm_sounds_as_it_looks() -> void:
	var known: Dictionary[Vector3, StringName] = {
		Vector3(76.0, 0.8, -20.0): &"grass", Vector3(80.0, 0.8, -60.0): &"mud", Vector3(76.0, 0.8, 3.0): &"soil",
		Vector3(60.0, 1.2, -50.0): &"wood", Vector3(16.0, 0.8, -68.0): &"concrete",
	}
	for at: Vector3 in known:
		var hit: Dictionary = _hit(at, 1.6)
		assert_false(hit.is_empty(), "there is a floor at %s" % at)
		if not hit.is_empty():
			assert_eq(StepSurface.under(hit), known[at], "%s, on %s" % [at, (hit["collider"] as Node).get_parent().name])


func test_upstairs_is_wood_and_the_stair_of_the_hangar_rings() -> void:
	var up: Dictionary = _hit(Vector3(60.0, 4.6, -50.0))
	assert_eq(StepSurface.under(up), &"wood")
	assert_eq(StepSurface.kind_of("farm_hangar_catwalk"), &"metal")
	assert_eq(StepSurface.kind_of("farm_hangar_stairs_ramp_col"), &"metal")
	assert_eq(StepSurface.kind_of("farm_hayloft"), &"hay")
	assert_eq(StepSurface.kind_of("env_seg01_ground_grass"), &"grass")
	assert_eq(StepSurface.kind_of("env_seg02_road_old"), &"gravel")
	assert_eq(StepSurface.kind_of("env_seg01_road"), &"", "asphalt needs no mark")


func test_every_floor_has_a_sound_of_its_own() -> void:
	for row: Array in StepSurface.FLOORS:
		if row[1] != StepSurface.MAP:
			assert_has(FootstepBank.SURFACES, StepSurface.sound(row[1] as StringName), row[0])
	for kind: StringName in StepSurface.GRID:
		assert_has(FootstepBank.SURFACES, StepSurface.sound(kind))
		assert_has(FootstepEmitter.SURFACE_FACTOR, StepSurface.sound(kind))


func test_the_ground_of_the_steppe_has_its_road_and_its_grass() -> void:
	var grid: StepGrid = load(StepSurface.STEPPE_GRID) as StepGrid
	var seen: Dictionary[int, int] = {}
	for x: int in range(-300, 400, 10):
		for z: int in range(-200, 250, 10):
			var number: int = grid.at(Vector3(x, 0.0, z))
			seen[number] = seen.get(number, 0) + 1
	for kind: StringName in [&"grass", &"gravel", &"concrete"]:
		assert_gt(int(seen.get(StepSurface.GRID.find(kind), 0)), 0, kind)
	assert_eq(grid.at(Vector3(9000.0, 0.0, 0.0)), StepGrid.NOTHING, "off the map there is no cell")


func test_no_car_is_slowed_by_it() -> void:
	for node: Node in _farm.find_children("*", "StaticBody3D", true, false):
		assert_false(node.has_meta(&"surface"), "%s: the cars' mark stays theirs" % node.name)


func test_some_boards_of_the_house_creak_and_always_the_same() -> void:
	var loose: int = 0
	var boards: int = 0
	for floor_height: float in [1.4, 4.4]:
		var x: float = 48.45
		while x < 74.0:
			var z: float = -60.0
			while z < -35.0:
				var hit: Dictionary = _hit(Vector3(x, floor_height, z), 1.0)
				# A chest is no floor.
				if not hit.is_empty() and StepSurface.under(hit) == &"wood" and not String((hit["collider"] as Node).get_parent().name).begins_with("openable"):
					boards += 1
					var at: Vector3 = hit["position"]
					var creaks: bool = StepSurface.is_loose_board(&"wood", at)
					loose += 1 if creaks else 0
					assert_eq(StepSurface.is_loose_board(&"wood", at + Vector3(0.0, 0.02, 0.0)), creaks, "not by a hair")
				z += StepSurface.BOARD
			x += StepSurface.BOARD
	gut.p("%d of %d boards of the house creak" % [loose, boards])
	assert_gt(boards, 200)
	assert_between(float(loose) / float(boards), 0.10, 0.18)
	assert_false(StepSurface.is_loose_board(&"concrete", Vector3.ZERO))


## A crouched foot on a loose board is heard by the farmer only from near, a running one through the house.
func test_a_loose_board_is_heard_further_than_a_step() -> void:
	assert_gt(StepSurface.CREAK_WALKING, FootstepEmitter.step_radius(FootstepEmitter.Gait.WALK, &"wood"))
	assert_gt(StepSurface.CREAK_CROUCHED, FootstepEmitter.step_radius(FootstepEmitter.Gait.CROUCH, &"wood"))
	assert_gt(StepSurface.CREAK_RUNNING, StepSurface.CREAK_WALKING)
