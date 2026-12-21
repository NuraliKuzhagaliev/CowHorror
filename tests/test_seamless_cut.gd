extends GutTest
## One level turns into the next unnoticed (docs/MAP_EDGES.md): alone in the real game, the field into the farm; and with
## a host and a client in one process (ENet), each with its own world.

const MAIN: PackedScene = preload("res://core/main.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const NEXT: String = "res://levels/sandbox/sandbox_b.tscn"


## The part of Main that a change of level needs.
class PeerSide:
	extends Node
	var screen: SubViewportContainer = SubViewportContainer.new()
	var world: SubViewport = SubViewport.new()
	var loader: LevelLoader = LevelLoader.new()
	var cut: SeamlessCut
	var was_hidden: bool = false

	func _init(side_name: String) -> void:
		name = side_name
		screen.name = "Screen"
		world.name = "SubViewport"
		world.own_world_3d = true
		world.size = Vector2i(64, 64)
		loader.name = "LevelLoader"
		loader.container = world
		screen.add_child(world)
		world.add_child(loader)
		add_child(screen)
		cut = SeamlessCut.create(screen)
		add_child(cut)

	func _ready() -> void:
		loader.loading_changed.connect(func(is_loading: bool) -> void:
			was_hidden = was_hidden or is_loading
			if not is_loading:
				cut.open())
		loader.swapping.connect(func(is_in_place: bool) -> void:
			if is_in_place:
				cut.arrive(level())
			else:
				cut.leave(level()))
		loader.level_ready.connect(func() -> void: cut.place_team(level(), Vector3(0.0, 0.0, 4.0)))

	func level() -> Node3D:
		return world.get_node_or_null(^"Level") as Node3D

	func player(peer: int) -> Player:
		return world.get_node(str(peer)) as Player


func test_places_in_the_team_turn_with_the_way_and_nobody_stands_in_another() -> void:
	# They walk along +Z: to the right is -X.
	var at: Dictionary[int, Vector3] = {1: Vector3(10.0, 2.0, 50.0), 2: Vector3(8.0, 2.0, 50.0), 3: Vector3(9.0, 2.0, 51.5), 4: Vector3(9.0, 2.0, 48.5)}
	var places: Dictionary[int, Vector2] = SeamlessCut.places_of(at, PI)
	assert_almost_eq(places[1], Vector2(-1.0, 0.0), Vector2.ONE * 0.01)
	assert_almost_eq(places[2], Vector2(1.0, 0.0), Vector2.ONE * 0.01)
	assert_almost_eq(places[3], Vector2(0.0, 1.5), Vector2.ONE * 0.01, "ahead")
	assert_almost_eq(places[4], Vector2(0.0, -1.5), Vector2.ONE * 0.01, "behind")
	# Far apart along the way: brought nearer, one behind another would be one in another.
	at = {1: Vector3(0.0, 0.0, 0.0), 2: Vector3(0.0, 0.0, 40.0), 3: Vector3(0.0, 0.0, 41.0), 4: Vector3(0.0, 0.0, 42.0)}
	places = SeamlessCut.places_of(at, PI)
	for one: int in places:
		assert_between(places[one].y, -SeamlessCut.ALONG, SeamlessCut.ALONG)
		for other: int in places:
			if other > one:
				assert_gt(places[one].distance_to(places[other]), SeamlessCut.ELBOW_ROOM - 0.01, "%d and %d" % [one, other])


func test_the_field_turns_into_the_farm_before_the_level_changes() -> void:
	var level: Node3D = add_child_autofree((load("res://levels/steppe_road/steppe_road.tscn") as PackedScene).instantiate()) as Node3D
	await wait_physics_frames(2)
	var green: MeshInstance3D = level.find_child(CornTurning.FIELD, true, false) as MeshInstance3D
	var yellow: MeshInstance3D = green.get_node(^"FarmCorn") as MeshInstance3D
	assert_almost_eq(green.get_aabb().position.y, yellow.get_aabb().position.y, 2.0)
	var indices: PackedInt32Array = green.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var points: PackedVector3Array = green.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var last: float = -INF
	for index: int in indices:
		last = maxf(last, points[index].z)
	assert_lt(last, CornTurning.ALL_Z + 2.0, "none of the steppe's own where the farm begins")
	assert_gt(yellow.get_aabb().position.z, CornTurning.FROM_Z - 2.0)
	var mark: Vector3 = SteppeKit.marker(level.get(&"steppe") as Node3D, SteppeStory.FARM_MARK)
	assert_gt(mark.z - SteppeStory.FARM_REACH, CornTurning.ALL_Z, "the change comes after it")


func test_alone_the_field_becomes_the_farm_without_a_loading_screen() -> void:
	var main: Node = add_child_autofree(MAIN.instantiate())
	await wait_process_frames(3)
	var chapters: ChapterDirector = main.get(&"_chapters")
	chapters.profile_path = "user://test_profile_cut.cfg"
	chapters.save_path = "user://test_save_cut.json"
	chapters.cooldown_msec = 0
	main.call(&"_go_to_level", SteppeStory.LEVEL_INDEX)
	await wait_physics_frames(5)
	var steppe: Node3D = main.get_node(^"Screen/SubViewport/Level") as Node3D
	var travel: Vector3 = steppe.get(&"exit_travel")
	var heading: float = atan2(-travel.x, -travel.z)
	var player: Player = main.get_node(^"Screen/SubViewport/Players/1") as Player
	var mark: Vector3 = SteppeKit.marker(steppe.get(&"steppe") as Node3D, SteppeStory.FARM_MARK)
	(steppe.get(&"story") as Node).set_physics_process(false)
	player.respawn.rpc_id(1, mark + Vector3.UP * 0.2)
	player.rotation.y = heading + 0.3
	player.set_pitch(-0.2)
	await wait_physics_frames(3)
	var shown: Array[bool] = [false]
	(main.get_node(^"%Loading") as Control).visibility_changed.connect(func() -> void: shown[0] = true)
	chapters.complete_chapter(1, true)
	await wait_physics_frames(6)
	var farm: Node3D = main.get_node(^"Screen/SubViewport/Level") as Node3D
	assert_true(farm.get(&"story") is FarmsteadStory)
	assert_false(shown[0], "no loading screen")
	assert_almost_eq(player.rotation.y, 0.3, 0.01, "looks the same way past the way ahead")
	assert_almost_eq(player.get_pitch(), -0.2, 0.01)
	var spawn: Vector3 = farm.get(&"spawn_point")
	assert_lt((player.global_position - spawn - Vector3(0.0, 0.0, SeamlessCut.BEHIND_SPAWN)).length(), 1.0)
	assert_eq(FarmsteadRules.corn_at(player.global_position), FarmsteadRules.Corn.SAFE)
	assert_almost_eq((farm.get_node(^"Sky") as WorldEnvironment).environment.sky_rotation.y, -heading, 0.001)
	await wait_process_frames(10)
	assert_false((main.get(&"_cut") as SeamlessCut).is_covering)
	assert_ne((main.get_node(^"Screen/SubViewport/Players") as Node).process_mode, Node.PROCESS_MODE_DISABLED)
	assert_null(main.get_node(^"UI").find_child("*ChapterCard*", false, false))
	await wait_seconds(SeamlessCut.SAVE_AFTER + 0.8)
	assert_eq((main.get(&"_checkpoints") as CheckpointService).last.get("checkpoint_id", ""), "cp2_0")


## Who rides into the cut rides on: in the saddle of one of the farm's bikes, at the same speed, the same way.
func test_a_rider_comes_out_of_the_field_on_a_bike() -> void:
	var main: Node = add_child_autofree(MAIN.instantiate())
	await wait_process_frames(3)
	var chapters: ChapterDirector = main.get(&"_chapters")
	chapters.profile_path = "user://test_profile_cut.cfg"
	chapters.save_path = "user://test_save_cut.json"
	chapters.cooldown_msec = 0
	main.call(&"_go_to_level", SteppeStory.LEVEL_INDEX)
	await wait_physics_frames(5)
	var steppe: Node3D = main.get_node(^"Screen/SubViewport/Level") as Node3D
	var travel: Vector3 = steppe.get(&"exit_travel")
	var heading: float = atan2(-travel.x, -travel.z)
	var player: Player = main.get_node(^"Screen/SubViewport/Players/1") as Player
	var mark: Vector3 = SteppeKit.marker(steppe.get(&"steppe") as Node3D, SteppeStory.FARM_MARK)
	(steppe.get(&"story") as Node).set_physics_process(false)
	player.respawn.rpc_id(1, mark + Vector3.UP * 0.2)
	var ride: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	ride.name = "TestBike"
	steppe.add_child(ride)
	ride.global_position = mark + Vector3.UP * 0.2
	ride.rotation.y = heading + 0.1
	await wait_physics_frames(3)
	ride.seat(player)
	await wait_physics_frames(2)
	ride.speed = 4.0
	assert_eq(Vehicle.of_peer(1, get_tree()), ride)
	chapters.complete_chapter(1, true)
	await wait_physics_frames(6)
	var farm: Node3D = main.get_node(^"Screen/SubViewport/Level") as Node3D
	var bike: Vehicle = Vehicle.of_peer(1, get_tree())
	assert_not_null(bike, "still riding")
	if bike != null:
		assert_eq(bike.get_parent(), farm, "one of the farm's bikes")
		assert_almost_eq(wrapf(bike.rotation.y, -PI, PI), 0.1, 0.05, "the same way past the way ahead")
		assert_gt(bike.speed, 1.0, "rolling on")
		assert_false(FarmFence.is_inside(bike.global_position))
	assert_lt(player.global_position.distance_to(farm.get(&"spawn_point") as Vector3), SeamlessCut.BEHIND_SPAWN + 3.0)


func test_a_client_goes_on_as_it_went_and_the_host_places_it() -> void:
	var host: PeerSide = PeerSide.new("CutHost")
	var client: PeerSide = PeerSide.new("CutClient")
	var port: int = 20000 + randi() % 9000
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(port, 4), OK)
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", port), OK)
	var apis: Array[SceneMultiplayer] = [SceneMultiplayer.new(), SceneMultiplayer.new()]
	apis[0].multiplayer_peer = server
	apis[1].multiplayer_peer = joiner
	var sides: Array[PeerSide] = [host, client]
	for index: int in 2:
		get_tree().set_multiplayer(apis[index], NodePath(String(get_path()) + "/" + sides[index].name))
		add_child(sides[index])
	await wait_until(func() -> bool: return joiner.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 5.0)
	var id: int = apis[1].get_unique_id()
	for side: PeerSide in sides:
		side.loader.show_level(load("res://levels/sandbox/sandbox.tscn") as PackedScene)
		for peer: int in [1, id]:
			var player: Player = PLAYER.instantiate() as Player
			player.name = str(peer)
			player.position = Vector3(0.0 if peer == 1 else 1.5, 0.1, 9.0)
			side.world.add_child(player)
	await wait_seconds(0.5)
	var own: Player = client.player(id)
	own.rotation.y = 0.7
	own.set_pitch(0.25)
	var old: Array[Node3D] = [host.level(), client.level()]
	host.loader.preload_level(NEXT)
	await wait_seconds(0.5)
	assert_eq(client.level(), old[1], "read ahead, not shown")
	host.loader.change_level(NEXT, true)
	await wait_for_signal(host.loader.level_ready, 10.0)
	await wait_seconds(0.6)
	for side: PeerSide in sides:
		assert_eq(side.level().scene_file_path, NEXT)
		assert_false(side.was_hidden, "%s: no loading screen" % side.name)
		assert_false(side.cut.is_covering, side.name)
	assert_almost_eq(own.rotation.y, 0.7, 0.01)
	assert_almost_eq(own.get_pitch(), 0.25, 0.01)
	var apart: Vector3 = own.global_position - host.player(1).global_position
	assert_almost_eq(apart.x, 1.5, 0.3, "side by side as before")
	for side: PeerSide in [client, host]:
		var path: NodePath = side.get_path()
		remove_child(side)
		side.free()
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in apis:
		api.multiplayer_peer.close()
