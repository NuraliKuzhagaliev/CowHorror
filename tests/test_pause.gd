extends GutTest
## The menu of whoever plays alone stops the game (`GameClock`): in the scenes with the most going on at once every number
## in the world, every place and every sound is after the pause what it was before, and then it all goes on. With others
## in the game nothing stops.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const HUD: PackedScene = preload("res://ui/hud/hud.tscn")
## Pictures drawn while the game stands still, and how long each takes (ms): more than a second.
const PICTURES: int = 40
const PICTURE_MSEC: int = 30
## What a drawn picture alone changes, whether anything moves or not: which frame it is.
const NOT_OF_THE_GAME: Array[String] = ["_frames", "_last_frame", "_drawn_frame", "_seen_frame"]

var _ui: Control
var _menu: PauseMenu
var _hud: Hud
var _player: Player
var _is_mouse_free: bool = false


func before_each() -> void:
	_is_mouse_free = false
	_ui = add_child_autofree(Control.new()) as Control
	_hud = HUD.instantiate() as Hud
	_ui.add_child(_hud)
	_menu = PauseMenu.new()
	_menu.stops_the_game = true
	_menu.is_mouse_free = func() -> bool: return _is_mouse_free
	_ui.add_child(_menu)


func after_each() -> void:
	GameClock.go(get_tree())
	for action: StringName in [&"move_forward", &"interact"] as Array[StringName]:
		Input.action_release(action)


func _level(path: String) -> Node3D:
	for system: Node in [NoiseSystem.new(), DeathDirector.new(), Notebook.new(), DialogueDirector.new()] as Array[Node]:
		add_child_autofree(system)
	var level: Node3D = add_child_autofree((load(path) as PackedScene).instantiate()) as Node3D
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = (level.get(&"spawn_point") as Vector3) if level.get(&"spawn_point") is Vector3 else Vector3.UP
	add_child_autofree(_player)
	_hud.bind(_player)
	await wait_physics_frames(6)
	return level


func _go_on() -> void:
	_is_mouse_free = false
	_menu._resume()


func _open() -> void:
	_is_mouse_free = true
	await get_tree().process_frame
	await get_tree().process_frame


## Everything that is a number, a place, a word or a list of them in the scripts under `root`, where everything stands,
## and where every sound is.
func _print_of(root: Node) -> Dictionary[String, Variant]:
	var found: Dictionary[String, Variant] = {}
	var nodes: Array[Node] = [root]
	nodes.append_array(root.find_children("*", "", true, false))
	for node: Node in nodes:
		var path: String = str(root.get_path_to(node))
		if node is Node3D:
			found[path + " stands"] = (node as Node3D).transform
		if node is AudioStreamPlayer3D and (node as AudioStreamPlayer3D).playing:
			found[path + " sounds"] = snappedf((node as AudioStreamPlayer3D).get_playback_position(), 0.03)
		if node is AnimationPlayer and (node as AnimationPlayer).is_playing():
			found[path + " plays"] = (node as AnimationPlayer).current_animation_position
		if node.get_script() != null:
			_add_numbers(found, path, node)
	return found


func _add_numbers(found: Dictionary[String, Variant], path: String, of: Object) -> void:
	for property: Dictionary in of.get_property_list():
		var name_: String = property["name"]
		if not (int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) or NOT_OF_THE_GAME.has(name_):
			continue
		var value: Variant = of.get(name_)
		if typeof(value) == TYPE_OBJECT:
			var thing: Object = value as Object
			if thing is RefCounted and not thing is Resource and thing.get_script() != null and path.count(">") < 2:
				_add_numbers(found, "%s>%s" % [path, name_], thing)
		elif typeof(value) < TYPE_RID or typeof(value) >= TYPE_PACKED_BYTE_ARRAY or typeof(value) == TYPE_ARRAY:
			found["%s:%s" % [path, name_]] = str(value)


func _differences(before: Dictionary[String, Variant], after: Dictionary[String, Variant]) -> Array[String]:
	var out: Array[String] = []
	for key: String in before:
		if not after.has(key):
			out.append("%s is gone" % key)
		elif before[key] != after[key]:
			out.append("%s: %s -> %s" % [key, str(before[key]).left(70), str(after[key]).left(70)])
	for key: String in after:
		if not before.has(key):
			out.append("%s is new" % key)
	return out


## The menu is opened in the middle of it, left open for more than a second and shut.
func _stands_still(root: Node, what: String) -> void:
	assert_gt(_differences(_print_of(root), await _later(root)).size(), 0, "%s: something is going on" % what)
	await _open()
	assert_true(GameClock.is_stopped(), what)
	var before: Dictionary[String, Variant] = _print_of(root)
	var words: String = _hud._subtitle.text
	var clock: int = GameClock.msec()
	for picture: int in PICTURES:
		OS.delay_msec(PICTURE_MSEC)
		await get_tree().process_frame
	var moved: Array[String] = _differences(before, _print_of(root))
	assert_eq(moved.size(), 0, "%s: %s" % [what, "\n".join(moved.slice(0, 25))])
	assert_eq(_hud._subtitle.text, words)
	assert_eq(GameClock.msec(), clock)
	_go_on()
	assert_false(get_tree().paused)
	assert_almost_eq(GameClock.msec(), clock, 20, "its clock goes on from there")
	assert_gt(_differences(before, await _later(root)).size(), 0, "%s: and it goes on" % what)


func _later(root: Node) -> Dictionary[String, Variant]:
	await wait_physics_frames(4)
	return _print_of(root)


# ---- the scenes ------------------------------------------------------------------------------------------------------

func test_the_bridge_falls_and_they_talk() -> void:
	var level: Node3D = await _level("res://levels/riverside_road/riverside_road.tscn")
	var story: RiversideStory = level.get(&"story") as RiversideStory
	story.intro.end()
	_player.global_position = RiversideKit.to_world(Vector3(1504.4, 10.4, -9.0))
	story.talk.play([["ARM", "S4_SMART"], ["ARM", "S4_NOBODY"]], _player.global_position)
	var bridge: BridgeCollapse = level.get(&"collapse") as BridgeCollapse
	await wait_until(func() -> bool: return bridge.state == BridgeCollapse.State.FALLING, 5.0)
	await wait_seconds(BridgeCollapse.DREAD + 0.2)
	await _stands_still(level, "the bridge")
	await wait_seconds(BridgeCollapse.fall_seconds())
	assert_true(bridge.is_down(), "and comes down after it")


func test_the_locusts() -> void:
	var level: Node3D = await _level("res://levels/steppe_road/steppe_road.tscn")
	var swarm: LocustSwarm = (level.get(&"story") as SteppeStory).swarm
	_player.global_position = swarm.to_global(Vector3(-6.0, 0.5, 0.0))
	swarm._apply_coming()
	swarm._apply_burst(0.0)
	await wait_seconds(2.5)
	await _stands_still(level, "the locusts")


func test_she_hunts_in_the_corn() -> void:
	var level: Node3D = await _level("res://levels/steppe_road/steppe_road.tscn")
	var story: SteppeStory = level.get(&"story") as SteppeStory
	story._enter(SteppeStory.Phase.FIELD)
	story._start_in_the_field()
	await wait_seconds(3.0)
	assert_true(story.field.is_on)
	Input.action_press(&"move_forward")
	await wait_seconds(1.0)
	await _stands_still(level, "the corn")


func test_the_farmer_runs_after_them() -> void:
	var level: Node3D = await _level("res://levels/farmstead/farmstead.tscn")
	(level.get(&"story") as Node).set_physics_process(false)
	var hunters: FarmHunters = level.get(&"hunters") as FarmHunters
	_player.global_position = Vector3(60.0, 0.2, -52.0)
	hunters.wake_farmer(Vector3(60.0, 0.1, -76.0))
	await wait_physics_frames(3)
	hunters.farmer.selector.current = 1
	hunters.farmer._enter(Zorka.State.CHASE, 0.0)
	await wait_seconds(0.8)
	assert_eq(hunters.farmer.state, Zorka.State.CHASE)
	await _stands_still(level, "the farmer")


func test_the_last_ride() -> void:
	var level: Node3D = await _level("res://levels/farmstead/farmstead.tscn")
	(level.get(&"story") as Node).set_physics_process(false)
	var truck: PickupTruck = (level.get(&"pickup") as FarmPickup).vehicle as PickupTruck
	var finale: FarmFinale = level.get(&"finale") as FarmFinale
	truck.occupants[0] = 1
	_player.vehicle = truck
	_player.seat = 0
	truck.set_engine(Vehicle.EngineState.RUNNING)
	for mark: String in ["trigger_farm_exit", "marker_exit_stall"]:
		truck.global_position = SteppeKit.marker(level.get(&"farm") as Node3D, mark) + Vector3(1.0, 0.4, 0.0)
		finale.tick(0.1, true)
	finale.show.clock = FarmFinaleShow.TORN - 0.4
	await wait_seconds(0.3)
	await _stands_still(level, "the last ride")


# ---- the menu --------------------------------------------------------------------------------------------------------

func test_a_line_is_typed_on_from_the_letter_it_stopped_at() -> void:
	_hud.show_subtitle("N1_SPK_ARMAN", "S4_SMART", Color.WHITE)
	await wait_process_frames(12)
	await _open()
	var words: int = _hud._subtitle.typer.shown
	for picture: int in PICTURES:
		OS.delay_msec(PICTURE_MSEC)
		await get_tree().process_frame
	assert_eq(_hud._subtitle.typer.shown, words)
	_go_on()
	await get_tree().process_frame
	assert_between(_hud._subtitle.typer.shown, words, words + 4, "no letter is skipped")


func test_who_lets_go_of_a_key_behind_the_menu_has_let_go_of_it() -> void:
	var heard: Array[StringName] = []
	var ear: Ear = Ear.new()
	ear.heard = heard
	add_child_autofree(ear)
	Input.action_press(&"interact")
	Input.action_press(&"move_forward")
	await _open()
	Input.action_release(&"interact")
	_go_on()
	await get_tree().process_frame
	assert_has(heard, &"interact")
	assert_does_not_have(heard, &"move_forward", "this one is still held")
	assert_true(Input.is_action_pressed(&"move_forward"))


class Ear:
	extends Node
	var heard: Array[StringName] = []

	func _unhandled_input(event: InputEvent) -> void:
		for action: StringName in [&"interact", &"move_forward"] as Array[StringName]:
			if event.is_action_released(action):
				heard.append(action)


func test_esc_goes_one_step_back_and_then_on() -> void:
	await _open()
	var esc: InputEventAction = InputEventAction.new()
	esc.action = &"pause"
	esc.pressed = true
	_menu._open_settings()
	_menu._unhandled_input(esc)
	assert_true(_menu._main_panel.visible, "out of the settings")
	assert_true(get_tree().paused)
	_menu._unhandled_input(esc)
	assert_false(get_tree().paused, "and on with the game")


func test_the_settings_work_in_a_stopped_game() -> void:
	await _open()
	assert_true(_menu._settings.can_process())
	var before: float = Settings.volume_music
	var heard: Array[int] = [0]
	var count: Callable = func() -> void: heard[0] += 1
	Settings.applied.connect(count)
	Settings.volume_music = 0.35
	Settings.apply()
	Settings.applied.disconnect(count)
	assert_eq(heard[0], 1)
	Settings.volume_music = before
	Settings.apply()


func test_with_others_nothing_stops_and_the_menu_says_so() -> void:
	assert_true(PauseMenu.stops_for(true, 0, false))
	assert_false(PauseMenu.stops_for(true, 1, false), "a friend plays along")
	assert_false(PauseMenu.stops_for(false, 1, false), "a guest stops nobody's game")
	assert_false(PauseMenu.stops_for(true, 0, true), "on the way into the next level")
	await _open()
	assert_eq(_menu._state.text, "UI_GAME_STOPPED")
	for key: String in ["UI_GAME_STOPPED", "UI_GAME_GOES_ON"]:
		assert_ne(tr(key), key)


func test_the_way_out_leaves_no_stopped_game_behind() -> void:
	await _open()
	watch_signals(_menu)
	_menu._to_main_menu()
	assert_false(get_tree().paused)
	assert_eq(Engine.time_scale, 1.0)
	assert_signal_emitted(_menu, "main_menu_requested")
	await _open()
	_ui.remove_child(_menu)
	assert_false(get_tree().paused, "nor does a menu that is taken away")
	_menu.free()


# ---- so that it stays so ---------------------------------------------------------------------------------------------

## A `create_timer(seconds)` runs on behind a pause by default, and the clock of the engine does so too.
func test_no_timer_and_no_clock_of_the_game_runs_behind_the_pause() -> void:
	for folder: String in ["res://game", "res://levels"]:
		for path: String in _scripts(folder):
			# The effects of the renderer are timed by it; the levels of the first tests are not played.
			if path.begins_with("res://levels/test/") or path.begins_with("res://game/rendering/"):
				continue
			var number: int = 0
			for line: String in FileAccess.get_file_as_string(path).split("\n"):
				number += 1
				if line.strip_edges().begins_with("#"):
					continue
				assert_false(line.contains("Time.get_ticks_msec"), "%s:%d: GameClock.msec()" % [path, number])
				if line.contains("create_timer("):
					assert_true(line.contains(", false"), "%s:%d: create_timer(seconds, false)" % [path, number])


func _scripts(folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for name_: String in DirAccess.get_files_at(folder):
		if name_.ends_with(".gd"):
			found.append(folder.path_join(name_))
	for name_: String in DirAccess.get_directories_at(folder):
		found.append_array(_scripts(folder.path_join(name_)))
	return found
