extends GutTest
## Developer mode: never in a released game unless it was started with `-- --dev`.


func after_each() -> void:
	DevMode.no_death = false


func test_a_release_needs_the_start_option() -> void:
	assert_false(DevMode.is_on(false, PackedStringArray()))
	assert_false(DevMode.is_on(false, PackedStringArray(["--development", "dev"])))
	assert_true(DevMode.is_on(false, PackedStringArray(["--dev"])))
	assert_true(DevMode.is_on(true, PackedStringArray()))


func test_every_jump_is_a_save_that_loads() -> void:
	var seen: Array[String] = []
	for save: Dictionary in DevJumps.all():
		var id: String = save["checkpoint_id"]
		assert_true(SaveData.is_valid(save, 15), id)
		assert_ne(CheckpointService.spawn_of(save), Vector3.ZERO, id)
		assert_does_not_have(seen, id)
		seen.append(id)
		assert_eq(DevJumps.find(id)["checkpoint_id"], id)
	assert_gt(seen.size(), 15)


func test_nobody_dies_while_it_is_switched_on() -> void:
	var deaths: DeathDirector = add_child_autofree(DeathDirector.new())
	var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	DevMode.no_death = true
	deaths.kill(1)
	assert_false(player.is_dead)
	assert_false(deaths.is_doomed)
	DevMode.no_death = false
	deaths.kill(1)
	assert_true(player.is_dead)
	deaths.abandon()


func test_the_panel_offers_the_jumps_and_keeps_the_pause_menu_away() -> void:
	var panel: DevPanel = add_child_autofree(DevPanel.new())
	watch_signals(panel)
	panel.show_panel(true)
	assert_true(DevPanel.is_open)
	var buttons: Array[Node] = panel.find_children("*", "CheckpointButton", true, false)
	assert_eq(buttons.size(), DevJumps.all().size())
	(buttons[0] as Button).pressed.emit()
	assert_signal_emitted(panel, "save_requested")
	assert_false(DevPanel.is_open, "a jump closes it")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
