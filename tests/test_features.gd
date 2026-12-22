extends GutTest
## Crouch, jump, climbing, doors, the switch, the flashlight and the main scene.

const SANDBOX: PackedScene = preload("res://levels/sandbox/sandbox.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const MAIN: PackedScene = preload("res://core/main.tscn")
## Mouse pixels that tilt the view down enough to look at a ledge or a switch.
const LOOK_DOWN_LEDGE: Vector2 = Vector2(0.0, 200.0)
const LOOK_DOWN_SWITCH: Vector2 = Vector2(0.0, 130.0)

var _level: Node
var _player: Player


func before_each() -> void:
	_level = SANDBOX.instantiate()
	add_child_autofree(_level)
	_player = PLAYER.instantiate()
	_level.add_child(_player)


func after_each() -> void:
	for action: StringName in [&"move_forward", &"sprint", &"crouch", &"jump", &"interact"]:
		Input.action_release(action)


func test_crouching_lowers_the_body_and_the_eyes() -> void:
	await _place(Vector3(0.0, 0.0, 9.0))
	await _tap(&"crouch")
	await wait_physics_frames(30)
	var stance: Stance = _player.get_node("Stance")
	assert_true(stance.is_crouched)
	assert_almost_eq(stance.eye_height, Stance.CROUCH_EYE, 0.01)


func test_crouched_player_goes_under_the_low_ceiling_and_cannot_stand_there() -> void:
	await _place(Vector3(8.0, 0.0, -3.0))
	await _tap(&"crouch")
	Input.action_press(&"move_forward")
	await wait_physics_frames(135)
	Input.action_release(&"move_forward")
	assert_lt(_player.global_position.z, -4.8)
	await _tap(&"crouch")
	await wait_physics_frames(10)
	assert_true((_player.get_node("Stance") as Stance).is_crouched)


func test_jump_reaches_its_height_and_costs_stamina() -> void:
	await _place(Vector3(0.0, 0.0, 9.0))
	await _tap(&"jump")
	var highest: float = 0.0
	for i: int in 30:
		await wait_physics_frames(1)
		highest = maxf(highest, _player.global_position.y)
	assert_almost_eq(highest, _player.jump_height, 0.08)
	var stamina: Stamina = _player.get_node("Stamina")
	assert_almost_eq(stamina.value, Stamina.MAXIMUM - _player.jump_stamina_cost, 0.01)


func test_a_jump_does_not_get_onto_the_climbing_ledge() -> void:
	await _place(Vector3(4.0, 0.0, 0.0))
	Input.action_press(&"move_forward")
	await _tap(&"jump")
	await wait_physics_frames(60)
	assert_almost_eq(_player.global_position.y, 0.0, 0.05)


func test_climbs_the_marked_ledge() -> void:
	await _place(Vector3(4.0, 0.0, 0.0))
	_player.look(LOOK_DOWN_LEDGE)
	await wait_physics_frames(5)
	await _tap(&"interact")
	await wait_physics_frames(60)
	assert_almost_eq(_player.global_position.y, 1.2, 0.1)
	assert_false(_player.is_climbing)


func test_e_opens_and_closes_a_door() -> void:
	var door: Door = _level.get_node("Door")
	await _place(Vector3(4.0, 0.0, 5.5))
	await _tap(&"interact")
	assert_true(door.is_open)
	await wait_physics_frames(40)
	assert_lt(door.get_node("Panel").global_position.z, 3.9)


func test_sprinting_into_a_door_slams_it_open() -> void:
	await _place(Vector3(4.0, 0.0, 7.0))
	Input.action_press(&"sprint")
	Input.action_press(&"move_forward")
	await wait_physics_frames(60)
	assert_true((_level.get_node("Door") as Door).is_open)
	assert_lt(_player.global_position.z, 3.5)


func test_a_locked_door_stays_shut_and_says_why() -> void:
	watch_signals(_player)
	await _place(Vector3(-3.0, 0.0, -7.5))
	await _tap(&"interact")
	assert_false((_level.get_node("LockedDoor") as Door).is_open)
	assert_signal_emitted_with_parameters(_player, "message_requested", ["MSG_LOCKED"])


func test_the_switch_turns_the_lamp_on_and_off() -> void:
	var lamp: Light3D = _level.get_node("CorridorLamp")
	await _place(Vector3(8.125, 0.0, 10.3))
	_player.look(LOOK_DOWN_SWITCH)
	await wait_physics_frames(5)
	await _tap(&"interact")
	assert_true(lamp.visible)
	await _tap(&"interact")
	assert_false(lamp.visible)


func test_the_flashlight_drains_to_nothing() -> void:
	var flashlight: Flashlight = _player.get_node("Head/Camera/Flashlight")
	flashlight.drain(Flashlight.BATTERY_SECONDS / 2.0)
	assert_almost_eq(flashlight.charge, 0.5, 0.001)
	flashlight.drain(Flashlight.BATTERY_SECONDS)
	assert_eq(flashlight.charge, 0.0)


func test_the_flashlight_senses_a_monster_within_ten_metres() -> void:
	var flashlight: Flashlight = _player.get_node("Head/Camera/Flashlight")
	await _place(Vector3(0.0, 0.0, 9.0))
	assert_false(flashlight.is_monster_near())
	await _place(Vector3(-8.0, 0.0, -8.0))
	assert_true(flashlight.is_monster_near())


func test_main_scene_draws_at_half_size_and_passes_keys_to_the_player() -> void:
	_level.free()
	var main: Node = MAIN.instantiate()
	add_child_autofree(main)
	await wait_process_frames(3)
	var container: SubViewportContainer = main.get_node("Screen")
	var viewport: SubViewport = main.get_node("Screen/SubViewport")
	assert_eq(viewport.size, Vector2i(container.size) / 2)
	var press: InputEventAction = InputEventAction.new()
	press.action = &"flashlight"
	press.pressed = true
	Input.parse_input_event(press)
	await wait_process_frames(3)
	assert_eq((viewport.find_child("PocketLight", true, false) as PocketLight).kind, PocketLight.Kind.LIGHTER, "no flashlight yet: the lighter")


func test_another_peers_player_is_visible_and_ignores_local_input() -> void:
	var remote: Player = PLAYER.instantiate()
	remote.name = "99"
	_level.add_child(remote)
	await wait_physics_frames(2)
	assert_true((remote.get_node("Body") as Node3D).visible)
	assert_false(remote.is_physics_processing())
	assert_false((remote.get_node("Head/Camera") as Camera3D).current)
	assert_true((_player.get_node("Head/Camera") as Camera3D).current)


func test_every_text_key_has_english_and_russian() -> void:
	var file: FileAccess = FileAccess.open("res://localization/strings.csv", FileAccess.READ)
	assert_eq(file.get_csv_line(), PackedStringArray(["keys", "en", "ru"]))
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() > 1:
			assert_eq(row.size(), 3, row[0])
			assert_false(row[1].is_empty() or row[2].is_empty(), row[0])


func _place(position: Vector3) -> void:
	_player.global_position = position
	_player.velocity = Vector3.ZERO
	_player.reset_physics_interpolation()
	await wait_physics_frames(10)


func _tap(action: StringName) -> void:
	Input.action_press(action)
	await wait_physics_frames(2)
	Input.action_release(action)
	await wait_physics_frames(2)


func test_a_low_ledge_is_climbed_at_an_angle_beside_a_wall() -> void:
	_add_box(Vector3(6.0, 0.2, 2.0), Vector3(0.0, 0.1, 6.0))
	_add_box(Vector3(0.2, 3.0, 8.0), Vector3(-1.2, 1.5, 7.0))
	await _place(Vector3(-0.78, 0.0, 8.0))
	_player.rotation.y = 0.15
	Input.action_press(&"move_forward")
	await wait_physics_frames(30)
	assert_almost_eq(_player.global_position.y, 0.2, 0.05)


func test_a_box_just_over_the_step_height_is_not_climbed() -> void:
	_add_box(Vector3(6.0, 0.34, 2.0), Vector3(0.0, 0.17, 6.0))
	await _place(Vector3(0.0, 0.0, 8.0))
	Input.action_press(&"move_forward")
	await wait_physics_frames(60)
	assert_almost_eq(_player.global_position.y, 0.0, 0.05)


func test_sprinting_away_from_a_door_does_not_open_it() -> void:
	await _place(Vector3(4.0, 0.0, 4.5))
	_player.rotation.y = PI
	Input.action_press(&"sprint")
	Input.action_press(&"move_forward")
	await wait_physics_frames(20)
	assert_false((_level.get_node("Door") as Door).is_open)


func test_a_door_will_not_close_onto_a_player() -> void:
	var door: Door = _level.get_node("Door")
	await _place(Vector3(4.0, 0.0, 5.5))
	await _tap(&"interact")
	await wait_physics_frames(40)
	await _place(Vector3(4.0, 0.0, 3.5))
	door.get_node("Panel/Interactable").interact(_player)
	assert_true(door.is_open)
	await _place(Vector3(4.0, 0.0, 6.0))
	door.get_node("Panel/Interactable").interact(_player)
	assert_false(door.is_open)


func test_climbs_the_ledge_from_further_away() -> void:
	await _place(Vector3(4.0, 0.0, 0.5))
	_player.look(Vector2(0.0, 170.0))
	await wait_physics_frames(5)
	await _tap(&"interact")
	await wait_physics_frames(60)
	assert_almost_eq(_player.global_position.y, 1.2, 0.1)


func _add_box(size: Vector3, center: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	body.position = center
	_level.add_child(body)


func test_the_loader_swaps_the_room_when_playing_alone() -> void:
	_level.free()
	var main: Node = MAIN.instantiate()
	add_child_autofree(main)
	await wait_process_frames(3)
	var loader: LevelLoader = main.get_node("Screen/SubViewport/LevelLoader")
	watch_signals(loader)
	var old: Node = main.get_node("Screen/SubViewport/Level")
	loader.change_level("res://levels/sandbox/sandbox_b.tscn")
	await wait_for_signal(loader.level_ready, 5.0)
	assert_signal_emitted(loader, "level_ready")
	assert_false(loader.is_loading)
	assert_ne(main.get_node("Screen/SubViewport/Level"), old)
