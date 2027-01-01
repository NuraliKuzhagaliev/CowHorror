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


## Somebody in there holds nobody up: he asks them out, then puts up with them, and what comes in at the window comes to both.
func test_who_stays_in_the_toilet_sees_it_with_him() -> void:
	var room: Vector2 = RiversideStory.TOILET.get_center()
	_player.set_physics_process(false)
	_player.global_position = RiversideKit.to_world(Vector3(room.x, 9.3, room.y))
	assert_true(_story.is_in_toilet(_player.global_position))
	_story.set_physics_process(false)
	_story._at_door(0.1)
	assert_has(_story.narrator.heard, "FR_BUSY")
	assert_true(_story._is_kept_out(0.1))
	assert_false(_story._is_kept_out(RiversideStory.PUTS_UP_AFTER))
	_story.scare.skip()
	var door: Door = _level.get_node(RiversideStory.DOOR_PATH) as Door
	door.swing(true, _player.global_position, 0.0)
	_story._way_out = _story.on_ground(RiversideStory.WAY_IN)
	_story.friend.place(RiversideKit.to_world(RiversideStory.WAY_IN[RiversideStory.AT_DOOR_INDEX + 1]), 0.0)
	_story.friend.halt()
	_story._enter(RiversideStory.Phase.GOING_IN)
	_story._going_in(0.05)
	assert_true(door.says_nothing, "no key for whoever is in there")
	for step: int in 400:
		if _story.phase != RiversideStory.Phase.GOING_IN:
			break
		_story._going_in(0.05)
		_story.talk.tick(0.05, _player.global_position)
	assert_eq(_story.phase, RiversideStory.Phase.INSIDE)
	assert_eq(Array(_story._witnesses), [1])
	assert_true(door.is_locked and not door.is_open)
	assert_has(_story.narrator.heard, "WC_STAY")
	assert_true(_story.is_in_toilet(_player.global_position), "nobody is taken out of there")
	_story._scare()
	assert_true(door.is_open)
	assert_false(door.says_nothing)
	_story._enter(RiversideStory.Phase.CHECK)
	_story._tell(Graybox.players(get_tree()), 0.05)
	assert_eq(_story.phase, RiversideStory.Phase.LEAVE, "nobody is sent to look")
	_story.talk.tick(0.05, _player.global_position)
	assert_has(_story.narrator.heard, "WC_SAW_ASK")


## Whoever listens at the door when it flies open is pushed off it.
func test_the_door_sends_whoever_stands_before_it() -> void:
	var door: Door = _level.get_node(RiversideStory.DOOR_PATH) as Door
	var out: Vector3 = RiversideKit.to_world(RiversideStory.WAY_IN[RiversideStory.AT_DOOR_INDEX])
	_player.global_position = Vector3(door.middle().x, out.y + 0.1, door.middle().z).move_toward(out, 0.5)
	await wait_physics_frames(3)
	_story._send_them_from(door)
	await wait_physics_frames(1)
	var away: Vector3 = (out - door.middle()) * Vector3(1.0, 0.0, 1.0)
	assert_gt(_player.velocity.dot(away.normalized()), 1.0)
