extends GutTest
## One level turns into the next under the wheels of the team (docs/MAP_EDGES.md): alone in the real game, the field into the farm; and with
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
		loader.closing.connect(cut.close)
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


func test_without_a_join_they_keep_their_places_in_the_team_and_nobody_stands_in_another() -> void:
	var at: Dictionary[int, Vector3] = {1: Vector3(8.0, 2.0, 50.0), 2: Vector3(10.0, 2.0, 50.0), 3: Vector3(9.0, 2.0, 48.5), 4: Vector3(9.0, 2.0, 51.5)}
	var places: Dictionary[int, Vector2] = SeamlessCut.places_of(at)
	assert_almost_eq(places[1], Vector2(-1.0, 0.0), Vector2.ONE * 0.01)
	assert_almost_eq(places[2], Vector2(1.0, 0.0), Vector2.ONE * 0.01)
	assert_almost_eq(places[3], Vector2(0.0, 1.5), Vector2.ONE * 0.01, "ahead")
	assert_almost_eq(places[4], Vector2(0.0, -1.5), Vector2.ONE * 0.01, "behind")
	# Far apart along the way: brought nearer, one behind another would be one in another.
	at = {1: Vector3(0.0, 0.0, 0.0), 2: Vector3(0.0, 0.0, 40.0), 3: Vector3(0.0, 0.0, 41.0), 4: Vector3(0.0, 0.0, 42.0)}
	places = SeamlessCut.places_of(at)
	for one: int in places:
		assert_between(places[one].y, -SeamlessCut.ALONG, SeamlessCut.ALONG)
		for other: int in places:
			if other > one:
				assert_gt(places[one].distance_to(places[other]), SeamlessCut.ELBOW_ROOM - 0.01, "%d and %d" % [one, other])


## The steppe's corn and the farm's are the same rows of the same picture, so nothing changes at the cut.
func test_both_fields_wear_the_same_corn() -> void:
	var here: PackedByteArray = FileAccess.get_file_as_bytes("res://assets/steppe/models/env_steppe_loc03_tex_l3_corn_row.png")
	var farms: PackedStringArray = Array(DirAccess.get_files_at("res://assets/farm/models")).filter(
		func(file: String) -> bool: return file.ends_with("_tex_l3_corn_row.png"))
	assert_gt(here.size(), 0)
	assert_gt(farms.size(), 0)
	for file: String in farms:
		assert_eq(FileAccess.get_file_as_bytes("res://assets/farm/models/" + file), here, file)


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
	var join: Transform3D = steppe.get(&"exit_join")
	var player: Player = main.get_node(^"Screen/SubViewport/Players/1") as Player
	var mark: Vector3 = SteppeKit.marker(steppe.get(&"steppe") as Node3D, "path_field_guide_20")
	(steppe.get(&"story") as Node).set_physics_process(false)
	player.respawn.rpc_id(1, mark + Vector3.UP * 0.2)
	player.rotation.y = PI + 0.3
	player.set_pitch(-0.2)
	await wait_physics_frames(3)
	# Another test may have left a hunt on its way over the cut.
	FieldRide._on_the_way = null
	var shown: Array[bool] = [false]
	(main.get_node(^"%Loading") as Control).visibility_changed.connect(func() -> void: shown[0] = true)
	var astray: Array[float] = [0.0]
	var camera: Camera3D = player.camera()
	# In every picture of the new level the view is the player's own, not still at the old level's place.
	var look: Callable = func() -> void:
		if (main.get_node(^"Screen/SubViewport/Level") as Node3D).get(&"story") is FarmsteadStory:
			astray[0] = maxf(astray[0], camera.global_position.distance_to(player.global_position))
	get_tree().process_frame.connect(look)
	chapters.complete_chapter(1, true)
	await wait_physics_frames(6)
	get_tree().process_frame.disconnect(look)
	assert_between(astray[0], 0.5, 3.0, "metres between the eye and the body")
	var farm: Node3D = main.get_node(^"Screen/SubViewport/Level") as Node3D
	assert_true(farm.get(&"story") is FarmsteadStory)
	assert_false(shown[0], "no loading screen")
	assert_almost_eq(player.rotation.y, 0.3, 0.01, "looks the same way past the way ahead")
	assert_almost_eq(player.get_pitch(), -0.2, 0.01)
	assert_almost_eq(player.global_position, join * mark, Vector3.ONE * 0.4, "at the same place of the same field, on the ground")
	assert_false((main.get(&"_cut") as SeamlessCut).get(&"_black").visible, "no black either")
	var hunters: FarmHunters = (farm.get(&"story") as Node).get(&"_hunters") as FarmHunters
	assert_eq(hunters.corn_for(player), FarmsteadRules.Corn.SAFE, "nobody is hers on the way in")
	assert_almost_eq(wrapf(SkyRig.of(farm).heading + FieldJoin.HALF_TURN, 0.0, 360.0), SteppeNight.HEADING, 0.001, "the moon stands where it stood")
	await wait_until(func() -> bool: return not (main.get(&"_cut") as SeamlessCut).is_covering, SeamlessCut.PLACED_LIMIT + 1.0)
	await wait_process_frames(2)
	assert_false((main.get(&"_cut") as SeamlessCut).is_covering)
	assert_ne((main.get_node(^"Screen/SubViewport/Players") as Node).process_mode, Node.PROCESS_MODE_DISABLED)
	assert_null(main.get_node(^"UI").find_child("*ChapterCard*", false, false))
	var service: CheckpointService = main.get(&"_checkpoints")
	assert_true(service.last.is_empty(), "no checkpoint in the middle of the field")
	await wait_seconds(SeamlessCut.QUIET_SECONDS)
	player.respawn.rpc_id(1, (farm.get(&"spawn_point") as Vector3) + Vector3(6.0, 0.0, -1.0))
	await wait_seconds(0.5)
	assert_eq(service.last.get("checkpoint_id", ""), "cp2_0", "but level with the first one, wherever on the track")


## Who rides into the cut rides on: in the saddle of one of the farm's bikes, the same way, as fast as before, but no faster than a bike goes.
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
	var join: Transform3D = steppe.get(&"exit_join")
	var player: Player = main.get_node(^"Screen/SubViewport/Players/1") as Player
	var mark: Vector3 = SteppeKit.marker(steppe.get(&"steppe") as Node3D, "path_field_guide_20")
	(steppe.get(&"story") as Node).set_physics_process(false)
	player.respawn.rpc_id(1, mark + Vector3.UP * 0.2)
	var ride: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	ride.name = "TestBike"
	steppe.add_child(ride)
	ride.global_position = mark + Vector3.UP * 0.2
	ride.rotation.y = PI + 0.1
	await wait_physics_frames(3)
	ride.seat(player)
	await wait_physics_frames(2)
	ride.speed = 14.0
	assert_eq(Vehicle.of_peer(1, get_tree()), ride)
	chapters.complete_chapter(1, true)
	await wait_physics_frames(6)
	var farm: Node3D = main.get_node(^"Screen/SubViewport/Level") as Node3D
	var bike: Vehicle = Vehicle.of_peer(1, get_tree())
	assert_not_null(bike, "still riding")
	if bike != null:
		assert_eq(bike.get_parent(), farm, "one of the farm's bikes")
		assert_almost_eq(wrapf(bike.rotation.y, -PI, PI), 0.1, 0.05, "the same way past the way ahead")
		assert_almost_eq(bike.max_speed, SteppeStory.RIDE_SPEED * VehicleRules.FRIEND_LEAD, 0.01, "as fast as on the road, no faster")
		assert_false(FarmFence.is_inside(bike.global_position))
	assert_lt(player.global_position.distance_to(join * mark), SeamlessCut.GLIDE_LIMIT * 14.0)
	await wait_until(func() -> bool: return not (main.get(&"_cut") as SeamlessCut).is_covering, SeamlessCut.PLACED_LIMIT + 1.0)
	await wait_physics_frames(2)
	if bike != null:
		assert_between(bike.speed, 3.0, bike.max_speed + 0.1, "rolling on at the speed of the road")
		assert_eq(bike.process_mode, Node.PROCESS_MODE_INHERIT)


## Round the cut both levels show the same field: the same ground under the same points, the same corn and the same lamps.
func test_both_levels_show_the_same_field_round_the_cut() -> void:
	var steppe: Node3D = add_child_autofree((load("res://levels/steppe_road/steppe_road.tscn") as PackedScene).instantiate())
	(steppe.get(&"story") as Node).set_physics_process(false)
	await wait_physics_frames(4)
	var here: Dictionary[Vector2, float] = {}
	for along: int in range(150, 420, 15):
		for aside: int in [-30, -8, 0, 8, 30]:
			var at: Vector3 = Vector3(80.0 + aside, 0.0, along)
			here[Vector2(at.x, at.z)] = _ground(steppe, FieldJoin.TO_FARM.affine_inverse() * at) + FieldJoin.TO_FARM.origin.y
	var chunks: Dictionary[String, Vector3] = _things(steppe, FieldJoin.TO_FARM)
	remove_child(steppe)
	var farm: Node3D = add_child_autofree((load("res://levels/farmstead/farmstead.tscn") as PackedScene).instantiate())
	(farm.get(&"story") as Node).set_physics_process(false)
	await wait_physics_frames(4)
	for at: Vector2 in here:
		assert_almost_eq(_ground(farm, Vector3(at.x, 0.0, at.y)), here[at], 0.05, "the ground at %s" % at)
	var there: Dictionary[String, Vector3] = _things(farm, Transform3D.IDENTITY)
	assert_gt(chunks.size(), 8)
	for thing: String in chunks:
		assert_true(there.has(thing), thing)
		if there.has(thing):
			assert_almost_eq(there[thing], chunks[thing], Vector3.ONE * 0.05, thing)


static func _ground(level: Node3D, at: Vector3) -> float:
	var hit: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(at + Vector3.UP * 30.0, at + Vector3.DOWN * 30.0, 1))
	return (hit["position"] as Vector3).y if not hit.is_empty() else NAN


## What stands in the field within sight of the cut: name -> its place on the farm's map.
static func _things(level: Node3D, to_farm: Transform3D) -> Dictionary[String, Vector3]:
	var found: Dictionary[String, Vector3] = {}
	for pattern: String in ["env_field_chunk_*", "env_farm_trail", "env_loc03_blend_trampled", "farm_lantern_stake_*", "light_s_*"]:
		for node: Node in level.find_children(pattern, "Node3D", true, false):
			var at: Vector3 = to_farm * (node as Node3D).global_position
			if node is MeshInstance3D:
				at = (to_farm * (node as MeshInstance3D).global_transform) * (node as MeshInstance3D).get_aabb().get_center()
			if at.distance_to(Vector3(78.0, 0.0, 262.0)) < 120.0:
				found[String(node.name)] = at
	return found


## The farm's model made ahead is the one that is used, and none is left over.
func test_the_farm_made_ready_ahead_is_the_one_in_the_level() -> void:
	await FarmsteadKit.prepare()
	var made: Node3D = FarmsteadKit._ready_made
	assert_not_null(made)
	var parent: Node3D = add_child_autofree(Node3D.new())
	assert_eq(FarmsteadKit.place(parent), made)
	assert_null(FarmsteadKit._ready_made)
	FarmsteadKit.prepare()
	FarmsteadKit.forget()
	await wait_process_frames(3)
	assert_null(FarmsteadKit._ready_made, "stopped half way")


## The black goes away again when the level behind it never comes.
func test_the_black_does_not_stay_without_a_level() -> void:
	var screen: SubViewportContainer = SubViewportContainer.new()
	var cut: SeamlessCut = SeamlessCut.create(screen)
	var holder: Control = add_child_autofree(Control.new())
	holder.add_child(screen)
	holder.add_child(cut)
	await wait_process_frames(2)
	cut.close()
	await wait_seconds(SeamlessCut.CLOSE_SECONDS + 0.1)
	var black: ColorRect = holder.get_node(^"Cover") as ColorRect
	assert_almost_eq(black.color.a, 1.0, 0.01, "black")
	assert_true(await cut.open())
	await wait_seconds(SeamlessCut.OPEN_SECONDS + 0.1)
	assert_false(black.visible)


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
	await wait_until(func() -> bool: return not host.cut.is_covering and not client.cut.is_covering, SeamlessCut.PLACED_LIMIT + 1.0)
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
