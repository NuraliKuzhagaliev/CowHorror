extends GutTest
## Flat tyres: thorns let the air out, the bike rolls to a stop; held for six seconds the tape goes round and the pump
## fills them.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const STEP: float = 1.0 / 60.0


func _bike(node_name: String = "Bike1") -> Vehicle:
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = node_name
	add_child_autofree(bike)
	return bike


func _look(bike: Vehicle) -> HeroBike:
	return bike.tyres.look


func _seen(bike: Vehicle, pattern: String) -> bool:
	return (_look(bike).find_child(pattern, true, false) as Node3D).visible


func test_each_bike_of_the_team_has_its_own_colour() -> void:
	assert_eq(HeroBike.colour_by_name("Bike0"), HeroBike.Colour.RED)
	assert_eq(HeroBike.colour_by_name("Bike3"), HeroBike.Colour.YELLOW)
	assert_eq(HeroBike.colour_by_name("Bike4"), HeroBike.Colour.RED, "Arman's white one is nobody else's")
	assert_eq(HeroBike.colour_by_name("Bike"), HeroBike.Colour.RED)


func test_the_look_has_the_nodes_the_game_animates() -> void:
	var bike: Vehicle = _bike()
	for part: String in ["Front", "Body", "WheelF", "WheelR"]:
		assert_not_null(bike.find_child(part, true, false), part)
	assert_not_null(bike.lamp, "our lamp stays")
	var front: Node3D = bike.find_child("WheelF", true, false) as Node3D
	assert_lt(front.global_position.z, -0.4, "the front wheel is ahead (-Z)")


func _player_beside(bike: Vehicle) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	player.set_physics_process(false)
	player.global_position = bike.global_position + Vector3(0.8, 0.0, 0.5)
	return player


## The host's steps by hand: the hold, and what is seen of it.
func _run(bike: Vehicle, seconds: float) -> void:
	for step: int in ceili(seconds / STEP):
		bike.tyres.interactable()._physics_process(STEP)
		bike.tyres._physics_process(STEP)
		bike.tyres.motion._process(STEP)
		bike.tyres._process(STEP)


func test_six_seconds_of_one_hold_mend_it() -> void:
	var bike: Vehicle = _bike()
	var player: Player = _player_beside(bike)
	assert_eq(bike.tyres.state, BikeTyres.State.WHOLE)
	assert_eq(bike.tyres.collision_layer, 0, "nothing to hold on a whole bike")
	bike.tyres.puncture()
	assert_true(bike.tyres.is_flat())
	assert_true(_seen(bike, "*_tire_front_flat"))
	assert_false(_seen(bike, "*_tire_front"))
	assert_false(_seen(bike, "*_patch_rear"))
	assert_eq(bike.tyres.interactable().prompt_key, "PROMPT_TYRE_TAPE")
	var wheel: DoorHandle = bike.tyres.interactable().grip
	bike.tyres.interactable().set_holding(player, true)
	_run(bike, 2.8)
	assert_eq(bike.tyres.state, BikeTyres.State.FLAT)
	assert_true(_seen(bike, "*_patch_rear"), "the tape is seen before it is all on")
	_run(bike, 0.4)
	assert_eq(bike.tyres.state, BikeTyres.State.TAPED, "the hand goes on with the pump without letting go")
	assert_eq(bike.tyres.interactable().prompt_key, "PROMPT_TYRE_PUMP")
	assert_ne(bike.tyres.interactable().grip, wheel, "at the handle of the pump")
	assert_true(_seen(bike, "*_patch_front"))
	_run(bike, 2.6)
	assert_true(bike.tyres.is_flat(), "not before six seconds")
	_run(bike, 0.4)
	assert_eq(bike.tyres.state, BikeTyres.State.MENDED)
	assert_false(bike.tyres.is_flat())
	assert_true(_seen(bike, "*_tire_front"))
	assert_eq(bike.tyres.done(), 1.0)
	bike.tyres.puncture()
	assert_eq(bike.tyres.state, BikeTyres.State.MENDED, "a mended tyre holds")


func test_what_is_done_stays_done_when_the_hand_lets_go() -> void:
	var bike: Vehicle = _bike()
	var player: Player = _player_beside(bike)
	bike.tyres.puncture()
	bike.tyres.interactable().set_holding(player, true)
	_run(bike, 4.0)
	bike.tyres.interactable().set_holding(player, false)
	_run(bike, 5.0)
	assert_almost_eq(bike.tyres.done(), 4.0 / 6.0, 0.02)
	bike.tyres.interactable().set_holding(player, true)
	_run(bike, 2.1)
	assert_eq(bike.tyres.state, BikeTyres.State.MENDED)


func test_two_are_twice_as_quick() -> void:
	var bike: Vehicle = _bike()
	var friend: Player = PLAYER.instantiate() as Player
	friend.name = "2"
	friend.set_multiplayer_authority(2)
	add_child_autofree(friend)
	friend.set_physics_process(false)
	friend.global_position = bike.global_position + Vector3(-0.8, 0.0, 0.5)
	bike.tyres.puncture()
	bike.tyres.interactable().set_holding(_player_beside(bike), true)
	bike.tyres.interactable().set_holding(friend, true)
	_run(bike, 2.8)
	assert_true(bike.tyres.is_flat())
	_run(bike, 0.4)
	assert_eq(bike.tyres.state, BikeTyres.State.MENDED)


func test_the_state_is_saved_with_the_bike() -> void:
	var bike: Vehicle = _bike()
	bike.tyres.set_to(BikeTyres.State.TAPED)
	assert_eq(bike.tyres.done(), BikeTyres.TAPE_SHARE, "only the pump is left")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(bike.get_state())) as Dictionary
	bike.tyres.set_to(BikeTyres.State.MENDED)
	bike.set_state(saved)
	assert_eq(bike.tyres.state, BikeTyres.State.TAPED)
	bike.tyres.set_to(BikeTyres.State.FLAT)
	assert_eq(bike.tyres.done(), 0.0)


## The repair of older saves had thorns to pull and tape to melt on.
func test_the_numbers_of_older_saves_still_load() -> void:
	for number: Array in [[0, "WHOLE"], [1, "FLAT"], [2, "TAPED"], [3, "TAPED"], [4, "MENDED"], [5, "FLAT"], [99, "WHOLE"], ["junk", "WHOLE"], [null, "WHOLE"]]:
		assert_eq(BikeTyres.state_from(number[0]), BikeTyres.State[number[1]], str(number))
	assert_eq(BikeTyres.state_from(3.0), BikeTyres.State.TAPED, "JSON knows only floats")


func test_a_flat_bike_rolls_out_and_cannot_be_ridden() -> void:
	var bike: Vehicle = _bike()
	bike.tyres.puncture()
	bike.speed = 6.0
	var frames: int = 0
	while bike.speed > 0.05 and frames < 400:
		bike._simulate(1.0 / 60.0)
		frames += 1
	assert_between(frames / 60.0, 2.0, 3.5, "it rolls on a little, then stands")
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	add_child_autofree(player)
	bike._on_interacted(player)
	assert_eq(bike.driver(), 0)

