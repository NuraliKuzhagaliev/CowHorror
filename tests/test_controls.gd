extends GutTest
## Gamepad defaults, key rebinding, accessibility and credits.


func after_each() -> void:
	ControlBindings.reset()


func test_the_gamepad_is_bound_by_default() -> void:
	var has_button: bool = false
	for event: InputEvent in InputMap.action_get_events(&"jump"):
		if event is InputEventJoypadButton:
			has_button = true
	assert_true(has_button)
	assert_true(InputMap.has_action(&"look_left"))
	var moves: bool = false
	for event: InputEvent in InputMap.action_get_events(&"move_forward"):
		if event is InputEventJoypadMotion:
			moves = true
	assert_true(moves, "left stick moves")


func test_rebinding_moves_a_key_and_frees_it_from_the_other_action() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_T
	assert_true(ControlBindings.rebind(&"flashlight", key))
	assert_eq(ControlBindings.label_of(&"flashlight"), "T")
	var again: InputEventKey = InputEventKey.new()
	again.physical_keycode = KEY_T
	ControlBindings.rebind(&"interact", again)
	assert_eq(ControlBindings.label_of(&"interact"), "T")
	assert_eq(ControlBindings.label_of(&"flashlight"), "-", "the key was taken from the flashlight")


func test_no_two_actions_of_the_screen_share_a_key() -> void:
	var taken: Dictionary[String, StringName] = {}
	for action: StringName in ControlBindings.REBINDABLE:
		var key: String = ControlBindings.label_of(action)
		assert_false(taken.has(key), "%s and %s are both on %s" % [action, taken.get(key, &""), key])
		assert_ne(tr("ACT_" + String(action).to_upper()), "ACT_" + String(action).to_upper())
		taken[key] = action


func test_escape_and_unlisted_actions_cannot_be_rebound() -> void:
	var escape: InputEventKey = InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	assert_false(ControlBindings.rebind(&"jump", escape))
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_T
	assert_false(ControlBindings.rebind(&"pause", key))


func test_bindings_survive_a_restart_and_reset_clears_them() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_G
	ControlBindings.rebind(&"crouch", key)
	InputMap.load_from_project_settings()
	ControlBindings.setup()
	assert_eq(ControlBindings.label_of(&"crouch"), "G")
	ControlBindings.reset()
	assert_ne(ControlBindings.label_of(&"crouch"), "G")


func test_the_clean_preset_turns_the_effects_off() -> void:
	var keep: Dictionary = {"j": Settings.psx_effect, "d": Settings.psx_dither, "s": Settings.camera_shake, "z": Settings.subtitle_size}
	Settings.apply_clean_preset()
	assert_eq(Settings.psx_effect, PsxMaterial.Effect.OFF)
	assert_false(Settings.psx_dither)
	assert_eq(Settings.camera_shake, 0.0)
	assert_gt(Settings.subtitle_size, 1.0)
	Settings.psx_effect = keep["j"]
	Settings.psx_dither = keep["d"]
	Settings.camera_shake = keep["s"]
	Settings.subtitle_size = keep["z"]
	Settings.apply()
	Settings.save()


func test_credits_list_the_third_party_software() -> void:
	var text: String = CreditsScreen.notices_text()
	for name: String in ["Godot Engine", "GodotSteam", "PT Sans", "Caveat", "AI disclosure"]:
		assert_string_contains(text, name)
