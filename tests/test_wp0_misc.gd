extends GutTest
## Small WP0 additions: Notebook.set_page, Stamina.add, Player.view_yaw_offset / fov_override, CutsceneLibrary.register,
## the three new inputs, the start kit by flags, the resource planner and the ending achievements.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")


# ---- notebook -------------------------------------------------------------------------------------

func test_set_page_adds_once_and_then_replaces_in_place() -> void:
	var book: Notebook = add_child_autofree(Notebook.new())
	book.add_hint("T_A", "TEXT_A")
	book.set_page("repair", "N2_NOTE_CAR", "N2_CAR_0", {"done": 0})
	book.add_hint("T_B", "TEXT_B")
	book.set_page("repair", "N2_NOTE_CAR", "N2_CAR_1", {"done": 2})
	assert_eq(book.entries.size(), 3)
	assert_eq(book.entries[1]["text"], "N2_CAR_1", "same position, new text")
	assert_eq(book.page("repair")["codes"], {"done": 2})
	assert_eq(book.page("nope"), {})
	var saved: Dictionary = book.snapshot()
	var other: Notebook = add_child_autofree(Notebook.new())
	other.restore(saved)
	assert_eq(other.page("repair")["text"], "N2_CAR_1", "the id survives a save")


func test_set_page_needs_an_id() -> void:
	var book: Notebook = add_child_autofree(Notebook.new())
	book.set_page("", "T", "X")
	assert_push_error_count(1)
	assert_eq(book.entries.size(), 0)


# ---- stamina --------------------------------------------------------------------------------------

func test_stamina_add_refills_and_lifts_exhaustion() -> void:
	var stamina: Stamina = autofree(Stamina.new())
	stamina.spend(1000.0)
	assert_true(stamina.is_exhausted)
	stamina.add(10.0)
	assert_true(stamina.is_exhausted, "10 is below the recovery bar")
	stamina.add(30.0)
	assert_false(stamina.is_exhausted)
	assert_eq(stamina.value, 40.0)
	stamina.add(500.0)
	assert_eq(stamina.value, Stamina.MAXIMUM)
	stamina.add(-5.0)
	stamina.add(NAN)
	assert_eq(stamina.value, Stamina.MAXIMUM)


# ---- player ---------------------------------------------------------------------------------------

func test_the_view_can_turn_away_and_zoom_without_changing_the_body() -> void:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	await wait_physics_frames(2)
	var camera: Camera3D = player.get_node(^"%Camera") as Camera3D
	assert_eq(player.view_yaw_offset, 0.0)
	assert_eq(player.fov_override, 0.0)
	var ahead: Vector3 = -player.view_transform().basis.z
	assert_gt(ahead.dot(-player.global_basis.z), 0.99, "looks where the body looks")
	player.view_yaw_offset = PI
	player.fov_override = 12.0
	await wait_process_frames(2)
	var behind: Vector3 = -player.view_transform().basis.z
	assert_lt(behind.dot(-player.global_basis.z), -0.99, "looks back")
	assert_eq(camera.fov, 12.0)
	player.view_yaw_offset = 0.0
	player.fov_override = 0.0
	await wait_process_frames(2)
	assert_eq(camera.fov, Settings.field_of_view)


# ---- cutscenes ------------------------------------------------------------------------------------

func test_a_registered_scene_is_built_by_its_builder() -> void:
	var builder: Callable = func(args: Dictionary) -> CutsceneScript:
		var scene: CutsceneScript = CutsceneScript.new(&"wp0_test_scene")
		scene.at(float(args.get("seconds", 1.0)))
		return scene
	assert_null(CutsceneLibrary.build(&"wp0_test_scene"))
	CutsceneLibrary.register(&"wp0_test_scene", builder)
	CutsceneLibrary.register(&"wp0_test_scene", builder)
	assert_true(CutsceneLibrary.is_registered(&"wp0_test_scene"))
	assert_almost_eq(CutsceneLibrary.seconds_of(&"wp0_test_scene", {"seconds": 3.0}), 3.0, 0.01)
	CutsceneLibrary.unregister(&"wp0_test_scene")
	assert_null(CutsceneLibrary.build(&"wp0_test_scene"))


func test_a_built_in_scene_cannot_be_replaced() -> void:
	CutsceneLibrary.register(CutsceneLibrary.CH1_OPENING, func(_args: Dictionary) -> CutsceneScript: return null)
	assert_push_error_count(1)
	assert_not_null(CutsceneLibrary.build(CutsceneLibrary.CH1_OPENING))


# ---- inputs ---------------------------------------------------------------------------------------

func test_aim_reload_and_night_mode_are_bound_and_rebindable() -> void:
	var expected: Dictionary = {&"aim": MOUSE_BUTTON_RIGHT, &"reload": KEY_R, &"camera_mode": KEY_N}
	for action: StringName in expected:
		assert_true(InputMap.has_action(action), String(action))
		assert_true(ControlBindings.REBINDABLE.has(action), String(action))
		assert_ne(tr("ACT_" + String(action).to_upper()), "ACT_" + String(action).to_upper(), "row text")
	var aim: InputEvent = ControlBindings.key_event(&"aim")
	assert_true(aim is InputEventMouseButton and (aim as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT)
	assert_eq((ControlBindings.key_event(&"reload") as InputEventKey).physical_keycode, KEY_R)
	assert_eq((ControlBindings.key_event(&"camera_mode") as InputEventKey).physical_keycode, KEY_N)


func test_the_new_actions_have_a_gamepad_binding_that_does_not_clash_with_the_phone() -> void:
	ControlBindings.setup()
	for action: StringName in [&"aim", &"reload", &"camera_mode"]:
		var pad: bool = false
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				pad = true
		assert_true(pad, String(action))
	var phone_button: int = -1
	for event: InputEvent in InputMap.action_get_events(&"phone"):
		if event is InputEventJoypadButton:
			phone_button = (event as InputEventJoypadButton).button_index
	for event: InputEvent in InputMap.action_get_events(&"camera_mode"):
		if event is InputEventJoypadButton:
			assert_ne((event as InputEventJoypadButton).button_index, phone_button)


# ---- start kit and planner ------------------------------------------------------------------------

func _names(kit: Array[Array]) -> Array[String]:
	var names: Array[String] = []
	for entry: Array in kit:
		names.append("%s x%d" % [entry[0], entry[1]])
	return names


func test_the_kit_follows_the_story_flags() -> void:
	assert_eq(Chapters.kit_for(1, {}), [] as Array[Array])
	assert_eq(_names(Chapters.kit_for(2, {})), ["camcorder x1", "flashlight x2"] as Array[String])
	# Played through: what chapter 2 wrote is what chapter 3 gets.
	assert_eq(_names(Chapters.kit_for(3, {"has_shotgun": true, "shells": 3})), ["camcorder x1", "flashlight x2", "shotgun x1", "shell x3"] as Array[String])
	assert_eq(_names(Chapters.kit_for(3, {"has_shotgun": false, "shells": 0})), ["camcorder x1", "flashlight x2"] as Array[String])
	var believed: Dictionary = {"has_shotgun": true, "shells": 2, "police_believed": true, "flares": 2}
	assert_eq(_names(Chapters.kit_for(4, believed)), ["camcorder x1", "flashlight x2", "shotgun x1", "shell x2", "flare_pistol x1", "flare_round x2"] as Array[String])
	assert_eq(_names(Chapters.kit_for(4, {"has_shotgun": true, "shells": 2, "police_believed": false})), ["camcorder x1", "flashlight x2", "shotgun x1", "shell x2"] as Array[String])


func test_a_chapter_picked_from_the_list_gets_the_defaults() -> void:
	assert_eq(_names(Chapters.kit_for(3, {})), ["camcorder x1", "flashlight x2", "shotgun x1", "shell x4"] as Array[String])
	assert_eq(_names(Chapters.kit_for(4, {})), ["camcorder x1", "flashlight x2", "shotgun x1", "shell x2"] as Array[String])


func test_the_kit_places_only_items_whose_data_exists() -> void:
	var level: Node3D = add_child_autofree(Node3D.new())
	var placed: Array[WorldItem] = StartKit.place(level, Vector3.ZERO, 4)
	assert_eq(placed.size(), 6, "the kit of chapter 4 is a camcorder, two flashlights, a shotgun and two shells: all their data exists now")


func test_the_planner_table_of_the_new_story() -> void:
	assert_eq(ResourcePlanner.CHAPTERS, 4)
	for players: int in range(1, 5):
		assert_eq(ResourcePlanner.flares(4, players), players + 1, "locker: 2 / 3 / 4 / 5")
		assert_eq(ResourcePlanner.flares(1, players), 0)
		assert_eq(ResourcePlanner.batteries(2, players), players)
		assert_eq(ResourcePlanner.firecrackers(1, players), 0)
		assert_eq(ResourcePlanner.firecrackers(3, players), players)
		assert_eq(ResourcePlanner.total_batteries(players), 4 * players)
		assert_eq(ResourcePlanner.total_firecrackers(players), 3 * players)
	assert_eq([1, 2, 3, 4].map(func(c: int) -> int: return ResourcePlanner.bottles(c)), [4, 6, 8, 2])
	assert_eq([1, 2, 3, 4].map(func(c: int) -> int: return ResourcePlanner.hand_flares(c)), [1, 1, 1, 2])
	assert_eq(ResourcePlanner.shells(2), 6)
	assert_eq(ResourcePlanner.shells(3), 2)
	assert_eq(ResourcePlanner.shells(3, true), 6, "the police add 4")
	assert_eq(ResourcePlanner.shells(4, true), 0)
	assert_eq(ResourcePlanner.reward_flares(3), 2)
	assert_eq(ResourcePlanner.found(9, 2)["batteries"], 0, "no such chapter")
	assert_eq(ResourcePlanner.flares(4, 99), 5, "more than four players count as four")


# ---- achievements ---------------------------------------------------------------------------------

func test_each_ending_earns_its_own_achievement() -> void:
	assert_eq(Achievements.for_ending(Chapters.ENDING_SIGNAL), ["ACH_ENDING_SIGNAL"] as Array[String])
	assert_eq(Achievements.for_ending(Chapters.ENDING_STATIC), ["ACH_ENDING_STATIC"] as Array[String])
	assert_eq(Achievements.for_ending(&"A"), [] as Array[String])
