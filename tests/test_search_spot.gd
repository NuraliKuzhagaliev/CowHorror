extends GutTest
## SearchSpot: items stay dormant until the spot is searched; the state is saved; an empty spot says so.

const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _spot: SearchSpot
var _battery: WorldItem
var _player: Player
var _noise: NoiseSystem


func before_each() -> void:
	_noise = add_child_autofree(NoiseSystem.new())
	_level = add_child_autofree(Node3D.new())
	_battery = ITEM.instantiate() as WorldItem
	_battery.name = "Battery0"
	_battery.data = load("res://game/items/data/battery.tres") as ItemData
	_battery.position = Vector3(0.0, 0.2, 0.0)
	_level.add_child(_battery)
	_spot = SearchSpot.build(_level, "Shelf1", Vector3(1.0, 1.0, 0.4), Vector3(0.0, 0.5, 0.0), Color.GRAY, [&"Battery0"])
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = Vector3(0.0, 0.1, 2.0)
	add_child_autofree(_player)
	await wait_physics_frames(3)


func test_the_items_are_shut_away_until_the_spot_is_searched() -> void:
	assert_true(_battery.dormant)
	assert_false(_battery.visible)
	assert_eq(_battery.collision_layer, 0)
	_spot._on_interacted(_player)
	assert_true(_spot.searched)
	assert_false(_battery.dormant)
	assert_true(_battery.visible)
	assert_eq(_battery.collision_layer, WorldItem.LAYER)


func test_a_spot_with_nothing_says_so_and_a_second_search_too() -> void:
	var empty: SearchSpot = SearchSpot.build(_level, "Drawer", Vector3(0.5, 0.3, 0.5), Vector3(3.0, 0.5, 0.0), Color.GRAY)
	var messages: Array[String] = []
	_player.message_requested.connect(func(key: String) -> void: messages.append(key))
	empty._on_interacted(_player)
	_spot._on_interacted(_player)
	assert_eq(messages, ["MSG_NOTHING_HERE"] as Array[String], "the empty spot only; the full one gave its items")
	_spot._on_interacted(_player)
	assert_eq(messages.size(), 2, "searched again: nothing here")


func test_the_state_round_trips_and_can_be_taken_back() -> void:
	assert_eq(_spot.get_state(), {"searched": false})
	_spot.set_state({"searched": true})
	assert_false(_battery.dormant)
	assert_eq(_spot.get_state(), {"searched": true})
	_spot.set_state({"searched": false})
	assert_true(_battery.dormant, "a reload to before the search shuts it again")


func test_a_snapshot_restored_while_shut_away_is_kept_until_it_comes_out() -> void:
	var at: Vector3 = Vector3(4.0, 0.2, 0.0)
	_battery.set_state({"state": WorldItem.State.IN_WORLD, "pos": [at.x, at.y, at.z]})
	assert_gt(_battery.global_position.distance_to(at), 1.0, "not moved while dormant")
	_spot._on_interacted(_player)
	assert_lt(_battery.global_position.distance_to(at), 0.1, "applied when it comes out")


func test_the_noise_of_rummaging_is_reported() -> void:
	var heard: Array[float] = []
	_noise.noise_made.connect(func(_at: Vector3, radius: float, _kind: int, _peer: int) -> void: heard.append(radius))
	_spot._on_interacted(_player)
	assert_eq(heard, [SearchSpot.NOISE_RADIUS] as Array[float])
