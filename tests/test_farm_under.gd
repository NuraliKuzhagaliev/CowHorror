extends GutTest
## Under the farm of chapter 2: the farmer takes the whole team, whatever stands in his way; the ways that open then,
## his crawl through them and the key at his belt.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FRIEND: int = 7
const GARAGE: Vector3 = Vector3(91.5, 0.2, -68.5)
const CRAWL: Vector3 = Vector3(60.0, -2.95, -60.05)

var _level: Node3D
var _player: Player
var _farmer: FarmsteadFarmer
var _under: FarmUnderground
var _story: FarmsteadStory
var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	add_child_autofree(NoiseSystem.new())
	add_child_autofree(DeathDirector.new())
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(LEVEL.instantiate())
	_player = add_child_autofree(PLAYER.instantiate())
	_player.global_position = GARAGE
	_farmer = _level.hunters.farmer
	_under = _level.under
	_story = _level.story
	await wait_physics_frames(4)


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before


func _friend(at: Vector3) -> Player:
	var friend: Player = PLAYER.instantiate()
	friend.name = str(FRIEND)
	friend.set_multiplayer_authority(FRIEND)
	add_child_autofree(friend)
	friend.global_position = at
	return friend


func _fill_the_truck() -> void:
	for step: int in FarmsteadRules.Step.values():
		_level.pickup._apply_step(step)


## Straight to a phase, as a checkpoint does it.
func _at(phase: FarmsteadStory.Phase) -> void:
	_fill_the_truck()
	if phase == FarmsteadStory.Phase.KEY:
		_level.pickup.take_key_out()
	_story._begin_search(FarmHunters.REST_AT)
	_story._enter(phase)
	await wait_physics_frames(20)


# ---- the rules ------------------------------------------------------------------------------------------------

func test_the_stage_follows_the_story() -> void:
	assert_eq(UndergroundRules.stage_for(FarmsteadStory.Phase.SEARCH), UndergroundRules.Stage.SHUT)
	assert_eq(UndergroundRules.stage_for(FarmsteadStory.Phase.CAPTURE), UndergroundRules.Stage.TAKING)
	for phase: int in [FarmsteadStory.Phase.BASEMENT, FarmsteadStory.Phase.KEY, FarmsteadStory.Phase.START, FarmsteadStory.Phase.ESCAPE]:
		assert_eq(UndergroundRules.stage_for(phase), UndergroundRules.Stage.OPEN)


func test_the_nearest_to_the_truck_is_first() -> void:
	assert_eq(UndergroundRules.order({5: 20.0, 1: 3.0, 9: 3.0}), [1, 9, 5] as Array[int])


func test_nobody_holds_the_story_up_for_ever() -> void:
	assert_false(UndergroundRules.must_snatch(5.0, 0.0, 5.0))
	assert_true(UndergroundRules.must_snatch(UndergroundRules.QUARRY_LIMIT, 0.0, 30.0), "he runs too long")
	assert_true(UndergroundRules.must_snatch(4.0, UndergroundRules.NO_WAY_LIMIT, 5.0), "no way there")
	assert_true(UndergroundRules.must_snatch(0.0, 0.0, UndergroundRules.TAKING_LIMIT), "all of it too long")


func test_behind_him_is_behind_and_near() -> void:
	var his: Transform3D = Transform3D(Basis(Vector3.UP, 0.7), Vector3(3.0, 0.0, 4.0))
	assert_true(UndergroundRules.is_behind(his, his * Vector3(0.2, 0.0, 1.2)))
	assert_false(UndergroundRules.is_behind(his, his * Vector3(0.0, 0.0, -1.2)), "before him")
	assert_false(UndergroundRules.is_behind(his, his * Vector3(1.2, 0.0, 0.1)), "beside him")
	assert_false(UndergroundRules.is_behind(his, his * Vector3(0.0, 0.0, 4.0)), "too far")
	assert_false(UndergroundRules.is_behind(his, his * Vector3(0.0, 2.8, 1.2)), "on the floor above")


func test_he_crawls_faster_than_a_crouched_player() -> void:
	assert_gt(UndergroundRules.crawl_pace(false, false), _player.crouch_speed)
	assert_gt(UndergroundRules.crawl_pace(true, false), UndergroundRules.crawl_pace(false, false))
	assert_false(UndergroundRules.crawls(1.1, false, false), "only in the holes")
	assert_true(UndergroundRules.crawls(1.1, false, true))
	assert_true(UndergroundRules.crawls(1.9, true, true), "not up again at once")


# ---- he takes them all -------------------------------------------------------------------------------------------

func test_he_takes_a_lone_player_to_the_basement() -> void:
	_fill_the_truck()
	_story._begin_search(FarmHunters.REST_AT)
	_story._enter(FarmsteadStory.Phase.CAPTURE)
	_story.all_parts_in.emit()
	await wait_physics_frames(3)
	assert_eq(_under.stage, UndergroundRules.Stage.TAKING)
	assert_true(_farmer.is_gaunt)
	assert_false(_level.pickup.vehicle.can_start.call(), "the truck does not save them")
	await wait_until(func() -> bool: return _level.carry.is_on(), 25.0)
	assert_true(_level.carry.holds(1), "he is seen to take them")
	await wait_until(func() -> bool: return _story.phase == FarmsteadStory.Phase.BASEMENT, 40.0)
	assert_eq(_story.phase, FarmsteadStory.Phase.BASEMENT)
	assert_true(_level.cages.has_below(1))
	assert_true(_level.cages.dreams.is_asleep(1))
	assert_eq(int(_level.cages.catches.get(1, 0)), 0, "it is no failure")
	assert_almost_eq(_player.global_position.y, -2.9, 0.3)
	await wait_physics_frames(20)
	assert_eq(_under.stage, UndergroundRules.Stage.OPEN)
	assert_eq(_under.belt.at, UndergroundRules.KeyAt.BELT)


func test_he_goes_round_the_shut_gate_of_the_garage_and_through_the_torn_one() -> void:
	await wait_physics_frames(5)
	var gate: Vector3 = _level.garage_gate.global_position
	var from: Vector3 = Vector3(105.9, 0.0, -74.8)
	assert_false(_goes_through(gate, from, GARAGE), "shut")
	var way: PackedVector3Array = NavigationServer3D.map_get_path(_level.hunters.farmer_map, from, GARAGE, true)
	assert_lt(way[way.size() - 1].distance_to(GARAGE), 1.0, "there is another way in")
	_level.garage_gate._apply_hits(GarageGate.HITS, true)
	await wait_physics_frames(5)
	assert_true(_goes_through(gate, from, GARAGE), "torn")


func test_the_torn_gate_leads_past_the_open_pit_too() -> void:
	await _at(FarmsteadStory.Phase.START)
	var gate: Vector3 = _level.garage_gate.global_position
	assert_false(_goes_through(gate, Vector3(105.9, 0.0, -74.8), GARAGE), "shut")
	_level.garage_gate._apply_hits(GarageGate.HITS, true)
	await wait_physics_frames(10)
	assert_true(_goes_through(gate, Vector3(105.9, 0.0, -74.8), GARAGE), "torn")


func test_no_early_checkpoint_replaces_those_down_there() -> void:
	for id: String in [FarmUnderground.CP_BASEMENT, FarmUnderground.CP_KEY]:
		assert_true(CheckpointService.is_step_back(id, "cp2_0"), id)
		assert_false(CheckpointService.is_step_back("cp2_5", id), id)
		assert_false(CheckpointService.is_step_back(id, FarmsteadStory.CP_START), id)


func test_the_key_turned_from_the_pit_begins_the_start() -> void:
	_player.global_position = FarmUnderground.SPAWN_BELOW
	await _at(FarmsteadStory.Phase.BASEMENT)
	_level.pickup.take_key_out()
	await wait_physics_frames(3)
	assert_eq(_story.phase, FarmsteadStory.Phase.BASEMENT)
	_level.pickup._apply_step(FarmsteadRules.Step.KEYS)
	assert_eq(_story.phase, FarmsteadStory.Phase.START)


func test_he_takes_nobody_together_with_a_bike() -> void:
	var push: BikePush = null
	for node: Node in get_tree().get_nodes_in_group(&"vehicles"):
		push = push if push != null else node.get_node_or_null(BikePush.NODE_NAME) as BikePush
	_player.global_position = push.bike.global_position + push.bike.global_basis.x * 0.8
	assert_true(push.take(_player), "walks a bike")
	assert_eq(BikePush.of_peer(1, get_tree()), push)
	_level.under.capture._snatch(_player)
	assert_null(BikePush.of_peer(1, get_tree()))


func test_a_sleeper_laid_in_the_cage_stays_asleep_and_a_respawn_wakes_them() -> void:
	_player.set_asleep(true)
	_player.put_down(FarmUnderground.SPAWN_BELOW, 0.0)
	assert_true(_player.input_locked)
	assert_true((_player.get_node(^"%Flashlight") as Flashlight).locked_off)
	_player.respawn.rpc(GARAGE)
	assert_false(_player.is_asleep)
	assert_false(_player.input_locked)


func test_what_glowed_in_view_may_vanish() -> void:
	var hand: Interactor = _player.find_children("*", "Interactor", true, false)[0] as Interactor
	hand.set_physics_process(false)
	var gone: Node3D = Node3D.new()
	add_child(gone)
	hand._highlight(gone)
	gone.free()
	var next: Node3D = add_child_autofree(Node3D.new())
	var mesh: MeshInstance3D = MeshInstance3D.new()
	next.add_child(mesh)
	hand._highlight(next)
	assert_not_null(mesh.material_overlay)
	hand._highlight(null)
	assert_null(mesh.material_overlay)


func _goes_through(gate: Vector3, from: Vector3, to: Vector3) -> bool:
	var way: PackedVector3Array = NavigationServer3D.map_get_path(_level.hunters.farmer_map, from, to, true)
	for index: int in range(1, way.size()):
		var a: Vector3 = way[index - 1]
		var b: Vector3 = way[index]
		if signf(a.x - gate.x) == signf(b.x - gate.x):
			continue
		var at: Vector3 = a.lerp(b, (gate.x - a.x) / (b.x - a.x))
		if absf(at.z - gate.z) < GarageGate.SIZE.z / 2.0:
			return true
	return false


func test_from_before_the_gate_he_still_takes_them_himself() -> void:
	_fill_the_truck()
	_story._begin_search(FarmHunters.REST_AT)
	_story._enter(FarmsteadStory.Phase.CAPTURE)
	_story.all_parts_in.emit()
	await wait_physics_frames(3)
	_under.capture._time = UndergroundRules.DARK_BEFORE + 0.1
	_farmer.activate(Vector3(105.9, 0.1, -74.8))
	await wait_until(func() -> bool: return _level.carry.is_on() or _level.cages.dreams.is_asleep(1), 25.0)
	assert_true(_level.carry.holds(1), "carried, not snatched")


func test_nobody_dies_of_fear_over_the_taking() -> void:
	add_child_autofree(StressDirector.new())
	var meter: StressMeter = StressMeter.new()
	meter.value = StressMeter.MAXIMUM
	StressDirector.current.meters[1] = meter
	_under.capture._calm(UndergroundRules.TAKING_STRESS)
	assert_almost_eq(meter.value, UndergroundRules.TAKING_STRESS, 0.01)
	_under.capture._calm(UndergroundRules.WAKING_STRESS)
	assert_almost_eq(meter.value, UndergroundRules.WAKING_STRESS, 0.01)


func test_who_is_out_of_his_reach_wakes_up_there_too() -> void:
	_player.global_position = Vector3(95.0, 0.4, 20.0)
	var friend: Player = _friend(GARAGE)
	_level.cages.shut_in(FRIEND, 0)
	_fill_the_truck()
	_story._begin_search(FarmHunters.REST_AT)
	_story._enter(FarmsteadStory.Phase.CAPTURE)
	_story.all_parts_in.emit()
	await wait_until(func() -> bool: return _story.phase == FarmsteadStory.Phase.BASEMENT, 25.0)
	assert_eq(_story.phase, FarmsteadStory.Phase.BASEMENT)
	assert_true(_level.cages.has_below(1), "from outside the fence")
	assert_true(_level.cages.has_below(FRIEND), "from the barn")
	assert_ne(_level.cages.inside[1], _level.cages.inside[FRIEND], "each in a cage of their own")
	assert_almost_eq(friend.global_position.y, -2.9, 0.4)


func test_the_dead_need_no_cage() -> void:
	_player.global_position = Vector3(95.0, 0.4, 20.0)
	var friend: Player = _friend(GARAGE)
	friend.is_dead = true
	_fill_the_truck()
	_story._begin_search(FarmHunters.REST_AT)
	_story._enter(FarmsteadStory.Phase.CAPTURE)
	_story.all_parts_in.emit()
	await wait_until(func() -> bool: return _story.phase == FarmsteadStory.Phase.BASEMENT, 25.0)
	assert_eq(_story.phase, FarmsteadStory.Phase.BASEMENT)
	assert_true(_level.cages.has_below(1))
	assert_false(_level.cages.inside.has(FRIEND))
	assert_false(_level.cages.is_anybody_free(), "a dead friend cannot open: the bolt works from inside")
	assert_eq((_level.find_child("Bolt%dIn" % (_level.cages.inside[1] + 1), false, false) as RepairPoint).collision_layer, VehicleParts.LAYER)


## The death rule: the dead get up at the next checkpoint, side by side.
func test_the_dead_get_up_below_with_room_for_everybody() -> void:
	await _at(FarmsteadStory.Phase.BASEMENT)
	_player.global_position = GARAGE
	await wait_physics_frames(3)
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = 0.3
	body.height = Stance.STAND_HEIGHT
	var space: PhysicsDirectSpaceState3D = _player.get_world_3d().direct_space_state
	for slot: int in 4:
		var at: Vector3 = FarmUnderground.SPAWN_BELOW + Vector3.RIGHT * DeathDirector.SPAWN_SPACING * slot
		var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		query.shape = body
		query.collision_mask = 1
		query.transform.origin = at + Vector3.UP * (0.05 + Stance.STAND_HEIGHT / 2.0)
		var hits: Array = space.intersect_shape(query, 1).map(func(hit: Dictionary) -> String: return str(hit["collider"]))
		assert_eq(hits, [], "slot %d stands free" % slot)
		assert_false(space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN * 0.5, 1)).is_empty(), "slot %d has a floor" % slot)
		var way: PackedVector3Array = NavigationServer3D.map_get_path(_level.hunters.farmer_map, at, FarmUnderground.GRATE_FOOT, true)
		assert_false(way.is_empty())
		if not way.is_empty():
			assert_lt(way[0].distance_to(at), 0.8, "slot %d is on the way" % slot)
			assert_lt(way[way.size() - 1].distance_to(FarmUnderground.GRATE_FOOT), 1.0, "slot %d gets to the grate" % slot)


func test_what_the_dead_drop_in_a_crawl_lies_in_reach() -> void:
	await _at(FarmsteadStory.Phase.BASEMENT)
	_under.open_grate()
	_player.global_position = GARAGE
	var ring: WorldItem = _level.parts["pickup_keys"]
	var space: PhysicsDirectSpaceState3D = _player.get_world_3d().direct_space_state
	for way: AABB in _under.crawls:
		var middle: Vector3 = _floor_of(way, space)
		ring.release(middle + Vector3.UP * 0.5, Vector3.ZERO)
		await wait_seconds(0.8)
		assert_lt(ring.global_position.distance_to(middle), 0.8, "lies where it fell, %s" % middle)
		var along: Vector3 = Vector3.RIGHT if way.size.x > way.size.z else Vector3.BACK
		var is_seen: bool = false
		for side: float in [-0.9, 0.9]:
			var eye: Vector3 = middle + along * side + Vector3.UP * Stance.CROUCH_EYE
			var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye, ring.global_position + Vector3.UP * 0.05, 1)
			is_seen = is_seen or space.intersect_ray(ray).is_empty()
		assert_true(is_seen, "seen by who crawls after them, %s" % middle)


## The floor in the middle of a crawl. The box of a sloping one begins under its floor.
func _floor_of(way: AABB, space: PhysicsDirectSpaceState3D) -> Vector3:
	var from: Vector3 = Vector3(way.get_center().x, way.position.y + 0.5, way.get_center().z)
	for to: Vector3 in [Vector3.DOWN, Vector3.UP * 3.0]:
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + to, 1))
		if not hit.is_empty():
			return hit["position"]
	return from


func test_a_cage_opens_when_its_prisoner_dies() -> void:
	await _at(FarmsteadStory.Phase.BASEMENT)
	var friend: Player = _friend(Vector3(81.0, -2.85, -92.5))
	_level.cages.move_below(_player)
	var cage: int = _level.cages.inside[1]
	DeathDirector.current.kill(1)
	assert_false(DeathDirector.current.is_doomed, "the friend plays on")
	await wait_until(func() -> bool: return not _level.cages.inside.has(1), 8.0)
	assert_false(_level.cages.inside.has(1))
	assert_false(_level.cages._doors[cage].is_locked, "what they dropped can be fetched")
	assert_false(friend.is_dead)


# ---- the ways ----------------------------------------------------------------------------------------------------

func test_the_ways_open_and_out_of_them_the_key_is_wanted() -> void:
	_player.global_position = Vector3(80.5, -2.9, -90.0)
	await _at(FarmsteadStory.Phase.BASEMENT)
	assert_eq(_under.stage, UndergroundRules.Stage.OPEN)
	assert_false((_level.farm.find_child("lock_shelter_hut", true, false) as Node3D).visible)
	assert_false((_level.farm.get_node(^"ShelterDoor") as Door).is_locked)
	assert_true((_level.farm.get_node(^"BasementDoor") as Door).is_locked, "not by the stairs")
	assert_false(_under.grate_open)
	assert_false(_farmer.zones.has(&"under"), "the grate is the team's work")
	_under.open_grate()
	assert_true(_under.grate_open)
	await wait_physics_frames(20)
	assert_true(_farmer.zones.has(&"under"))
	for at: Vector3 in SteppeKit.markers(_level.farm, "farmer_ug_patrol_"):
		var way: PackedVector3Array = NavigationServer3D.map_get_path(_level.hunters.farmer_map, FarmHunters.REST_AT, at, true)
		assert_lt(way[way.size() - 1].distance_to(at), 0.8, "his round to %s" % at)
	assert_eq(_story.phase, FarmsteadStory.Phase.BASEMENT, "still below")
	_player.global_position = Vector3(97.9, 0.3, -66.0)
	await wait_physics_frames(20)
	assert_eq(_story.phase, FarmsteadStory.Phase.KEY)


## From places the monsters' paths lead to, so a crouched player gets there as well.
func test_the_second_part_of_the_diary_can_be_taken_down_there() -> void:
	_player.global_position = Vector3(80.5, -2.9, -90.0)
	await _at(FarmsteadStory.Phase.BASEMENT)
	_under.open_grate()
	await wait_physics_frames(30)
	var map: RID = _level.hunters.farmer_map
	for number: int in range(Diary.FIRST_BELOW, Diary.SHEETS + 1):
		var body: StaticBody3D = _level.papers.sheets["diary_%02d" % number]
		assert_true(body.visible)
		var good: int = 0
		for step: int in 48:
			var aside: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, step * TAU / 16.0) * (0.5 + 0.45 * floorf(step / 16.0))
			var feet: Vector3 = NavigationServer3D.map_get_closest_point(map, body.global_position + aside - Vector3.UP * 0.8)
			var way: PackedVector3Array = NavigationServer3D.map_get_path(map, FarmHunters.REST_AT, feet, true)
			if not way.is_empty() and way[way.size() - 1].distance_to(feet) < 0.5 and PaperSight.sees(body, feet + Vector3.UP * 0.75, 2.1):
				good += 1
		assert_gt(good, 0, "half %d at %s" % [number, body.global_position])


func test_a_crouched_player_fits_through_every_crawl() -> void:
	await _at(FarmsteadStory.Phase.BASEMENT)
	_under.open_grate()
	await wait_physics_frames(3)
	_player.set_physics_process(false)
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = 0.3
	body.height = Stance.CROUCH_HEIGHT
	for way: AABB in _under.crawls:
		if way.size.y > 1.2:
			continue
		var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		query.shape = body
		query.collision_mask = 1
		query.transform.origin = Vector3(way.get_center().x, way.position.y + 0.02 + Stance.CROUCH_HEIGHT / 2.0, way.get_center().z)
		assert_true(_player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty(), "free at %s" % way.get_center())


func test_he_goes_on_all_fours_through_a_crawl() -> void:
	await _at(FarmsteadStory.Phase.KEY)
	_story.set_physics_process(false)
	_player.global_position = Vector3(97.9, 0.3, -66.0)
	_under.set_physics_process(false)
	_farmer.activate(Vector3(68.5, -2.95, -60.05))
	_farmer.zones = [&"nowhere"] as Array[StringName]
	await wait_physics_frames(40)
	assert_true(_farmer.check_cage(Vector3(29.0, -3.0, -60.05), 1.0))
	await wait_until(func() -> bool: return _farmer.global_position.x < 55.0, 20.0)
	assert_true(_farmer.is_crawling(), "at %s" % _farmer.global_position)
	assert_true(_farmer.is_busy())
	assert_lt(_farmer.rig().top_height(0.0), 1.1, "no higher than the hole")
	assert_gt(_farmer._ground_speed, _player.crouch_speed)
	await wait_until(func() -> bool: return _farmer.is_checking(), 25.0)
	assert_false(_farmer.is_crawling(), "up again in his den")


## Whatever his starved body does down there (`GiantStride._jerk` throws his head about at random) and wherever he looks,
## the hat stays under the ceiling of the holes.
func test_no_jerk_of_his_lifts_the_hat_through_the_ceiling() -> void:
	await _at(FarmsteadStory.Phase.KEY)
	_farmer.set_physics_process(false)
	var rig: GiantRig = _farmer.rig() as GiantRig
	rig.set_gaunt(true)
	rig.on_all_fours = true
	for tick: int in 60:
		rig.drive(1.0 / 60.0, UndergroundRules.CRAWL_SPEED, INF)
	var most: Vector3 = GiantStride.JERKS
	for aside: float in [-1.0, 0.0, 1.0]:
		for up: float in [-1.0, 0.0, 1.0]:
			for eyes: Vector3 in [Vector3.INF, Vector3(0.0, 0.4, -6.0), Vector3(3.0, 2.5, -2.0)]:
				rig.look_at = _farmer.to_global(eyes) if eyes.is_finite() else Vector3.INF
				var top: float = 0.0
				for tick: int in 45:
					rig.stride._twitch = Vector3(most.x * up, most.y * aside, most.z * aside)
					rig.stride._twitch_left = 1.0
					rig.stride._twitch_in = 1.0
					rig.drive(1.0 / 60.0, UndergroundRules.CRAWL_SPEED, INF)
					rig.stride._process_modification_with_delta(1.0 / 60.0)
					top = maxf(top, rig.top_height(0.0))
				assert_lt(top, 1.1, "thrown %.0f %.0f, looking to %s" % [up, aside, eyes])


# ---- the key -------------------------------------------------------------------------------------------------------

func test_the_key_comes_off_only_from_behind_and_only_when_he_is_busy() -> void:
	await _at(FarmsteadStory.Phase.KEY)
	_story.set_physics_process(false)
	_farmer.set_physics_process(false)
	var pull: BeltKey = _under.belt
	assert_eq(pull.at, UndergroundRules.KeyAt.BELT)
	_player.global_position = _farmer.global_transform * Vector3(0.0, 0.1, 1.3)
	pull._on_pulled(_player)
	assert_eq(pull.at, UndergroundRules.KeyAt.BELT, "he would feel it")
	_farmer._errand = _farmer.global_position
	_player.global_position = _farmer.global_transform * Vector3(0.0, 0.1, -1.3)
	pull._on_pulled(_player)
	assert_eq(pull.at, UndergroundRules.KeyAt.BELT, "not from the front")
	_player.global_position = _farmer.global_transform * Vector3(0.0, 0.1, 1.3)
	pull._on_pulled(_player)
	assert_eq(pull.at, UndergroundRules.KeyAt.TAKEN)
	assert_true(_level.parts["pickup_keys"].state == WorldItem.State.HELD)
	assert_eq(_level.parts["pickup_keys"].holder_id, 1)


## It takes a moment with the breath held; he turns, and the hand comes back with nothing.
func test_the_key_is_worked_loose_and_not_if_he_turns() -> void:
	await _at(FarmsteadStory.Phase.KEY)
	_story.set_physics_process(false)
	_farmer.set_physics_process(false)
	_farmer._errand = _farmer.global_position
	_player.set_physics_process(false)
	_player.global_position = _farmer.global_transform * Vector3(0.0, 0.1, 1.2)
	var use: Interactable = _under.belt.get_node(_under.belt.get_path_to(_farmer.get_node(^"RingTouch/Interactable"))) as Interactable
	assert_true(use.is_breathless)
	use.set_holding(_player, true)
	await wait_seconds(UndergroundRules.KEY_SECONDS * 0.5)
	assert_eq(_under.belt.at, UndergroundRules.KeyAt.BELT, "not at once")
	assert_gt(use.progress, 0.2)
	_farmer.rotation.y += PI
	await wait_seconds(UndergroundRules.KEY_SECONDS)
	assert_eq(_under.belt.at, UndergroundRules.KeyAt.BELT, "he has turned round")
	assert_true(use.holders().is_empty())
	assert_almost_eq(use.progress, 0.0, 0.01, "nothing of it is left")
	_farmer.rotation.y -= PI
	use.set_holding(_player, true)
	await wait_seconds(UndergroundRules.KEY_SECONDS + 0.2)
	assert_eq(_under.belt.at, UndergroundRules.KeyAt.TAKEN)
	assert_eq(_level.parts["pickup_keys"].holder_id, 1)


## On all fours he is quicker than whoever creeps after him: the ring is off sooner and from a little further.
func test_the_key_can_be_pulled_off_him_as_he_crawls() -> void:
	await _at(FarmsteadStory.Phase.KEY)
	_story.set_physics_process(false)
	_farmer.set_physics_process(false)
	_farmer._errand = _farmer.global_position
	_player.set_physics_process(false)
	var use: Interactable = _farmer.get_node(^"RingTouch/Interactable") as Interactable
	_player.global_position = _farmer.global_transform * Vector3(0.0, 0.1, 2.0)
	assert_false(_under.belt.can_pull(_player), "too far off while he stands")
	_farmer.rig().stride.crawl = 1.0
	assert_eq(_farmer.rig().crawl(), 1.0)
	assert_true(_under.belt.can_pull(_player))
	await wait_physics_frames(2)
	assert_eq(use.hold_seconds, UndergroundRules.KEY_SECONDS_CRAWLING)
	# He gains 0.8 m/s on them: from a metre behind there is time enough.
	assert_gt((UndergroundRules.KEY_REACH_CRAWLING - 1.0) / 0.8, UndergroundRules.KEY_SECONDS_CRAWLING + 0.3)


## With no room for it they are told at once, and the ring hangs where it hung.
func test_a_full_backpack_is_told_before_the_pull() -> void:
	await _at(FarmsteadStory.Phase.KEY)
	_story.set_physics_process(false)
	_farmer.set_physics_process(false)
	_farmer._errand = _farmer.global_position
	_player.set_physics_process(false)
	_player.global_position = _farmer.global_transform * Vector3(0.0, 0.1, 1.2)
	var told: Array[String] = []
	_player.message_requested.connect(func(key: String) -> void: told.append(key))
	var index: int = 0
	while _player.inventory.has_room_for(_level.parts["pickup_keys"]) and index < 20:
		_player.inventory.model.add("stone%d" % index, false)
		index += 1
	var use: Interactable = _farmer.get_node(^"RingTouch/Interactable") as Interactable
	use.set_holding(_player, true)
	await wait_seconds(0.3)
	assert_has(told, "MSG_BACKPACK_FULL")
	assert_true(use.holders().is_empty())
	await wait_seconds(1.2)
	assert_almost_eq(float(_under.belt.get(&"_pulled")), 0.0, 0.01)


## The other end of a heavy thing is taken from near by; from further off one is told to come closer.
func test_the_other_end_is_taken_from_near() -> void:
	var battery: WorldItem = _level.parts["pickup_battery"]
	_player.inventory.pick_up(battery)
	var friend: Player = _friend(_player.global_position + Vector3(0.0, 0.0, -2.3))
	battery._on_interacted(friend)
	assert_eq(battery.helper_id, 0, "too far off")
	friend.global_position = _player.global_position + Vector3(0.0, 0.0, -1.8)
	battery._on_interacted(friend)
	assert_eq(battery.helper_id, FRIEND)
	friend.global_position = _player.global_position + Vector3(0.0, 0.0, -2.3)
	await wait_physics_frames(3)
	assert_eq(battery.helper_id, FRIEND, "one step does not lose it")
	friend.global_position = _player.global_position + Vector3(0.0, 0.0, -3.0)
	await wait_physics_frames(3)
	assert_eq(battery.helper_id, 0)


## On the artist's nail, not on a shelf; and there again when a checkpoint puts them back.
func test_the_keys_hang_on_their_nail() -> void:
	var keys: WorldItem = _level.parts["pickup_keys"]
	var nail: Vector3 = keys.global_position
	await wait_seconds(0.5)
	assert_almost_eq(keys.global_position, nail, Vector3.ONE * 0.001, "they do not fall")
	var saved: Dictionary = keys.get_state()
	_player.inventory.pick_up(keys)
	assert_eq(keys.state, WorldItem.State.HELD)
	keys.release(nail + Vector3(0.0, 0.3, 1.0), Vector3.ZERO)
	await wait_seconds(0.5)
	assert_lt(keys.global_position.y, nail.y, "elsewhere they fall like anything else")
	keys.set_state(saved)
	await wait_seconds(0.4)
	assert_almost_eq(keys.global_position, nail, Vector3.ONE * 0.001)


## Two carry one thing: the hands of both are under it, each at their end.
func test_two_carry_one_thing_with_their_hands_on_it() -> void:
	var battery: WorldItem = _level.parts["pickup_battery"]
	var friend: Player = _friend(_player.global_position + Vector3(0.0, 0.0, -1.4))
	friend.rotation.y = PI
	_player.inventory.pick_up(battery)
	battery._apply_helper(FRIEND)
	for tick: int in 40:
		friend.animator.update(Vector3.ZERO, false, PI, 0.0, 1.0 / 60.0)
		await wait_physics_frames(1)
	for bearer: Player in [_player, friend] as Array[Player]:
		var ends: Array[Vector3] = battery.ends_for(-1.0 if bearer == _player else 1.0)
		assert_lt(ends[0].distance_to(bearer.global_position), ends[0].distance_to((friend if bearer == _player else _player).global_position), "the near end")
		var out: PoseTargets = bearer.animator.current_targets()
		for side: int in 2:
			assert_gt(out.arm_weight[side], 0.9, "%s: both hands are at it" % bearer.name)


func test_the_key_stays_when_its_thief_dies() -> void:
	await _at(FarmsteadStory.Phase.KEY)
	_story.set_physics_process(false)
	_player.global_position = Vector3(70.0, -2.9, -60.05)
	_farmer.set_physics_process(false)
	_farmer.global_position = Vector3(70.0, -2.9, -61.3)
	_farmer.rotation.y = 0.0
	_farmer._errand = _farmer.global_position
	_under.belt._on_pulled(_player)
	var ring: WorldItem = _level.parts["pickup_keys"]
	assert_eq(ring.state, WorldItem.State.HELD)
	DeathDirector.current.kill(1)
	await wait_physics_frames(30)
	assert_eq(ring.state, WorldItem.State.IN_WORLD, "it falls where they died")
	assert_between(ring.global_position.y, -3.2, -1.5)


## Whoever dies or is caught down there loses it down there: beside the hiding place, on a floor one gets to, and never up
## through the ground in the yard.
func test_the_key_falls_where_a_friend_gets_to_it_under_the_ground_too() -> void:
	await _at(FarmsteadStory.Phase.KEY)
	await wait_seconds(0.5)
	# His own ways through the crawl: where he gets to on his hands and knees a player does too.
	var ways: RID = _story.nav_map()
	var places: Dictionary[String, Vector3] = {"crawl": CRAWL, "by the den": Vector3(70.0, -2.9, -60.05)}
	for node: Node in get_tree().get_nodes_in_group(&"hide_spots"):
		var spot: HideSpot = node as HideSpot
		if spot.global_position.y < -2.2:
			places[String(spot.name)] = spot.exit_position()
	while places.size() < 30:
		var cell: Vector3 = NavigationServer3D.map_get_random_point(ways, 1, true)
		if cell.y < -2.2 and FarmFence.is_inside(cell):
			places["way %d" % places.size()] = cell
	var fall: SoftFall = SoftFall.new(_level.get_world_3d(), get_tree(), ways)
	for called: String in places:
		var at: Vector3 = fall.floor_near(places[called])
		var off: float = NavigationServer3D.map_get_closest_point(ways, at).distance_to(at)
		gut.p("%s at %s: falls at %s, %.2f m from his ways, %s" % [called, places[called].snappedf(0.1), at.snappedf(0.1), off, FarmPlaces.name_at(at)])
		assert_between(at.y, places[called].y - 1.0, places[called].y + 0.6, called)
		assert_lt(at.distance_to(places[called]), 5.0, called)
		assert_lt(off, 0.8, called)
		assert_false(fall.is_in_a_hide(at), called)


func test_after_a_while_he_leaves_it_in_his_den() -> void:
	await _at(FarmsteadStory.Phase.KEY)
	_story.set_physics_process(false)
	_player.global_position = Vector3(97.9, 0.3, -66.0)
	_farmer.activate(Vector3(28.0, -2.95, -58.0))
	_under.belt._waited = UndergroundRules.LEAVES_KEY_AFTER
	await wait_until(func() -> bool: return _under.belt.at == UndergroundRules.KeyAt.DEN, 15.0)
	assert_eq(_under.belt.at, UndergroundRules.KeyAt.DEN)
	var ring: WorldItem = _level.parts["pickup_keys"]
	await wait_seconds(1.0)
	assert_eq(ring.state, WorldItem.State.IN_WORLD)
	assert_almost_eq(Vector2(ring.global_position.x, ring.global_position.z), Vector2(27.4, -56.0), Vector2(0.8, 0.8))
	assert_gt(ring.global_position.y, -3.1)


func test_the_key_back_in_the_lock_begins_the_start() -> void:
	await _at(FarmsteadStory.Phase.KEY)
	_level.pickup._apply_step(FarmsteadRules.Step.KEYS)
	await wait_physics_frames(20)
	assert_eq(_story.phase, FarmsteadStory.Phase.START)
	assert_eq(_under.belt.at, UndergroundRules.KeyAt.TAKEN)
	assert_eq(_under.stage, UndergroundRules.Stage.OPEN, "the ways stay open")


func test_a_checkpoint_before_the_taking_shuts_it_all_again() -> void:
	await _at(FarmsteadStory.Phase.KEY)
	_under.open_grate()
	_story.set_state({"phase": int(FarmsteadStory.Phase.SEARCH)})
	_under.set_state({"grate": false, "key": 0})
	await wait_physics_frames(20)
	assert_eq(_under.stage, UndergroundRules.Stage.SHUT)
	assert_false(_under.grate_open)
	assert_false(_farmer.is_gaunt)
	assert_false(_level.cages.in_basement)
	assert_eq(_under.belt.at, UndergroundRules.KeyAt.NOWHERE)


# ---- he shows them the key ---------------------------------------------------------------------------------------------

## The first one awake sees him come to the bars, hang the ring on his belt and go; the friends are woken for it.
func test_he_shows_the_key_to_the_first_one_awake() -> void:
	var friend: Player = _friend(GARAGE + Vector3.RIGHT)
	_fill_the_truck()
	_level.cages.in_basement = true
	for player: Player in [_player, friend] as Array[Player]:
		_level.cages.move_below(player)
	_story._begin_search(KeyShown.WAIT_AT)
	_story._enter(FarmsteadStory.Phase.BASEMENT)
	var shown: KeyShown = _under.shown
	await wait_until(func() -> bool: return shown.step == KeyShown.Step.WAITS and _farmer.is_checking(), 10.0)
	assert_eq(shown.step, KeyShown.Step.WAITS, "he stands among the sleepers")
	_level.cages.dreams.wake(1)
	assert_eq(shown.step, KeyShown.Step.COMES)
	await wait_seconds(1.2)
	assert_eq(_farmer.state, Zorka.State.PATROL, "waking on the ground is no fall that would call him elsewhere")
	assert_false(_level.cages.dreams.is_asleep(FRIEND), "the others are to see it too")
	await wait_until(func() -> bool: return shown.step == KeyShown.Step.LOOKS, KeyShown.COMES_WITHIN)
	assert_eq(shown.step, KeyShown.Step.LOOKS)
	var bars: Vector3 = _level.cages.door_at(_level.cages.inside[1])
	assert_lt(_farmer.global_position.distance_to(bars), 2.2, "at the bars of that cage")
	await wait_seconds(1.0)
	assert_almost_eq(_under.belt.in_hand, 1.0, 0.05, "the ring in his hand")
	assert_gt(_farmer.rig().show_light, 0.9)
	await wait_until(func() -> bool: return shown.step == KeyShown.Step.LEAVES, 4.0)
	await wait_seconds(KeyShown.SAID_AFTER + 0.4)
	assert_almost_eq(_under.belt.in_hand, 0.0, 0.05, "and now at his belt")
	assert_has(_story.narrator.heard, "FST_KEY_BELT")
	await wait_until(func() -> bool: return shown.is_over(), KeyShown.LEAVES_WITHIN + 1.0)
	assert_gt(_farmer.global_position.y, UndergroundRules.BELOW, "gone up the stairs")
	assert_eq(_story.phase, FarmsteadStory.Phase.BASEMENT)


## Whoever is awake can work at the bolt from inside, and it is loud: they still see the key.
func test_he_shows_the_key_though_somebody_works_at_a_bolt() -> void:
	_level.cages.in_basement = true
	_level.cages.move_below(_player)
	_story._begin_search(KeyShown.WAIT_AT)
	_story._enter(FarmsteadStory.Phase.BASEMENT)
	var shown: KeyShown = _under.shown
	await wait_until(func() -> bool: return shown.step == KeyShown.Step.WAITS and _farmer.is_checking(), 10.0)
	_level.cages.dreams.wake(1)
	for shove: int in 6:
		NoiseSystem.report(_level.cages.door_at(FarmCages.COUNT + FarmCages.BASEMENT_COUNT - 1), FarmCages.PRY_NOISE, NoiseSystem.Kind.ITEM)
		await wait_seconds(0.4)
	await wait_until(func() -> bool: return shown.step == KeyShown.Step.LOOKS, KeyShown.COMES_WITHIN)
	assert_eq(shown.step, KeyShown.Step.LOOKS)


## From the checkpoint of the basement everybody is awake and he shows nothing: Arman can be seen at once.
func test_after_the_checkpoint_of_the_basement_arman_is_seen_down_there() -> void:
	var arman: ArmanRemains = _level.arman
	_level.cages.in_basement = true
	_level.cages.move_below(_player)
	_story._begin_search(KeyShown.WAIT_AT)
	_story._enter(FarmsteadStory.Phase.BASEMENT)
	await wait_physics_frames(3)
	assert_false(bool(arman.may_be_seen.call()), "while they sleep and he comes to the bars it waits")
	var story_then: Dictionary = JSON.parse_string(JSON.stringify(_story.get_state())) as Dictionary
	var under_then: Dictionary = JSON.parse_string(JSON.stringify(_under.get_state())) as Dictionary
	_story.set_state(story_then)
	_under.set_state(under_then)
	_player.global_position = arman.global_position + Vector3(0.0, 0.15, -2.5)
	_player.set_physics_process(false)
	await wait_seconds(ArmanRemains.DRAWN_AFTER + 1.5)
	assert_eq(_story.phase, FarmsteadStory.Phase.BASEMENT)
	assert_eq(_under.shown.step, KeyShown.Step.NONE)
	assert_true(arman.was_seen)


func test_nobody_asleep_nothing_shown() -> void:
	_level.cages.in_basement = true
	_player.global_position = FarmUnderground.SPAWN_BELOW
	await _at(FarmsteadStory.Phase.BASEMENT)
	assert_eq(_under.shown.step, KeyShown.Step.NONE, "after a checkpoint they stand there awake")


func test_with_his_hands_free_one_is_told_to_wait() -> void:
	await _at(FarmsteadStory.Phase.KEY)
	watch_signals(_player)
	_farmer.set_physics_process(false)
	_farmer.global_position = Vector3(60.0, 0.1, -20.0)
	_farmer.rotation.y = 0.0
	_player.global_position = _farmer.global_position + Vector3(0.0, 0.1, 1.2)
	_under.belt._apply_loose(false)
	_under.set_physics_process(false)
	await wait_physics_frames(6)
	assert_eq(_under.belt._touch.collision_layer, 0)
	assert_signal_emitted_with_parameters(_player, "message_requested", ["FST_MSG_NOT_BUSY"])
	var told: int = get_signal_emit_count(_player, "message_requested")
	await wait_seconds(0.5)
	assert_signal_emit_count(_player, "message_requested", told, "not at every step")


func test_the_team_is_told_when_he_leaves_the_key_in_his_den() -> void:
	await _at(FarmsteadStory.Phase.KEY)
	_farmer.set_physics_process(false)
	_farmer.global_position = _under.belt._den
	watch_signals(_under.belt)
	_under.belt._leave_in_den()
	assert_signal_emitted(_under.belt, "left_in_den")
	assert_eq(_under.belt.at, UndergroundRules.KeyAt.DEN)
	assert_eq(Notebook.current.objective_key, "FST_OBJ_DEN")
	_story._talk.tick(0.1, _player.global_position)
	assert_has(_story.narrator.heard, "FST_DEN")
	_player.global_position = _under.belt._den + Vector3(0.6, 0.1, 0.0)
	_player.inventory.pick_up(_under.belt.item())
	_under.belt.tick(0.2, FarmsteadStory.Phase.KEY)
	assert_eq(_under.belt.at, UndergroundRules.KeyAt.TAKEN)
	assert_signal_emitted(_under.belt, "taken")


## The post before the cages held his round body from some places at the bars and not from others (a centimetre decides:
## each of these has held him once). He stood there for eight seconds, went on some round of his, and knocked the grate
## out from inside: the way out was open without work. Now he is out by the steel door within the time from all of them.
func test_he_goes_up_by_the_steel_door_from_wherever_he_stood_at_the_bars() -> void:
	_level.cages.in_basement = true
	_level.cages.move_below(_player)
	_story._begin_search(KeyShown.WAIT_AT)
	_story._enter(FarmsteadStory.Phase.BASEMENT)
	await wait_physics_frames(20)
	var shown: KeyShown = _under.shown
	for at: Vector2 in [Vector2(79.76, -94.2), Vector2(79.78, -94.2), Vector2(79.74, -94.15), Vector2(79.78, -94.1), Vector2(79.72, -94.05)] as Array[Vector2]:
		_farmer.drop_errand()
		_farmer._enter(Zorka.State.PATROL, 0.0)
		_farmer.global_position = Vector3(at.x, -2.999, at.y)
		_farmer.rotation.y = 0.0
		_farmer.velocity = Vector3.ZERO
		shown._leave()
		var longest: float = 0.0
		var stood: float = 0.0
		var by_the_door: bool = false
		while not shown.is_over():
			var was: Vector3 = _farmer.global_position
			await wait_physics_frames(1)
			stood = stood + 1.0 / 60.0 if shown._clock > 1.0 and was.distance_to(_farmer.global_position) < 0.002 else 0.0
			longest = maxf(longest, stood)
			by_the_door = by_the_door or _farmer.global_position.distance_to(_under._door.global_position) < 2.0
		assert_lt(longest, 0.4, "nothing holds him, from %s" % at)
		assert_gt(_farmer.global_position.y, UndergroundRules.BELOW, "he is up within the time, from %s" % at)
		assert_true(by_the_door, "by the steel door, from %s" % at)
		assert_false(_under.grate_open, "the grate still sits, from %s" % at)


## On his way up the Director wants him elsewhere, and somebody works at a bolt: they still see him go.
func test_nothing_calls_him_back_before_he_is_out() -> void:
	_level.cages.in_basement = true
	_level.cages.move_below(_player)
	_story._begin_search(KeyShown.WAIT_AT)
	_story._enter(FarmsteadStory.Phase.BASEMENT)
	var shown: KeyShown = _under.shown
	await wait_until(func() -> bool: return shown.step == KeyShown.Step.WAITS and _farmer.is_checking(), 10.0)
	_level.cages.dreams.wake(1)
	await wait_until(func() -> bool: return shown.step == KeyShown.Step.LEAVES, KeyShown.COMES_WITHIN + 4.0)
	await wait_seconds(2.0)
	_farmer.patrol_towards(Vector3(50.0, 0.6, -49.5))
	NoiseSystem.report(Vector3(75.4, -2.98, -90.7), 12.0, NoiseSystem.Kind.ITEM)
	await wait_until(func() -> bool: return shown.is_over(), KeyShown.LEAVES_WITHIN + 1.0)
	assert_gt(_farmer.global_position.y, UndergroundRules.BELOW, "gone up the stairs")
	assert_lt(shown._clock, 0.5)
	assert_false(_farmer.is_checking(), "and he does not stay there")
	assert_false(_under.grate_open)


## The own forearm was before the ring he showed: the wrist with the new tag, and the word about it, wait till he is gone.
func test_the_tag_is_looked_at_after_he_has_gone() -> void:
	_level.cages.in_basement = true
	_level.cages.move_below(_player)
	_level.cages._apply_tag(1, EarTag.Colour.YELLOW, 1, false)
	_story._begin_search(KeyShown.WAIT_AT)
	_story._enter(FarmsteadStory.Phase.BASEMENT)
	var shown: KeyShown = _under.shown
	await wait_until(func() -> bool: return shown.step == KeyShown.Step.WAITS and _farmer.is_checking(), 10.0)
	var tag: EarTag = _player.get_meta(FarmCages.TAG_META) as EarTag
	_level.cages.dreams.wake(1)
	var highest: float = 0.0
	while shown.is_on():
		await wait_physics_frames(1)
		highest = maxf(highest, tag.lifted() if shown.is_on() else 0.0)
	assert_eq(highest, 0.0, "nothing before the ring")
	assert_does_not_have(_story.narrator.heard, "FST_TAG_1")
	assert_has(_story.narrator.heard, "FST_KEY_BELT")
	await wait_seconds(EarTag.LIFT_SECONDS + 0.3)
	assert_almost_eq(tag.lifted(), 1.0, 0.01, "now it is looked at")
	await wait_until(func() -> bool: return _story.narrator.heard.has("FST_TAG_1"), 20.0)
	assert_has(_story.narrator.heard, "FST_TAG_1")
