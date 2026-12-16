extends GutTest
## The end of chapter 1: the cow under the lamp, being caught starts it again, her block turns the team off the
## road, and the corn ends the chapter. The way there is open for a rider.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _chase: RoadChase
var _player: Player


func before_all() -> void:
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	await wait_physics_frames(6)
	_chase = _level.story.chase
	_level.story.set_physics_process(false)
	_level.set_physics_process(false)


func after_all() -> void:
	_player.free()
	_level.free()


func _put(model: Vector3) -> void:
	_player.global_position = RiversideKit.to_world(model) + Vector3.UP * 0.2
	_player.velocity = Vector3.ZERO


func _wait_stage(stage: RoadChase.Stage, seconds: float) -> void:
	for tick: int in int(seconds * 60.0):
		if _chase.stage == stage:
			return
		await wait_physics_frames(1)


## Along the road, round the turn, up the dirt track and through the corn: nothing solid stands in the way.
func test_the_way_of_the_chase_is_open() -> void:
	var way: PackedVector3Array = _level.story.on_ground(PackedVector3Array([
		RoadChase.WAIT_SPOT, Vector3(1800.0, 0.1, 80.0), Vector3(1850.0, 0.1, 74.0), Vector3(1878.4, 0.1, 68.8),
		Vector3(1884.0, 0.1, 86.0)]) + RoadChase.GUIDES)
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	var skip: Array[RID] = [_player.get_rid(), _chase.cow.get_rid()]
	for node: Node in _level.find_children("Bike*", "", false, false):
		skip.append((node as CollisionObject3D).get_rid())
	var hits: PackedStringArray = []
	for index: int in way.size() - 1:
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			way[index] + Vector3.UP * 0.8, way[index + 1] + Vector3.UP * 0.8, 1)
		query.exclude = skip
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty():
			hits.append("%s %s" % [RoadChase.to_model(hit["position"]), (hit["collider"] as Node).name])
	assert_eq(hits.size(), 0, "; ".join(hits.slice(0, 6)))


func test_standing_there_she_comes_and_catches_and_it_starts_again() -> void:
	_put(RoadChase.WAIT_SPOT)
	_chase.begin()
	await wait_physics_frames(10)
	assert_eq(_chase.stage, RoadChase.Stage.SEEN)
	assert_true(_chase.cow.visible, "she stands under the lamp")
	_chase.stage_time = RoadChase.PATIENCE
	await _wait_stage(RoadChase.Stage.CAUGHT, 30.0)
	assert_eq(_chase.stage, RoadChase.Stage.CAUGHT, "she came and caught")
	await _wait_stage(RoadChase.Stage.SEEN, 8.0)
	assert_eq(_chase.stage, RoadChase.Stage.SEEN, "it starts again")
	assert_lt(RoadChase.to_model(_player.global_position).distance_to(RoadChase.WAIT_SPOT), 4.0, "back by the tree")


func test_off_the_road_and_into_the_corn_to_the_end() -> void:
	_chase.begin()
	_put(Vector3(1760.0, 0.1, 80.0))
	await _wait_stage(RoadChase.Stage.FOLLOW, 2.0)
	_put(Vector3(1840.0, 0.1, 75.0))
	await _wait_stage(RoadChase.Stage.BLOCK, 2.0)
	assert_eq(_chase.stage, RoadChase.Stage.BLOCK)
	assert_lt(RoadChase.to_model(_chase.cow.global_position).distance_to(RoadChase.BLOCK_SPOT), 2.0, "she is ahead")
	_put(Vector3(1884.0, 0.1, 90.0))
	await _wait_stage(RoadChase.Stage.OFF_ROAD, 2.0)
	_put(Vector3(1893.0, 0.1, 106.0))
	await _wait_stage(RoadChase.Stage.CORN, 2.0)
	_put(Vector3(1903.0, 0.1, 122.0))
	await wait_physics_frames(5)
	assert_true(_chase.cow.visible, "she does not vanish: she waits where they went in")
	_put(Vector3(1914.0, 0.3, 153.0))
	await _wait_stage(RoadChase.Stage.ENDED, 2.0)
	assert_eq(_chase.stage, RoadChase.Stage.ENDED)
	for key: String in ["FR_COW", "FR_RUN", "FR_AHEAD"]:
		assert_has(_level.story.narrator.heard, key)


func test_she_is_faster_than_a_runner_and_slower_than_a_near_bike() -> void:
	var top: float = (_level.get_node(^"Bike0") as Vehicle).max_speed
	assert_gt(RoadChase.speed_for(5.0, top), _player.sprint_speed)
	assert_lt(RoadChase.speed_for(5.0, top), top)
	assert_gt(RoadChase.speed_for(60.0, top), top)


## With the session's directors there (as in the game) her catch is the kill scene, and afterwards everybody is alive
## by the tree again with nothing left lying.
func test_the_catch_plays_the_kill_scene() -> void:
	var deaths: DeathDirector = add_child_autofree(DeathDirector.new()) as DeathDirector
	var director: KillDirector = add_child_autofree(KillDirector.new()) as KillDirector
	watch_signals(deaths)
	_put(RoadChase.WAIT_SPOT)
	_chase.begin()
	await wait_physics_frames(5)
	_chase.stage_time = RoadChase.PATIENCE
	await _wait_stage(RoadChase.Stage.CAUGHT, 30.0)
	await wait_seconds(1.0)
	assert_true(director.is_running_for(1), "the kill scene plays")
	assert_false((_player.get_node(^"%Body") as Node3D).visible, "the scene has the victim")
	await _wait_stage(RoadChase.Stage.SEEN, RoadChase.SCENE_LIMIT)
	assert_eq(_chase.stage, RoadChase.Stage.SEEN, "it starts again")
	await wait_seconds(0.5)
	assert_false(_player.is_dead)
	assert_false(_player.input_locked)
	assert_true((_player.get_node(^"%Body") as Node3D).visible, "the body is back")
	assert_eq(KillRemains.ensure_in(_level).entries.size(), 0, "no corpse left behind")
	assert_signal_not_emitted(deaths, "restart_requested")
	assert_false(deaths.is_doomed)
