extends GutTest
## A game saved after the first time skip goes on at night on the second map, and a player who blocks the toilet is put out.

var _level: Node3D
var _story: RiversideStory
var _player: Player


func before_each() -> void:
	_level = add_child_autofree(load("res://levels/riverside_road/riverside_road.tscn").instantiate())
	_story = _level.get(&"story") as RiversideStory
	_player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	_player.name = "1"
	_player.position = _level.get(&"spawn_point")
	add_child_autofree(_player)
	await wait_physics_frames(4)


func test_a_saved_game_goes_on_after_the_time_skip() -> void:
	_story.set_state({"phase": float(RiversideStory.Phase.FAR_RIDE)})
	await wait_seconds(2.0)
	assert_true(_level.get(&"is_night"))
	assert_eq(_story.phase, RiversideStory.Phase.FAR_RIDE)
	assert_not_null(Vehicle.of_peer(1, get_tree()), "in the saddle")
	assert_lt(_player.global_position.distance_to(RiversideKit.to_world(RiversideKit.FAR_SPAWN_LOCAL)), 25.0)


## Saved at the till: the shop is paid for and open, the cashier stands at his place and Arman goes to the toilet.
func test_a_game_saved_at_the_till_goes_on_there() -> void:
	_story.set_state({"phase": float(RiversideStory.Phase.TO_DOOR)})
	await wait_seconds(1.0)
	assert_true(_level.get(&"is_night"))
	assert_eq(_story.phase, RiversideStory.Phase.TO_DOOR)
	assert_true(_story.cashier.is_at_counter and _story.cashier.figure.visible)
	assert_false(_story.shop_door.is_locked)
	assert_false(_story.friend.is_riding)
	assert_true(_player.is_on_floor(), "they stand in the yard")
	assert_lt(_player.global_position.distance_to(RiversideKit.to_world(RiversideStory.PARKING)), 14.0)


func test_a_save_from_the_first_ride_starts_the_level() -> void:
	_story.set_state({"phase": int(RiversideStory.Phase.RIDE)})
	assert_eq(_story.phase, RiversideStory.Phase.GATHER)


func test_who_stays_in_the_toilet_is_put_outside() -> void:
	var room: Vector2 = RiversideStory.TOILET.get_center()
	_player.set_physics_process(false)
	_player.global_position = RiversideKit.to_world(Vector3(room.x, 9.3, room.y))
	assert_true(_story.is_in_toilet(_player.global_position))
	_story._at_door(RiversideStory.BUSY_LIMIT + 0.1)
	assert_false(_story.is_in_toilet(_player.global_position))
