extends GutTest
## MA-30 lit areas, MA-31 the farmer's flare reaction, MA-33 the "recently ignored" input.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _noise: NoiseSystem
var _deaths: DeathDirector
var _player: Player


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	ground.collision_layer = 1
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(100.0, 1.0, 100.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_noise = add_child_autofree(NoiseSystem.new())
	_deaths = add_child_autofree(DeathDirector.new())
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = Vector3(0.0, 0.05, 15.0)
	add_child_autofree(_player)
	await wait_physics_frames(3)


func _candidate_of(monster: Zorka) -> Dictionary:
	var list: Array[Dictionary] = monster._candidates()
	assert_eq(list.size(), 1)
	return list[0]


func test_a_lit_area_makes_a_player_lit_without_a_flashlight() -> void:
	var cow: Zorka = Zorka.new()
	add_child_autofree(cow)
	await wait_physics_frames(2)
	assert_eq(_candidate_of(cow)["in_light"], 0.0)
	var area: LitArea = LitArea.new()
	area.size = Vector3(10.0, 4.0, 10.0)
	area.position = Vector3(0.0, 1.0, 15.0)
	add_child_autofree(area)
	assert_eq(_candidate_of(cow)["in_light"], 1.0)
	assert_false(LitArea.any_contains(get_tree(), Vector3(0.0, 1.0, 40.0)))


func test_the_cow_sees_a_lit_player_at_fifteen_metres_but_not_a_dark_one() -> void:
	var cow: Zorka = Zorka.new()
	add_child_autofree(cow)
	assert_false(cow.sees_player(Vector3(0.0, 0.0, -15.0), false, false))
	assert_true(cow.sees_player(Vector3(0.0, 0.0, -15.0), true, false))


func test_a_flare_covers_the_farmers_eyes_for_three_seconds_then_he_hurries_ten() -> void:
	var farmer: Farmer = Farmer.new()
	add_child_autofree(farmer)
	farmer.on_stunned(Zorka.STUN_SECONDS)
	assert_eq(farmer.state, Zorka.State.STUNNED)
	assert_almost_eq(farmer._timer, 3.0, 0.01)
	farmer._timer = 0.0
	farmer._think([], 0.0)
	assert_eq(farmer.state, Zorka.State.INVESTIGATE, "he does not flee")
	assert_almost_eq(farmer._timer, Farmer.HURRY_SECONDS, 0.01)
	assert_gt(farmer._hurry_until, farmer._clock)
	farmer.on_stunned(5.0)
	assert_ne(farmer.state, Zorka.State.STUNNED, "immune after the flare")


func test_the_cow_still_flees_after_a_flare() -> void:
	var cow: Zorka = Zorka.new()
	add_child_autofree(cow)
	cow.on_stunned(0.1)
	cow._timer = 0.0
	cow._think([], 0.0)
	assert_eq(cow.state, Zorka.State.FLEE)


func test_a_player_the_director_left_alone_scores_higher() -> void:
	var director: MonsterDirector = add_child_autofree(MonsterDirector.new())
	assert_eq(director.ignored_of(1), 1.0, "never pressed")
	director._last_pressed[1] = director._clock
	assert_eq(director.ignored_of(1), 0.0)
	director._clock += 30.0
	assert_almost_eq(director.ignored_of(1), 0.5, 0.01)
	var cow: Zorka = Zorka.new()
	add_child_autofree(cow)
	await wait_physics_frames(2)
	assert_almost_eq(float(_candidate_of(cow)["ignored"]), director.ignored_of(1), 0.01)
