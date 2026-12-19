extends GutTest
## Nobody ever sees the cow come into the world or leave it (docs/COW_VOICE.md): the view of every player and what stands
## in between, the walk in and the walk off, and a place change. Checked on every physics frame while she comes and goes.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _team: Array[Player] = []
var _cow: N1Zorka
var _stage: CowStage
## Places where she appeared or vanished in somebody's view.
var _caught: PackedStringArray = []


func before_each() -> void:
	_team.clear()
	_caught.clear()
	_box(Vector3(0.0, -0.5, 0.0), Vector3(500.0, 1.0, 500.0))
	for index: int in 2:
		var player: Player = PLAYER.instantiate() as Player
		player.name = str(index + 1)
		add_child_autofree(player)
		player.global_position = Vector3(3.0 * index, 0.05, 0.0)
		_team.append(player)
	_cow = N1Zorka.new()
	_cow.name = "Cow"
	add_child_autofree(_cow)
	_cow.global_position = Vector3(0.0, 0.1, 200.0)
	_cow.go_away()
	_stage = CowStage.new(_cow, _apply)
	await wait_physics_frames(3)


func _box(at: Vector3, size: Vector3, called: String = "Box") -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = called
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	add_child_autofree(body)


func _apply(shown: bool, at: Vector3, _yaw: float) -> void:
	if _stage.is_watched(_team, at):
		_caught.append("%s at %s" % ["shown" if shown else "hidden", at])
	_cow.visible = shown


func _look(player: int, towards: Vector3) -> void:
	_team[player].look_at(Vector3(towards.x, _team[player].global_position.y, towards.z), Vector3.UP)
	_team[player].reset_physics_interpolation()


func _run(seconds: float, until: CowStage.Phase) -> void:
	# The same steps of the world, four times as fast.
	var ticks: int = Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = ticks * 4
	Engine.time_scale = 4.0
	var step: float = 1.0 / ticks
	for _i: int in int(seconds / step):
		if _stage.phase == until:
			break
		await get_tree().physics_frame
		_stage.tick(step, _team)
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = ticks


func test_one_pair_of_eyes_in_the_team_is_enough() -> void:
	var place: Vector3 = Vector3(0.0, 0.1, -30.0)
	_look(0, Vector3(0.0, 0.0, 30.0))
	_look(1, Vector3(0.0, 0.0, 30.0))
	await wait_process_frames(2)
	assert_false(_stage.is_watched(_team, place), "both look the other way")
	_look(1, place)
	await wait_process_frames(2)
	assert_true(_stage.is_watched(_team, place), "the second one sees her")


func test_the_edge_of_the_screen_counts_as_seen() -> void:
	_look(0, Vector3(0.0, 0.0, -30.0))
	_look(1, Vector3(0.0, 0.0, -30.0))
	await wait_process_frames(2)
	assert_true(_stage.is_watched(_team, Vector3(26.0, 0.1, -16.0)), "58 degrees to the side")
	assert_false(_stage.is_watched(_team, Vector3(0.0, 0.1, 30.0)))
	assert_false(_stage.is_watched(_team, Vector3(0.0, 0.1, -200.0)), "farther than the night lets them see")


func test_a_wall_hides_her_a_fence_post_does_not() -> void:
	for player: int in 2:
		_look(player, Vector3(0.0, 0.0, -30.0))
	_box(Vector3(0.0, 1.0, -15.0), Vector3(0.2, 2.0, 0.2))
	await wait_physics_frames(2)
	assert_true(_stage.is_watched(_team, Vector3(0.0, 0.1, -30.0)))
	_box(Vector3(0.0, 2.0, -20.0), Vector3(20.0, 4.0, 0.5))
	await wait_physics_frames(2)
	assert_false(_stage.is_watched(_team, Vector3(0.0, 0.1, -30.0)))


func test_where_nobody_looks_she_stands_at_once() -> void:
	for player: int in 2:
		_look(player, Vector3(0.0, 0.0, 30.0))
	await wait_process_frames(2)
	_stage.appear(Vector3(0.0, 0.0, -25.0), Vector3.ZERO)
	_stage.tick(0.02, _team)
	assert_true(_cow.visible)
	assert_almost_eq(_cow.global_position.z, -25.0, 0.1)
	assert_eq(_caught.size(), 0, "; ".join(_caught))


func test_a_watched_place_is_reached_on_foot_out_of_the_dark() -> void:
	var place: Vector3 = Vector3(0.0, 0.0, -30.0)
	for player: int in 2:
		_look(player, place)
	await wait_process_frames(2)
	_stage.appear(place, Vector3.ZERO, CowStage.RUN)
	_stage.tick(0.02, _team)
	assert_eq(_stage.phase, CowStage.Phase.COMING)
	assert_gt(_cow.global_position.distance_to(place), 12.0, "not where they look")
	await _run(12.0, CowStage.Phase.SHOWN)
	assert_lt(_cow.global_position.distance_to(place), 2.0)
	assert_eq(_caught.size(), 0, "; ".join(_caught))


func test_looked_at_she_walks_off_and_is_gone_only_out_of_sight() -> void:
	for player: int in 2:
		_look(player, Vector3(0.0, 0.0, 30.0))
	await wait_process_frames(2)
	_stage.cut_to(Vector3(0.0, 0.0, -40.0), Vector3.ZERO)
	for player: int in 2:
		_look(player, Vector3(0.0, 0.0, -40.0))
	await wait_process_frames(2)
	_stage.leave()
	_stage.tick(1.0, _team)
	assert_true(_cow.visible, "they look: she stays in the world")
	await _run(20.0, CowStage.Phase.GONE)
	assert_eq(_stage.phase, CowStage.Phase.GONE)
	assert_false(_cow.visible)
	assert_eq(_caught.size(), 0, "; ".join(_caught))
	assert_eq(_cow.state, Zorka.State.PATROL, "making off is no hunt")


func test_when_all_have_turned_away_she_is_gone() -> void:
	_stage.cut_to(Vector3(0.0, 0.0, -30.0), Vector3.ZERO)
	_caught.clear()
	for player: int in 2:
		_look(player, Vector3(0.0, 0.0, 30.0))
	await wait_process_frames(2)
	_stage.leave()
	_stage.tick(0.1, _team)
	assert_true(_cow.visible, "a moment of grace for the views of the others")
	for step: int in 5:
		_stage.tick(0.1, _team)
	assert_false(_cow.visible)
	assert_eq(_caught.size(), 0)


func test_all_four_sides_watched_and_still_nobody_sees_it_happen() -> void:
	_look(0, Vector3(0.0, 0.0, -30.0))
	_look(1, Vector3(3.0, 0.0, 30.0))
	await wait_process_frames(2)
	_stage.appear(Vector3(0.0, 0.0, -30.0), Vector3.ZERO, CowStage.RUN)
	await _run(15.0, CowStage.Phase.SHOWN)
	_stage.appear(Vector3(3.0, 0.0, 40.0), Vector3.ZERO, CowStage.RUN)
	await _run(1.0, CowStage.Phase.SHOWN)
	await _run(40.0, CowStage.Phase.SHOWN)
	assert_eq(_caught.size(), 0, "; ".join(_caught))
	_stage.leave()
	await _run(40.0, CowStage.Phase.GONE)
	assert_eq(_caught.size(), 0, "; ".join(_caught))


func test_she_never_comes_out_of_the_air_beside_somebody() -> void:
	for player: int in 2:
		_look(player, Vector3(0.0, 0.0, 30.0))
	await wait_process_frames(2)
	_stage.appear(Vector3(0.0, 0.0, -3.0), Vector3.ZERO)
	_stage.tick(0.02, _team)
	assert_true(_cow.visible)
	assert_gt(_cow.global_position.distance_to(_team[0].global_position), CowStage.MIN_GAP - 0.5)


func test_the_corn_hides_her_across_the_rows_soon_and_along_them_late() -> void:
	var eye: Vector3 = Vector3(76.0, 1.6, 26.0)
	assert_true(FarmHunters.hidden_by_corn(eye, Vector3(98.0, 1.5, 26.0)), "22 m along the rows")
	assert_false(FarmHunters.hidden_by_corn(eye, Vector3(88.0, 1.5, 26.0)), "12 m along the rows the torch still finds her")
	assert_true(FarmHunters.hidden_by_corn(eye, Vector3(84.5, 1.5, 34.5)), "12 m across them")
	assert_false(FarmHunters.hidden_by_corn(eye, Vector3(82.0, 1.5, 26.0)), "six metres")
	assert_false(FarmHunters.hidden_by_corn(Vector3(76.0, 1.6, -60.0), Vector3(90.0, 1.5, -60.0)), "in the yard")


func test_her_round_goes_along_the_whole_fence() -> void:
	var ring: Rect2 = Rect2(-10.0, -10.0, 40.0, 20.0)
	assert_eq(FarmHunters.ring_length(ring), 120.0)
	assert_eq(FarmHunters.ring_point(ring, 0.0), Vector2(-10.0, -10.0))
	assert_eq(FarmHunters.ring_point(ring, 50.0), Vector2(30.0, 0.0))
	assert_eq(FarmHunters.ring_point(ring, 80.0), Vector2(10.0, 10.0))
	assert_eq(FarmHunters.ring_point(ring, 110.0), Vector2(-10.0, 0.0))
	assert_almost_eq(FarmHunters.ring_distance(ring, Vector2(29.0, 0.0)), 50.0, 1.0)


## A guardrail stands along the road: she leaps over it, coming or going.
func test_she_leaps_over_a_guardrail() -> void:
	_box(Vector3(0.0, 0.4, -20.0), Vector3(60.0, 0.8, 0.2))
	_cow.place(Vector3(0.0, 0.1, -30.0), PI)
	_cow.can_vault = true
	_cow.drive_to(Vector3(0.0, 0.0, -8.0), 13.0)
	var highest: float = 0.0
	for _i: int in 150:
		await wait_physics_frames(1)
		highest = maxf(highest, _cow.global_position.y)
		if _cow.global_position.z > -10.0:
			break
	assert_gt(_cow.global_position.z, -12.0, "on the other side")
	assert_between(highest, 0.8, 2.0)


func test_she_does_not_leap_over_a_wall() -> void:
	_box(Vector3(0.0, 2.0, -20.0), Vector3(60.0, 4.0, 0.2))
	_cow.place(Vector3(0.0, 0.1, -25.0), PI)
	_cow.can_vault = true
	_cow.drive_to(Vector3(0.0, 0.0, -8.0), 13.0)
	await wait_seconds(1.2)
	assert_lt(_cow.global_position.z, -20.0)


func test_the_invisible_walls_of_a_map_hide_nothing() -> void:
	for player: int in 2:
		_look(player, Vector3(0.0, 0.0, -30.0))
	_box(Vector3(0.0, 2.0, -15.0), Vector3(60.0, 4.0, 0.5), "loc03_herd_barrier")
	await wait_physics_frames(2)
	assert_true(_stage.is_watched(_team, Vector3(0.0, 0.1, -30.0)))
