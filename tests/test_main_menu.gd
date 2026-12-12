extends GutTest
## The first screen only reports the player's choice.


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
