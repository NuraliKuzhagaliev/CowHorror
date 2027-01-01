extends GutTest
## The first screen only reports the player's choice.


func before_each() -> void:
	SaveData.remove(SaveData.PATH)


func test_buttons_report_choices_and_dismiss() -> void:
	var menu: MainMenu = add_child_autofree(MainMenu.new())
	watch_signals(menu)
	menu._on_solo()
	assert_signal_emitted(menu, "solo_requested")
	assert_false(menu.visible)
	menu.visible = true
	menu._address.text = "10.0.0.5"
	menu._on_join()
	assert_signal_emitted_with_parameters(menu, "join_requested", ["10.0.0.5"])
	menu.visible = true
	menu._address.text = "  "
	menu._on_join()
	assert_signal_emit_count(menu, "join_requested", 1, "an empty address is not sent")


func _menu() -> MainMenu:
	return add_child_autofree(MainMenu.new()) as MainMenu


func _focus() -> Control:
	return get_viewport().gui_get_focus_owner()


func _press(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	get_viewport().push_input(event)


func test_the_keys_are_on_a_line_on_every_page_and_come_back() -> void:
	var menu: MainMenu = _menu()
	await wait_process_frames(1)
	assert_eq((_focus() as Button).text, "MENU_SOLO")
	menu.call(&"_toggle_chapters")
	assert_true(_focus() is CameraRow, "a chapter")
	_press(&"ui_cancel")
	assert_eq((_focus() as Button).text, "MENU_SOLO", "back on the first page")
	menu.call(&"_show_join")
	assert_true(_focus() is LineEdit)
	menu.call(&"_back_to_the_main_page")
	assert_true(_focus().is_visible_in_tree())


func test_esc_closes_each_panel_and_the_keys_return_to_its_line() -> void:
	var menu: MainMenu = _menu()
	await wait_process_frames(1)
	for pair: Array in [["UI_SETTINGS", &"_settings"], ["MENU_CREDITS", &"_credits"], ["UI_CHECKPOINTS", &"_checkpoints"]]:
		var line: Button = _line(menu, pair[0])
		line.visible = true
		line.grab_focus()
		line.pressed.emit()
		var panel: Control = menu.get(pair[1]) as Control
		assert_true(panel.visible, str(pair[0]))
		assert_true(panel.is_ancestor_of(_focus()), "the keys are in %s" % pair[0])
		_press(&"ui_cancel")
		assert_false(panel.visible, str(pair[0]))
		assert_eq(_focus(), line)


func _line(menu: MainMenu, key: String) -> Button:
	for node: Node in menu.find_children("*", "Button", true, false):
		if (node as Button).text == key:
			return node as Button
	return null


func test_behind_the_menu_there_is_no_music() -> void:
	var menu: MainMenu = _menu()
	assert_not_null(get_tree().get_first_node_in_group(MusicDirector.SILENCE))
	var music: MusicDirector = add_child_autofree(MusicDirector.new()) as MusicDirector
	assert_eq(float(music.get(&"_score")), 0.0, "not even for the first moment")
	await wait_process_frames(2)
	assert_eq(float(music.get(&"_dark")), 0.0, "and the drone does not wait behind it")
	menu.dismiss()
	assert_null(get_tree().get_first_node_in_group(MusicDirector.SILENCE))


## The words and what they stand on, as WCAG counts it.
func test_all_words_can_be_read() -> void:
	var strip: Color = Color(0.16, 0.16, 0.175)
	for pair: Array in [
		[TapeDraw.INK, CameraPanel.GLASS], [CameraPanel.QUIET, CameraPanel.GLASS], [CameraPanel.OFF, CameraPanel.GLASS], [TapeDraw.AMBER, CameraPanel.GLASS],
		[TapeDraw.INK, CameraPanel.CHOSEN], [TapeDraw.AMBER, CameraPanel.CHOSEN], [CameraPanel.QUIET_CHOSEN, CameraPanel.CHOSEN],
		[TapeDraw.AMBER, CameraPanel.BAR], [TapeDraw.INK, CameraPanel.BAR], [TapeDraw.INK, CameraPanel.FIELD], [CameraPanel.QUIET, CameraPanel.FIELD],
		# The other menus.
		[GrimTheme.INK, GrimTheme.SOOT], [GrimTheme.QUIET, GrimTheme.SOOT], [GrimTheme.TITLE, GrimTheme.SOOT], [GrimTheme.OFF, GrimTheme.SOOT],
		[GrimTheme.INK, GrimTheme.PLATE], [GrimTheme.INK, GrimTheme.HOVER], [GrimTheme.INK, GrimTheme.CHOSEN],
		# A strip over the brightest thing a picture can have.
		[TapeDraw.INK, strip], [TapeDraw.AMBER, strip], [CameraPanel.QUIET, strip],
	]:
		assert_gte(_contrast(pair[0], pair[1]), 4.5, "%s on %s" % [pair[0], pair[1]])


func _contrast(a: Color, b: Color) -> float:
	var one: float = a.srgb_to_linear().get_luminance() + 0.05
	var other: float = b.srgb_to_linear().get_luminance() + 0.05
	return maxf(one, other) / minf(one, other)


func test_the_glass_stays_on_the_screen_in_windows_of_every_shape() -> void:
	for area: Vector2 in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1706, 720), Vector2(1280, 960), Vector2(2560, 720)]:
		var stage: MenuStage = autofree(MenuStage.create(MenuPlace.Place.ROAD)) as MenuStage
		var frame: Control = add_child_autofree(Control.new()) as Control
		frame.size = area
		frame.add_child(stage)
		await wait_process_frames(1)
		assert_true(Rect2(Vector2.ZERO, area).encloses(stage.on_screen(MenuStage.GLASS)), str(area))
		if area.y <= 800.0 and area.x <= 1720.0:
			assert_true(stage.on_screen(Rect2(Vector2.ZERO, MenuStage.PICTURE)).grow(1.0).encloses(Rect2(Vector2.ZERO, area)), "no bare edge at %s" % area)


func test_the_arrows_lead_out_of_a_field() -> void:
	var menu: MainMenu = _menu()
	await wait_process_frames(1)
	menu.call(&"_show_join")
	await wait_process_frames(2)
	_press(&"ui_down")
	assert_eq((_focus() as Button).text, "MENU_JOIN_GO")
	_press(&"ui_up")
	assert_true(_focus() is LineEdit)
