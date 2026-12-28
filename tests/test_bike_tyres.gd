extends GutTest
## Flat tyres: thorns let the air out, the bike rolls to a stop; two thorns are found by the palm, the tape goes round, its
## edge is melted on, and six strokes of the pump fill the tyres.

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


## The host's steps by hand: holds, the search and the pump, and what is seen of them.
func _run(bike: Vehicle, seconds: float) -> void:
	for step: int in ceili(seconds / STEP):
		bike.tyres.interactable()._physics_process(STEP)
		bike.tyres._physics_process(STEP)
		bike.tyres.motion._process(STEP)
		bike.tyres._process(STEP)


func _press(bike: Vehicle, player: Player, seconds: float = STEP) -> void:
	bike.tyres.interactable().set_holding(player, true)
	_run(bike, seconds)
	bike.tyres.interactable().set_holding(player, false)


func test_thorns_flatten_and_four_steps_mend() -> void:
	var bike: Vehicle = _bike()
	assert_eq(bike.tyres.state, BikeTyres.State.WHOLE)
	assert_eq(bike.tyres.collision_layer, 0, "nothing to hold on a whole bike")
	bike.tyres.puncture()
	assert_true(bike.tyres.is_flat())
	assert_true(_seen(bike, "*_tire_front_flat"))
	assert_false(_seen(bike, "*_tire_front"))
	assert_false(_seen(bike, "*_patch_rear"))
	var prompts: Array[String] = []
	for step: int in 4:
		prompts.append(bike.tyres.interactable().prompt_key)
		bike.tyres.completed.emit(null)
		assert_eq(_seen(bike, "*_patch_rear"), step > 0, "the tape goes on after the thorns and stays")
	assert_eq(prompts, ["C1_PROMPT_TYRE_FEEL", "PROMPT_TYRE_TAPE", "PROMPT_TYRE_LIGHTER", "PROMPT_TYRE_PUMP"] as Array[String])
	assert_eq(bike.tyres.state, BikeTyres.State.MENDED)
	assert_false(bike.tyres.is_flat())
	assert_true(_seen(bike, "*_tire_front"))
	bike.tyres.puncture()
	assert_eq(bike.tyres.state, BikeTyres.State.MENDED, "a mended tyre holds")


func test_the_lighter_burns_at_the_tape_and_only_then() -> void:
	var bike: Vehicle = _bike()
	bike.tyres.set_to(BikeTyres.State.PULLED)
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
	assert_almost_eq(bike.tyres.done(), BikeTyres.DONE[BikeTyres.State.SEALED], 0.001)


## The palm is laid on, the wheel is turned to where the hiss is loudest and kept there; held on, the tape begins.
func test_the_thorns_come_out_under_the_palm() -> void:
	var bike: Vehicle = _bike()
	var player: Player = _player_beside(bike)
	bike.tyres.puncture()
	watch_signals(bike.tyres)
	bike.tyres.interactable().set_holding(player, true)
	bike.tyres.interactable().own_hand = player
	_run(bike, 1.0)
	assert_true(bike.tyres.is_felt())
	assert_eq(bike.tyres.feel.left(), 2, "nothing by itself")
	assert_eq(bike.tyres.interactable().progress, 0.0, "no ring: the ear is the bar")
	for thorn: int in TyreFeel.THORNS:
		var feel: TyreFeel = bike.tyres.feel
		feel.angle = wrapf(feel.palm - feel.holes[feel.nearest()], -PI, PI)
		_run(bike, TyreFeel.CLOSES + 0.05)
		assert_eq(feel.left(), TyreFeel.THORNS - 1 - thorn)
		assert_signal_emitted_with_parameters(bike.tyres, "thorn_pulled", [thorn + 1, 1])
		if thorn == 0:
			assert_almost_eq(bike.tyres.done(), 0.15, 0.001)
			_run(bike, BikeTyres.THORN_HELD + 0.1)
	assert_not_null(bike.tyres.find_child("Wire", true, false), "a curl of wire on the second one")
	_run(bike, BikeTyres.AFTER_THORNS + 0.1)
	assert_eq(bike.tyres.state, BikeTyres.State.PULLED)
	_run(bike, BikeTyres.SECONDS[BikeTyres.State.PULLED] + 0.1)
	assert_eq(bike.tyres.state, BikeTyres.State.TAPED, "the hand goes on with the tape without letting go")


func test_the_wheel_follows_the_key_on_either_side() -> void:
	var bike: Vehicle = _bike()
	var player: Player = _player_beside(bike)
	bike.tyres.puncture()
	assert_eq(bike.tyres._side_of(player), 1.0)
	player.global_position = bike.global_position + Vector3(-0.8, 0.0, 0.5)
	assert_eq(bike.tyres._side_of(player), -1.0, "from the other side the same key turns it the other way")


## A press is a stroke, however long the button is held, and one that comes too early waits for the handle.
func test_six_presses_pump_it() -> void:
	var bike: Vehicle = _bike()
	var player: Player = _player_beside(bike)
	bike.tyres.set_to(BikeTyres.State.SEALED)
	_press(bike, player, 3.0)
	assert_almost_eq(bike.tyres.done(), lerpf(0.7, 1.0, 1.0 / 6.0), 0.001, "held for three seconds: one stroke")
	for press: int in 4:
		_press(bike, player, 0.05)
		_run(bike, 0.35)
	assert_eq(bike.tyres.state, BikeTyres.State.SEALED)
	assert_almost_eq(bike.tyres.done(), lerpf(0.7, 1.0, 5.0 / 6.0), 0.001)
	_press(bike, player, 0.05)
	_run(bike, BikeTyres.AFTER_STROKES + 0.4)
	assert_eq(bike.tyres.state, BikeTyres.State.MENDED)


func test_a_press_too_early_is_kept() -> void:
	var bike: Vehicle = _bike()
	var player: Player = _player_beside(bike)
	bike.tyres.set_to(BikeTyres.State.SEALED)
	_press(bike, player)
	_press(bike, player)
	assert_almost_eq(bike.tyres.done(), lerpf(0.7, 1.0, 1.0 / 6.0), 0.001)
	_run(bike, 0.3)
	assert_almost_eq(bike.tyres.done(), lerpf(0.7, 1.0, 2.0 / 6.0), 0.001)


func test_the_state_is_saved_with_the_bike() -> void:
	var bike: Vehicle = _bike()
	bike.tyres.set_to(BikeTyres.State.TAPED)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(bike.get_state())) as Dictionary
	bike.tyres.set_to(BikeTyres.State.MENDED)
	bike.set_state(saved)
	assert_eq(bike.tyres.state, BikeTyres.State.TAPED)
	for number: Array in [[0, "WHOLE"], [1, "FLAT"], [2, "TAPED"], [3, "SEALED"], [4, "MENDED"], [5, "PULLED"]]:
		assert_eq(BikeTyres.State.keys()[BikeTyres.state_from(float(number[0]))], number[1], "the numbers old saves carry")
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
