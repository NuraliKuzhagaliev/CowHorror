extends GutTest
## The furniture that moves by itself as a guest has it: two whole farms in one process over ENet. What the host's poltergeist moves, moves on
## both; whoever joins later finds it where it stands, and the larder as full.

const LEVEL: PackedScene = preload("res://levels/farmstead/farmstead.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _sides: Array[SubViewport] = []
var _apis: Array[SceneMultiplayer] = []
var _farms: Array[Node3D] = []
var _scenes_before: bool = false


func before_each() -> void:
	_scenes_before = CutscenePlayer.enabled
	CutscenePlayer.enabled = false
	ScareDirector.forget_the_evening()


func after_each() -> void:
	CutscenePlayer.enabled = _scenes_before
	ScareDirector.forget_the_evening()
	var paths: Array[NodePath] = []
	_sides.reverse()
	for side: SubViewport in _sides:
		paths.append(side.get_path())
		side.free()
	for path: NodePath in paths:
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in _apis:
		api.multiplayer_peer.close()
	for list: Array in [_sides, _apis, _farms]:
		list.clear()
	await wait_process_frames(2)


func _side(called: String, peer: MultiplayerPeer) -> void:
	var side: SubViewport = SubViewport.new()
	side.name = called
	side.own_world_3d = true
	side.size = Vector2i(64, 64)
	add_child(side)
	var api: SceneMultiplayer = SceneMultiplayer.new()
	api.multiplayer_peer = peer
	get_tree().set_multiplayer(api, side.get_path())
	var book: Notebook = Notebook.new()
	book.name = "Notebook"
	side.add_child(book)
	var farm: Node3D = LEVEL.instantiate() as Node3D
	side.add_child(farm)
	_sides.append(side)
	_apis.append(api)
	_farms.append(farm)
	farm.story.set_physics_process(false)
	farm.under.set_physics_process(false)
	farm.story.phase = FarmsteadStory.Phase.KEY
	Poltergeist.of(farm).set_physics_process(false)


func _join(port: int) -> void:
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", port), OK)
	_side("Guest", joiner)
	await wait_until(func() -> bool: return _apis[1].get_peers().has(1) and not _apis[0].get_peers().is_empty(), 8.0)
	await wait_seconds(0.6)


func _share(side: int, id: String) -> float:
	for part: Openables.Part in (_farms[side].furniture as Openables).parts:
		if part.id == id:
			return part.share
	return -1.0


func test_both_see_the_same_and_whoever_comes_late_finds_it_so() -> void:
	var port: int = 24871
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(port, 4), OK)
	_side("Host", server)
	await wait_physics_frames(3)
	var ghost: Poltergeist = Poltergeist.of(_farms[0])
	(_farms[0].furniture as Openables).set_open((_farms[0].furniture as Openables).parts_of("house_wall_box")[0], false)
	assert_true(ghost.move("house_wall_box", true, 0.0))
	(_farms[0].get_node(FarmLarder.NODE_NAME) as FarmLarder)._apply_filled(3)
	await _join(port)
	assert_almost_eq(_share(1, "house_wall_box_a"), 1.0, 0.01, "stood open before the guest came")
	assert_eq((_farms[1].get_node(FarmLarder.NODE_NAME) as FarmLarder).filled_for, 3)
	assert_false(Poltergeist.of(_farms[1]).move("house_wall_box", false), "a guest moves nothing")
	(_farms[0].furniture as Openables).parts_of("house_sink_m").map(func(part: Openables.Part) -> void: (_farms[0].furniture as Openables).set_open(part, false))
	await wait_seconds(0.8)
	watch_signals(Poltergeist.of(_farms[1]))
	assert_true(ghost.move("house_sink_m", true, 0.5))
	assert_true(ghost.move("house_wall_box", false, 0.12, Poltergeist.Voice.SLAM))
	await wait_seconds(1.0)
	for id: String in ["house_sink_m_a1", "house_sink_m_a2", "house_sink_m_a3"]:
		assert_almost_eq(_share(1, id), 1.0, 0.01, id)
	assert_almost_eq(_share(1, "house_wall_box_a"), 0.0, 0.01)
