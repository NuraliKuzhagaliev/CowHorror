extends GutTest
## The lobby shows the Steam lobby code under the invite button, and only while there is a lobby.

const LOBBY: PackedScene = preload("res://ui/lobby/lobby.tscn")


func test_the_code_is_shown_only_in_a_steam_lobby() -> void:
	var lobby: Control = add_child_autofree(LOBBY.instantiate()) as Control
	Net.steam.lobby_id = 0
	lobby.call(&"open")
	var label: Label = lobby.get("_code_label") as Label
	assert_not_null(label)
	assert_false(label.visible)
	Net.steam.lobby_id = 1234567
	lobby.call(&"open")
	assert_true(label.visible)
	assert_true(label.text.contains("1234567"), label.text)
	Net.steam.lobby_id = 0
