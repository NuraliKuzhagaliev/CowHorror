extends GutTest
## The meeting under the bridge: whoever comes rolls up and rings, ready is a bell, and nobody is let out by accident.

const LOBBY: PackedScene = preload("res://ui/lobby/lobby.tscn")

var _lobby: Lobby
var _bells: int = 0


func before_each() -> void:
	Net.registry = PlayerRegistry.new()
	Net.steam.lobby_id = 0
	_lobby = add_child_autofree(LOBBY.instantiate()) as Lobby
	_bells = 0


func after_each() -> void:
	Net.registry = PlayerRegistry.new()


func _open() -> void:
	_lobby.open()
	_lobby.riders.rang.connect(func(_hero: int) -> void: _bells += 1)


func _come(peer_id: int, character: int, is_ready: bool = false) -> void:
	Net.registry.entries[peer_id] = {"character": character, "ready": is_ready}
	Net.registry_changed.emit()


func _play(seconds: float) -> void:
	for step: int in int(seconds / 0.05):
		_lobby.riders.advance(0.05)


func _row(called: String) -> CameraRow:
	return _lobby.find_child(called, true, false) as CameraRow


func test_while_nobody_has_let_us_in_only_the_way_out_is_open() -> void:
	_open()
	await wait_process_frames(1)
	assert_true(_row("Hero0").disabled)
	assert_true(_row("Start").disabled)
	assert_false(_row("Leave").disabled)
	assert_eq((_lobby.get(&"_message") as Label).text, tr("NET_CONNECTING"))
	watch_signals(_lobby)
	_row("Leave").pressed.emit()
	assert_signal_emitted(_lobby, "leave_requested")


func test_whoever_comes_rolls_up_and_rings_once() -> void:
	_come(1, 0)
	_open()
	assert_eq(_lobby.riders.states[0], LobbyRiders.State.ROLLS, "we come ourselves")
	_play(4.0)
	assert_eq(_lobby.riders.states[0], LobbyRiders.State.STANDS)
	assert_eq(_bells, 1)
	_come(7, 1)
	assert_eq(_lobby.riders.states[1], LobbyRiders.State.ROLLS)
	_play(4.0)
	assert_eq(_bells, 2)
	Net.registry.entries.erase(7)
	Net.registry_changed.emit()
	assert_eq(_lobby.riders.states[1], LobbyRiders.State.AWAY)


func test_who_was_here_before_us_stands_there_already() -> void:
	_open()
	Net.registry.entries[7] = {"character": 2, "ready": false}
	_come(1, 0)
	assert_eq(_lobby.riders.states[2], LobbyRiders.State.STANDS)
	assert_eq(_lobby.riders.states[0], LobbyRiders.State.ROLLS)


func test_ready_is_a_bell_and_a_hand() -> void:
	_come(1, 0)
	_open()
	_come(7, 1)
	_play(4.0)
	_bells = 0
	_come(7, 1, true)
	assert_eq(_lobby.riders.states[1], LobbyRiders.State.WAVES)
	assert_eq(_bells, 1)
	_play(3.0)
	assert_eq(_lobby.riders.states[1], LobbyRiders.State.STANDS)
	_come(7, 1, false)
	assert_eq(_bells, 1, "not ready after all: no bell")


func test_it_says_who_is_awaited_and_start_waits_for_them() -> void:
	_come(1, 0)
	_open()
	assert_false(_row("Start").disabled, "alone one may start")
	_come(7, 3)
	assert_true(_row("Start").disabled)
	assert_string_contains((_lobby.get(&"_message") as Label).text, tr(PlayerRegistry.CHARACTERS[3]))
	_come(7, 3, true)
	assert_false(_row("Start").disabled)
	assert_string_contains((_lobby.get(&"_message") as Label).text, tr("LOBBY_HOST_CAN_START"))


func test_changing_the_hero_brings_the_other_bike() -> void:
	_come(1, 0)
	_open()
	_play(4.0)
	_come(1, 2)
	assert_eq(_lobby.riders.states[0], LobbyRiders.State.AWAY)
	assert_eq(_lobby.riders.states[2], LobbyRiders.State.ROLLS)


func _press(action: StringName) -> void:
	for is_down: bool in [true, false] as Array[bool]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_down
		get_viewport().push_input(event)


func test_a_friends_line_lets_the_host_mute_them() -> void:
	_come(1, 0)
	_open()
	_come(7, 1)
	await wait_process_frames(1)
	_row("Hero1").grab_focus()
	_press(&"ui_accept")
	assert_true(_row("Mute").has_focus(), "the harmless one has the keys")
	_press(&"ui_accept")
	assert_true(_lobby.voice.muted.has(7))
	assert_eq(_row("Hero1").side, tr("LOBBY_MUTED"))
	assert_eq(_row("Mute").text, "LOBBY_UNMUTE")
	_press(&"ui_accept")
	assert_false(_lobby.voice.muted.has(7))
	_press(&"ui_cancel")
	assert_true(_row("Hero1").has_focus(), "back where they were")


## Somebody who never gets ready would keep everybody here: the host can send them away, by the keys alone.
func test_the_host_sends_a_friend_away_with_a_second_press() -> void:
	_come(1, 0)
	_open()
	_come(7, 1)
	await wait_process_frames(1)
	assert_string_contains((_lobby.get(&"_message") as Label).text, tr("LOBBY_FRIEND_HINT"))
	_row("Hero1").grab_focus()
	_press(&"ui_accept")
	await wait_process_frames(2)
	_press(&"ui_down")
	assert_true(_row("Remove").has_focus())
	_press(&"ui_accept")
	assert_eq(_row("Remove").text, "UI_REMOVE_SURE")
	assert_true(Net.get(&"_removed").is_empty())
	_press(&"ui_down")
	assert_eq(_row("Remove").text, "UI_REMOVE_PLAYER", "gone on: thought better of it")
	_press(&"ui_up")
	_press(&"ui_accept")
	_press(&"ui_accept")
	assert_true(_row("Hero1").is_visible_in_tree(), "done: back on the first page")


func test_the_page_of_a_friend_goes_when_they_leave() -> void:
	_come(1, 0)
	_open()
	_come(7, 1)
	await wait_process_frames(1)
	_row("Hero1").pressed.emit()
	assert_true(_row("Remove").is_visible_in_tree())
	Net.registry.entries.erase(7)
	Net.registry_changed.emit()
	assert_false(_row("Remove").is_visible_in_tree())
	assert_true(_row("Hero1").is_visible_in_tree())


func test_the_first_esc_only_goes_to_the_way_out() -> void:
	_come(1, 0)
	_open()
	await wait_process_frames(1)
	watch_signals(_lobby)
	var esc: InputEventAction = InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	get_viewport().push_input(esc)
	assert_signal_not_emitted(_lobby, "leave_requested")
	assert_true(_row("Leave").has_focus())
	get_viewport().push_input(esc)
	assert_signal_emitted(_lobby, "leave_requested")


func test_an_account_name_is_only_ever_text() -> void:
	assert_eq(Lobby.readable("Кирилл ♥ 2006"), "Кирилл  2006", "letters the screen does not have are left out")
	assert_eq(PlayerRegistry.account_of({}), "")
	assert_lte(PlayerRegistry.account_of({"account": "x".repeat(500)}).length(), PlayerRegistry.MAX_ACCOUNT)
	assert_eq(PlayerRegistry.account_of({"account": "a\nb"}), "ab")


func test_start_closes_the_voice_and_the_view_goes_with_the_lobby() -> void:
	_come(1, 0)
	_open()
	Net.started.emit()
	assert_false(_lobby.voice.is_open)
	assert_true(_lobby.visible, "until the loading screen is there")
	assert_true(_row("Start").disabled)
	_lobby.visible = false
	await wait_process_frames(2)
	assert_null(_lobby.get_node_or_null(^"View"), "its pictures are given back")
	assert_null(get_tree().get_first_node_in_group(MenuStage.GROUP))


## Behind the lobby (and the main menu) nothing of the game may move: each move has the still picture drawn again.
func test_the_world_rests_while_it_is_covered() -> void:
	var main: Node = add_child_autofree((load("res://core/main.tscn") as PackedScene).instantiate())
	await wait_process_frames(2)
	var players: Node = main.get_node(^"%Players")
	main.call(&"_build_main_menu")
	var menu: Control = main.get_node(^"UI").get_child(-1) as Control
	assert_true(menu is MainMenu and menu.visible)
	main.call(&"_enter_lobby", "NET_CONNECTING")
	assert_false((main.get_node(^"Screen") as Control).visible)
	assert_false((main.get_node(^"%Hud") as Control).visible)
	assert_false(menu.visible, "an accepted invitation takes the menu away")
	assert_eq(players.process_mode, Node.PROCESS_MODE_DISABLED)
	(main.get_node(^"%Lobby") as Control).visible = false
	assert_true((main.get_node(^"Screen") as Control).visible)
	assert_true((main.get_node(^"%Hud") as Control).visible)
	assert_eq(players.process_mode, Node.PROCESS_MODE_INHERIT)
