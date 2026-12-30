extends GutTest
## What a scene has taken from a player comes back: the feet of one who died in it, the phone's screen after a cutscene.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")


func _player() -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	add_child_autofree(player)
	return player


func test_whoever_gets_up_again_can_walk_and_sees_as_before() -> void:
	var player: Player = _player()
	player.feet_locked = true
	player.fov_override = 40.0
	player.respawn.rpc_id(1, Vector3.ZERO)
	assert_false(player.feet_locked)
	assert_eq(player.fov_override, 0.0)


func test_the_curtain_takes_the_phone_too() -> void:
	var player: Player = _player()
	player.pocket_light.shine(PocketLight.Kind.PHONE)
	var screen: PhoneScreen = player.pocket_light.get_node(^"PhoneScreen") as PhoneScreen
	HudCurtain.lower(self)
	assert_false(screen.visible)
	HudCurtain.raise(self)
	assert_true(screen.visible)


## What opens or shuts behind the curtain is so when it rises.
func test_the_curtain_rises_on_what_was_opened_and_shut_behind_it() -> void:
	var player: Player = _player()
	var screen: PhoneScreen = player.pocket_light.get_node(^"PhoneScreen") as PhoneScreen
	HudCurtain.lower(self)
	player.pocket_light.shine(PocketLight.Kind.PHONE)
	assert_false(screen.visible, "still down")
	assert_true(screen.ui.visible, "but it works")
	HudCurtain.raise(self)
	assert_true(screen.visible)
	HudCurtain.lower(self)
	player.pocket_light.shine(PocketLight.Kind.NONE)
	HudCurtain.raise(self)
	assert_false(screen.visible, "put away meanwhile")
