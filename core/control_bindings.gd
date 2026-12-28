class_name ControlBindings
extends RefCounted
## Gamepad defaults and key rebinding. Keyboard defaults live in project.godot; the player's own
## choices are kept in user://bindings.cfg and put over them at start. The gamepad is added in
## code so the same actions work with an Xbox-style pad out of the box.

const PATH: String = "user://bindings.cfg"
## What a test run uses in place of PATH.
const TEST_PATH: String = "user://bindings_test.cfg"
const SECTION: String = "keys"
## What the controls screen lets the player change.
const REBINDABLE: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"crouch", &"jump", &"interact",
	&"flashlight", &"lighter", &"drop_item", &"backpack", &"inspect", &"notebook", &"phone", &"push_to_talk", &"aim", &"reload",
	&"camcorder", &"camera_mode", &"wave",
]
## Actions of the game that project.godot does not list, with their key (added at start, before the saved keys). L is also
## the headlights: only in a car and in a saddle, where nobody lights a lighter; H is the horn there, on foot one waves.
const CODE_KEYS: Dictionary[StringName, Key] = {&"backpack": KEY_I, &"inspect": KEY_X, &"lighter": KEY_L, &"camcorder": KEY_Z, &"wave": KEY_H}
## Right stick looks around; these actions only exist for the pad.
const LOOK_ACTIONS: Dictionary[StringName, Array] = {
	&"look_left": [JOY_AXIS_RIGHT_X, -1.0], &"look_right": [JOY_AXIS_RIGHT_X, 1.0],
	&"look_up": [JOY_AXIS_RIGHT_Y, -1.0], &"look_down": [JOY_AXIS_RIGHT_Y, 1.0],
}
## Pad buttons by action.
const PAD_BUTTONS: Dictionary[StringName, JoyButton] = {
	&"jump": JOY_BUTTON_A, &"crouch": JOY_BUTTON_B, &"interact": JOY_BUTTON_X, &"flashlight": JOY_BUTTON_Y,
	&"sprint": JOY_BUTTON_LEFT_STICK, &"backpack": JOY_BUTTON_RIGHT_SHOULDER,
	&"drop_item": JOY_BUTTON_DPAD_DOWN, &"notebook": JOY_BUTTON_BACK, &"pause": JOY_BUTTON_START,
	&"phone": JOY_BUTTON_DPAD_UP, &"lighter": JOY_BUTTON_RIGHT_STICK, &"camcorder": JOY_BUTTON_LEFT_SHOULDER,
	# D-pad up is the phone, so NightShot and reload take the other two D-pad directions.
	&"camera_mode": JOY_BUTTON_DPAD_RIGHT, &"reload": JOY_BUTTON_DPAD_LEFT,
}
const PAD_AXES: Dictionary[StringName, Array] = {
	&"move_left": [JOY_AXIS_LEFT_X, -1.0], &"move_right": [JOY_AXIS_LEFT_X, 1.0],
	&"move_forward": [JOY_AXIS_LEFT_Y, -1.0], &"move_back": [JOY_AXIS_LEFT_Y, 1.0],
	&"use_item": [JOY_AXIS_TRIGGER_RIGHT, 1.0], &"aim": [JOY_AXIS_TRIGGER_LEFT, 1.0],
}
const DEADZONE: float = 0.2


## Adds the pad to every action that has none, then the player's saved keys.
static func setup() -> void:
	for action: StringName in CODE_KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var key: InputEventKey = InputEventKey.new()
			key.physical_keycode = CODE_KEYS[action]
			InputMap.action_add_event(action, key)
	for action: StringName in LOOK_ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, DEADZONE)
		_add_axis(action, LOOK_ACTIONS[action])
	for action: StringName in PAD_BUTTONS:
		if InputMap.has_action(action) and not _has_pad_button(action):
			var button: InputEventJoypadButton = InputEventJoypadButton.new()
			button.button_index = PAD_BUTTONS[action]
			InputMap.action_add_event(action, button)
	for action: StringName in PAD_AXES:
		if InputMap.has_action(action):
			_add_axis(action, PAD_AXES[action])
	load_saved()


## The bound keyboard or mouse event of an action, or null.
static func key_event(action: StringName) -> InputEvent:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey or event is InputEventMouseButton:
			return event
	return null


## Text for the controls screen: "W", "Space", "Mouse 1".
static func label_of(action: StringName) -> String:
	var event: InputEvent = key_event(action)
	if event is InputEventKey:
		var key: InputEventKey = event
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		# The key's place on the keyboard, named by the layout in use when a window exists.
		if DisplayServer.get_name() != "headless":
			code = DisplayServer.keyboard_get_keycode_from_physical(code)
		return OS.get_keycode_string(code)
	if event is InputEventMouseButton:
		return TranslationServer.translate(&"UI_MOUSE_BUTTON") % (event as InputEventMouseButton).button_index
	return "-"


## Moves an action to a new key or mouse button. A key another action already uses is taken
## from it (the other action becomes unbound; the screen shows "-").
static func rebind(action: StringName, event: InputEvent) -> bool:
	if not action in REBINDABLE or not (event is InputEventKey or event is InputEventMouseButton):
		return false
	if event is InputEventKey and (event as InputEventKey).physical_keycode in [KEY_ESCAPE, KEY_NONE]:
		return false
	for other: StringName in REBINDABLE:
		if other == action:
			continue
		for existing: InputEvent in InputMap.action_get_events(other):
			if (existing is InputEventKey or existing is InputEventMouseButton) and existing.is_match(event, true):
				InputMap.action_erase_event(other, existing)
	_clear_keys(action)
	InputMap.action_add_event(action, event)
	save()
	return true


## Back to the keys of project.godot.
static func reset() -> void:
	InputMap.load_from_project_settings()
	Inventory.add_controls()
	DirAccess.remove_absolute(path())
	setup()


static func path() -> String:
	return TEST_PATH if SaveData.is_test_run(OS.get_cmdline_args()) else PATH


static func save() -> void:
	var config: ConfigFile = ConfigFile.new()
	for action: StringName in REBINDABLE:
		var event: InputEvent = key_event(action)
		if event is InputEventKey:
			config.set_value(SECTION, action, ["key", (event as InputEventKey).physical_keycode])
		elif event is InputEventMouseButton:
			config.set_value(SECTION, action, ["mouse", (event as InputEventMouseButton).button_index])
		else:
			config.set_value(SECTION, action, ["none", 0])
	config.save(path())


static func load_saved() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(path()) != OK:
		return
	for action: StringName in REBINDABLE:
		var value: Variant = config.get_value(SECTION, action)
		if not value is Array or (value as Array).size() != 2 or not (value as Array)[1] is int:
			continue
		var event: InputEvent = null
		match str((value as Array)[0]):
			"key":
				var key: InputEventKey = InputEventKey.new()
				key.physical_keycode = int((value as Array)[1]) as Key
				event = key
			"mouse":
				var mouse: InputEventMouseButton = InputEventMouseButton.new()
				mouse.button_index = int((value as Array)[1]) as MouseButton
				event = mouse
		_clear_keys(action)
		if event != null:
			InputMap.action_add_event(action, event)


## Every keyboard and mouse binding of an action goes (some have two); the pad stays.
static func _clear_keys(action: StringName) -> void:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey or event is InputEventMouseButton:
			InputMap.action_erase_event(action, event)


static func _has_pad_button(action: StringName) -> bool:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventJoypadButton:
			return true
	return false


static func _add_axis(action: StringName, spec: Array) -> void:
	for event: InputEvent in InputMap.action_get_events(action):
		var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
		if motion != null and motion.axis == spec[0] and signf(motion.axis_value) == signf(float(spec[1])):
			return
	var axis: InputEventJoypadMotion = InputEventJoypadMotion.new()
	axis.axis = spec[0] as JoyAxis
	axis.axis_value = float(spec[1])
	InputMap.action_add_event(action, axis)
