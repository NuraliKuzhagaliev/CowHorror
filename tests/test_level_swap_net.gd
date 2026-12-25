extends GutTest
## The level changes while a guest still asks for something in the old one ("let me off this bike"). The old level used to
## go in the middle of reading the network, the request found a thing out of the tree, and the host's game crashed (2026-12-26).

const FIRST: String = "res://levels/sandbox/sandbox.tscn"
const NEXT: String = "res://levels/sandbox/sandbox_b.tscn"


## The part of Main that a change of level needs.
class Peer:
	extends Node
	var world: Node = Node.new()
	var loader: LevelLoader = LevelLoader.new()

	func _init(side_name: String) -> void:
		name = side_name
		world.name = "World"
		loader.name = "LevelLoader"
		loader.container = world
		add_child(world)
		world.add_child(loader)

	func level() -> Node:
		return world.get_node_or_null(^"Level")


## Asks in every frame, after everything else in it.
class Impatient:
	extends Node
	var bike: Vehicle
	var asked: int = 0

	func _ready() -> void:
		process_priority = 1000

	func _process(_delta: float) -> void:
		if is_instance_valid(bike) and bike.is_inside_tree():
			bike.request_exit()
			asked += 1


func _add_bike(side: Peer) -> Vehicle:
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "TestBike"
	side.level().add_child(bike)
	return bike


func test_a_guest_may_ask_until_the_very_last_moment() -> void:
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var port: int = 20000 + randi() % 9000
	assert_eq(server.create_server(port, 4), OK)
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", port), OK)
	var sides: Array[Peer] = [Peer.new("SwapHost"), Peer.new("SwapGuest")]
	var peers: Array[ENetMultiplayerPeer] = [server, joiner]
	for index: int in 2:
		var api: SceneMultiplayer = SceneMultiplayer.new()
		api.multiplayer_peer = peers[index]
		get_tree().set_multiplayer(api, NodePath(String(get_path()) + "/" + sides[index].name))
		add_child(sides[index])
	await wait_until(func() -> bool: return joiner.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 5.0)
	for side: Peer in sides:
		side.loader.show_level(load(FIRST) as PackedScene)
	_add_bike(sides[0])
	var guest: Impatient = Impatient.new()
	guest.bike = _add_bike(sides[1])
	sides[1].add_child(guest)
	await wait_seconds(0.5)
	assert_gt(guest.asked, 5)
	sides[0].loader.change_level(NEXT)
	await wait_for_signal(sides[0].loader.level_ready, 10.0)
	for side: Peer in sides:
		assert_eq(side.level().scene_file_path, NEXT, side.name)
	for side: Peer in sides:
		var path: NodePath = side.get_path()
		side.multiplayer.multiplayer_peer.close()
		remove_child(side)
		side.free()
		get_tree().set_multiplayer(null, path)
