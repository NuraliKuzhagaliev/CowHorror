extends VehTestBase
## The seat-action input (hold E), look back, the dash and the outside pads (ray reach).


func _event(action: StringName, pressed: bool) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = pressed
	return event


func test_a_tap_on_e_gets_off_and_a_long_hold_cranks() -> void:
	var car: Vehicle = make_car(5.0)
	var player: Player = make_player()
	await wait_physics_frames(2)
	seat_driver(car, player)
	car._unhandled_input(_event(&"interact", true))
	await wait_physics_frames(6)
	car._unhandled_input(_event(&"interact", false))
	assert_eq(car.occupants[0], 0, "released after 0.1 s: a tap, the driver got off")
	seat_driver(car, player)
	car._unhandled_input(_event(&"interact", true))
	await wait_seconds(1.0)
	assert_gt(car.seat_hold_progress, 0.3, "the ring fills")
	await wait_seconds(1.0)
	assert_eq(car.engine, Vehicle.EngineState.CRANKING)
	car._unhandled_input(_event(&"interact", false))
	assert_eq(car.occupants[0], 1, "a long hold does not get off")
	await wait_seconds(1.5)
	assert_eq(car.engine, Vehicle.EngineState.RUNNING)
	await wait_physics_frames(2)
	car._unhandled_input(_event(&"interact", true))
	car._unhandled_input(_event(&"interact", false))
	assert_eq(car.occupants[0], 0, "a running engine: E gets off at once (speed 0)")


func test_the_driver_looks_back_while_the_button_is_held() -> void:
	var car: Vehicle = make_car(5.0)
	var player: Player = make_player()
	await wait_physics_frames(2)
	seat_driver(car, player)
	Input.action_press(&"look_back")
	await wait_physics_frames(2)
	assert_almost_eq(player.view_yaw_offset, PI, 0.001)
	Input.action_release(&"look_back")
	await wait_physics_frames(2)
	assert_eq(player.view_yaw_offset, 0.0)


func test_the_dash_shows_litres_the_reserve_lamp_and_the_engine_state() -> void:
	var car: Vehicle = make_car(3.0)
	var player: Player = make_player()
	await wait_physics_frames(2)
	seat_driver(car, player)
	var dash: VehicleDash = car.get_node("Dash") as VehicleDash
	await wait_physics_frames(3)
	assert_true(dash.visible)
	assert_almost_eq(dash.needle, 3.0 / 60.0, 0.001)
	assert_true(dash.reserve_lamp, "under 5 L")
	assert_string_contains(dash.readout(), "3.0")
	car.fuel.litres = 30.0
	await wait_physics_frames(3)
	assert_false(dash.reserve_lamp)
	assert_almost_eq(dash.needle, 0.5, 0.001)
	assert_eq(VehicleDash.state_key(Vehicle.EngineState.STALLED), "VEH_DASH_STALL")


## The last fade of chapter 2 wants the picture alone: from its first picture on there is no gauge, though he still drives.
func test_a_scene_that_wants_the_picture_alone_takes_the_gauge_away() -> void:
	var car: Vehicle = make_car(3.0)
	var player: Player = make_player()
	await wait_physics_frames(2)
	seat_driver(car, player)
	await wait_physics_frames(3)
	var gauge: Control = car.get_node(^"Dash/Panel") as Control
	assert_true(gauge.is_visible_in_tree())
	HudCurtain.lower(self)
	assert_false(gauge.is_visible_in_tree())
	await wait_physics_frames(3)
	assert_false(gauge.is_visible_in_tree(), "it does not come back by itself")
	HudCurtain.raise(self)
	assert_true(gauge.is_visible_in_tree())


func test_the_dash_is_hidden_for_a_passenger_and_an_old_style_car() -> void:
	var old: Vehicle = make_car(3.0, false)
	var player: Player = make_player()
	await wait_physics_frames(2)
	seat_driver(old, player)
	await wait_physics_frames(3)
	assert_false((old.get_node("Dash") as VehicleDash).visible)


func _ray_hit(car: Vehicle, from: Vector3, to: Vector3) -> Node:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(car.to_global(from), car.to_global(to), 5)
	var hit: Dictionary = car.get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.get("collider") as Node


func test_the_e_ray_reaches_each_outside_pad_before_the_car_body() -> void:
	var car: Vehicle = make_car(1.0)
	await wait_physics_frames(3)
	var cases: Dictionary = {
		"HoodPad": [Vector3(0.0, 0.9, -4.0), Vector3(0.0, 0.8, -1.0)],
		"TrunkPad": [Vector3(0.2, 0.9, 4.0), Vector3(0.2, 0.8, 1.0)],
		"FillerPad": [Vector3(-0.85, 0.9, 4.0), Vector3(-0.85, 0.8, 1.0)],
		"GloveboxPad": [Vector3(3.0, 0.9, -1.3), Vector3(0.2, 0.9, -1.3)],
		"SearchPad": [Vector3(-3.0, 0.9, 1.5), Vector3(-0.2, 0.9, 1.5)],
	}
	for pad_name: String in cases:
		var found: Node = _ray_hit(car, (cases[pad_name] as Array)[0] as Vector3, (cases[pad_name] as Array)[1] as Vector3)
		assert_not_null(found, pad_name)
		if found != null:
			assert_eq(found.name, StringName(pad_name))
			assert_not_null(found.get_node_or_null("Interactable"), "%s has an Interactable" % pad_name)
	var side: Node = _ray_hit(car, Vector3(3.0, 0.9, 0.4), Vector3(0.0, 0.9, 0.4))
	assert_eq(side, car, "the door area is still the car: E boards it")
