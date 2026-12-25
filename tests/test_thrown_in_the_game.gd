extends GutTest
## An empty lighter or a dead flashlight thrown away in the real game. It used to land among the players, Main took it for
## one and bound the HUD to nothing: an error here, but in the exported game the host's copy crashed (2026-12-26).

const MAIN: PackedScene = preload("res://core/main.tscn")

var _main: Node
var _players: Node
var _player: Player


func before_each() -> void:
	_main = add_child_autofree(MAIN.instantiate())
	await wait_physics_frames(3)
	_players = _main.get_node(^"%Players")
	_player = _players.get_child(0) as Player


func _thrown_in(place: Node) -> int:
	return place.get_children().filter(func(node: Node) -> bool: return node is ThrownAway).size()


func test_an_empty_lighter_lands_in_the_level() -> void:
	_player.lighter.call(&"_throw_away")
	await wait_physics_frames(2)
	assert_eq(_thrown_in(_players), 0)
	assert_eq(_thrown_in(_players.get_node(^"../Level")), 1)


func test_a_dead_flashlight_lands_in_the_level() -> void:
	var level: Node = _players.get_node(^"../Level")
	var torch: WorldItem = Graybox.item(level, "DeadTorch", ItemCatalog.data(ItemCatalog.FLASHLIGHT), _player.global_position)
	await wait_physics_frames(2)
	_player.inventory.pick_up(torch)
	var light: Flashlight = _player.get_node(^"%Flashlight") as Flashlight
	light.set(&"_dead_item", torch)
	light.set(&"_throw_clock", 0.01)
	light.call(&"_throw_away", 1.0)
	await wait_physics_frames(2)
	assert_eq(_thrown_in(_players), 0)
	assert_eq(_thrown_in(level), 1)


func test_something_else_among_the_players_is_not_taken_for_one() -> void:
	var stray: Node3D = Node3D.new()
	_players.add_child(stray)
	assert_push_error("Not a player")
	stray.free()
