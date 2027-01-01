extends GutTest
## The menu's camcorder: each thing that happens on its screen has one sound, whatever it was done with.

var _menu: MainMenu
var _sounds: MenuSounds


func before_each() -> void:
	SaveData.remove(SaveData.PATH)
	_menu = MainMenu.new()
	add_child(_menu)
	_sounds = _menu.get_node(^"MenuSounds") as MenuSounds
	await wait_seconds(MenuSounds.SETTLES_FOR + 0.1)


func after_each() -> void:
	if is_instance_valid(_menu):
		_menu.free()
	for node: Node in get_tree().root.get_children():
		if node is AudioStreamPlayer and String(node.name).contains("MenuSound"):
			node.free()


func _line(key: String) -> Button:
	for node: Node in _menu.find_children("*", "Button", true, false):
		if (node as Button).text == key:
			return node as Button
	return null


func _push(line: Button) -> void:
	line.button_down.emit()
	line.pressed.emit()


func _heard() -> Array[StringName]:
	await wait_process_frames(3)
	var all: Array[StringName] = _sounds.played.duplicate()
	_sounds.played.clear()
	return all


func test_every_sound_has_its_files() -> void:
	for sound: StringName in MenuSounds.SOUNDS:
		var takes: int = int(MenuSounds.SOUNDS[sound].x)
		for take: int in range(1, takes + 1):
			assert_true(ResourceLoader.exists(MenuSounds.FOLDER % (String(sound) if takes == 1 else "%s_%d" % [sound, take])), sound)


func test_coming_up_it_says_nothing() -> void:
	assert_eq(_sounds.played.size(), 0)


func test_the_wheel_ticks_from_line_to_line() -> void:
	_line("UI_SETTINGS").grab_focus()
	assert_eq(await _heard(), [&"move"] as Array[StringName])
	await wait_seconds(MenuSounds.TICK_EVERY * 2.0)
	_line("MENU_CREDITS").mouse_entered.emit()
	assert_eq(await _heard(), [&"move"] as Array[StringName], "the mouse turns the same wheel")


func test_in_and_out_of_a_page_and_of_a_panel() -> void:
	_push(_line("MENU_CHAPTERS"))
	assert_eq(await _heard(), [&"open"] as Array[StringName], "one sound, not three")
	_menu._back_to_the_main_page()
	assert_eq(await _heard(), [&"back"] as Array[StringName])
	_push(_line("UI_SETTINGS"))
	assert_eq(await _heard(), [&"open"] as Array[StringName])
	_menu._close_settings()
	assert_eq(await _heard(), [&"back"] as Array[StringName])


func test_what_cannot_be_had_is_refused() -> void:
	_push(_line("MENU_JOIN"))
	await _heard()
	_menu._address.text = ""
	_push(_line("MENU_JOIN_GO"))
	assert_eq(await _heard(), [&"refuse"] as Array[StringName])
	_menu._back_to_the_main_page()
	var line: Button = _line("MENU_SOLO")
	line.disabled = true
	line.grab_focus()
	await _heard()
	var event: InputEventAction = InputEventAction.new()
	event.action = &"ui_accept"
	event.pressed = true
	get_viewport().push_input(event)
	assert_has(await _heard(), &"refuse")


func test_the_tape_is_pulled_in_when_the_evening_begins_and_outlives_the_menu() -> void:
	_push(_line("MENU_SOLO"))
	assert_eq(_sounds.played, [&"start"] as Array[StringName])
	_menu.free()
	await wait_process_frames(2)
	var left: Array[Node] = get_tree().root.get_children().filter(func(one: Node) -> bool: return String(one.name).contains("MenuSound"))
	assert_eq(left.size(), 1)
	assert_true((left[0] as AudioStreamPlayer).playing)


func test_such_a_menu_has_no_click_of_its_own() -> void:
	assert_true(MenuSounds.has(_line("MENU_SOLO")))
	var other: Button = add_child_autofree(Button.new()) as Button
	assert_false(MenuSounds.has(other))


func test_what_goes_wrong_in_the_picture_is_heard_and_the_figure_never() -> void:
	var stage: MenuStage = get_tree().get_first_node_in_group(MenuStage.GROUP) as MenuStage
	stage.set_process(false)
	var sounds: MenuHauntSounds = stage.get_node(^"HauntSounds") as MenuHauntSounds
	for sound: StringName in MenuHauntSounds.SOUNDS:
		var takes: int = int(MenuHauntSounds.SOUNDS[sound].x)
		for take: int in range(1, takes + 1):
			assert_true(ResourceLoader.exists(MenuHauntSounds.FOLDER % (String(sound) if takes == 1 else "%s_%d" % [sound, take])), sound)
	sounds.played.clear()
	stage.drop_fell.emit()
	stage.light_failed.emit(2.0)
	stage.figure_moved.emit(MenuHaunt.Figure.NEAR)
	stage.light_returned.emit()
	stage.something_passed.emit(1.3)
	stage.tape_tore.emit(0.3)
	assert_eq(sounds.played, [&"drip", &"bulb_dies", &"bulb_returns", &"passes", &"tear"] as Array[StringName])
	_menu.dismiss()
	stage.drop_fell.emit()
	assert_eq(sounds.played.size(), 5, "gone with the picture")
