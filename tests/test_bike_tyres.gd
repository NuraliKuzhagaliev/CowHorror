extends GutTest
## Flat tyres: thorns let the air out, the bike rolls to a stop, three held steps mend it, two are twice as quick.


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


func test_thorns_flatten_and_three_steps_mend() -> void:
	var bike: Vehicle = _bike()
	assert_eq(bike.tyres.state, BikeTyres.State.WHOLE)
	assert_eq(bike.tyres.collision_layer, 0, "nothing to hold on a whole bike")
	bike.tyres.puncture()
	assert_true(bike.tyres.is_flat())
	assert_true(_seen(bike, "*_tire_front_flat"))
	assert_false(_seen(bike, "*_tire_front"))
	assert_false(_seen(bike, "*_patch_rear"))
	var prompts: Array[String] = []
	for step: int in 3:
		prompts.append(bike.tyres.interactable().prompt_key)
		bike.tyres.completed.emit(null)
		assert_true(_seen(bike, "*_patch_rear"), "the tape stays on")
	assert_eq(prompts, ["PROMPT_TYRE_TAPE", "PROMPT_TYRE_LIGHTER", "PROMPT_TYRE_PUMP"] as Array[String])
	assert_eq(bike.tyres.state, BikeTyres.State.MENDED)
	assert_false(bike.tyres.is_flat())
	assert_true(_seen(bike, "*_tire_front"))
	bike.tyres.puncture()
	assert_eq(bike.tyres.state, BikeTyres.State.MENDED, "a mended tyre holds")


func test_the_lighter_burns_at_the_tape_and_only_then() -> void:
	var bike: Vehicle = _bike()
	bike.tyres.puncture()
	bike.tyres.interactable().progress = 0.4
	bike.tyres.motion._process(0.1)
	bike.tyres._process(0.1)
	assert_null(bike.tyres.get_node_or_null(^"Hold/LighterFlame"), "the tape first")
	bike.tyres.set_to(BikeTyres.State.TAPED)
	bike.tyres.interactable().progress = 0.4
	bike.tyres.motion._process(0.1)
	bike.tyres._process(0.1)
	assert_true((bike.tyres.get_node(^"Hold/LighterFlame") as Node3D).visible)
	bike.tyres.set_to(BikeTyres.State.SEALED)
	bike.tyres.interactable().progress = 0.4
	bike.tyres.motion._process(0.1)
	bike.tyres._process(0.1)
	assert_false((bike.tyres.get_node(^"Hold/LighterFlame") as Node3D).visible)
	assert_almost_eq(bike.tyres.done(), 2.0 / 3.0, 0.001)
	var all: float = 0.0
	for state: BikeTyres.State in BikeTyres.SECONDS:
		all += BikeTyres.SECONDS[state]
	assert_almost_eq(all, 6.0, 0.01, "the whole repair takes as long as before")


func test_the_state_is_saved_with_the_bike() -> void:
	var bike: Vehicle = _bike()
	bike.tyres.set_to(BikeTyres.State.TAPED)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(bike.get_state())) as Dictionary
	bike.tyres.set_to(BikeTyres.State.MENDED)
	bike.set_state(saved)
	assert_eq(bike.tyres.state, BikeTyres.State.TAPED)
	assert_eq(BikeTyres.state_from("junk"), BikeTyres.State.WHOLE)
	assert_eq(BikeTyres.state_from(99), BikeTyres.State.WHOLE)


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


func test_a_pair_is_twice_as_quick() -> void:
	assert_almost_eq(RepairPoint.seconds_for(3.0, _bike().tyres.assisted, 2), 1.5, 0.001)
