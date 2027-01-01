extends GutTest
## The scares of the farm as a guest has them: two whole farms in one process, each in its own world, over ENet. What the host begins the guest sees, with
## the guest as the one it is meant for; whoever comes later finds him on his chair; whoever leaves in the middle leaves no scare behind.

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


func _open(port: int) -> void:
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(port, 4), OK)
	_side("Host", server)


func _join(port: int) -> void:
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", port), OK)
	_side("Guest", joiner)
	await wait_until(func() -> bool: return _apis[1].get_peers().has(1) and not _apis[0].get_peers().is_empty(), 8.0)
	await wait_seconds(0.6)


## The guest's body on both sides; the host's view of it.
func _bodies(at: Vector3) -> Player:
	var guest: int = _apis[1].get_unique_id()
	for side: int in 2:
		var body: Player = PLAYER.instantiate() as Player
		body.name = str(guest)
		body.character = 2
		_sides[side].add_child(body)
		body.global_position = at
		body.set_physics_process(false)
	await wait_seconds(0.3)
	return _sides[0].get_node(str(guest)) as Player


## As in the game: the guest's world is gone first, then the line.
func _guest_goes() -> void:
	var path: NodePath = _sides[1].get_path()
	_sides[1].free()
	get_tree().set_multiplayer(null, path)
	_apis[1].multiplayer_peer.close()
	for list: Array in [_sides, _apis, _farms]:
		list.remove_at(1)


func _scares(side: int) -> FarmsteadScares:
	return _farms[side].scares as FarmsteadScares


func _he_sits() -> void:
	var farmer: FarmsteadFarmer = _farms[0].hunters.farmer
	_farms[0].under._apply_stage(UndergroundRules.Stage.OPEN, true)
	farmer.activate(DenLurk.SEAT + Vector3(-0.4, 0.05, -0.2))
	_farms[0].under.belt.at = UndergroundRules.KeyAt.DEN
	_scares(0)._on_left_in_den()
	await wait_until(func() -> bool: return _scares(0).lurk.step == DenLurk.Step.SITS, 5.0)
	assert_eq(_scares(0).lurk.step, DenLurk.Step.SITS)


func test_the_guest_takes_the_key_and_both_see_the_match() -> void:
	var port: int = 20000 + randi() % 9000
	_open(port)
	await _join(port)
	var body: Player = await _bodies(DenLurk.SEAT + Vector3(-2.4, 0.05, -1.0))
	await _he_sits()
	await wait_until(func() -> bool: return _scares(1).lurk.is_on(), 3.0)
	assert_eq(_scares(1).lurk.step, DenLurk.Step.SITS, "the guest sees him sit")
	assert_true((_farms[1].hunters.farmer as FarmsteadFarmer).is_lurking())
	_scares(0)._since_hit = 500.0
	_scares(0)._strike(body)
	await wait_until(func() -> bool: return _scares(1).director.is_playing(), 3.0)
	assert_eq(_scares(1).director.playing(), DenMatch.ID)
	await wait_until(func() -> bool: return _scares(1).lurk.step == DenLurk.Step.MATCH, 2.0)
	assert_eq(_scares(1).lurk.step, DenLurk.Step.MATCH)
	await wait_until(func() -> bool: return _scares(1).lurk.step == DenLurk.Step.UP, 3.0)
	assert_eq(_scares(1).lurk.step, DenLurk.Step.UP)
	await wait_until(func() -> bool: return _scares(1).lurk.step == DenLurk.Step.COUNTS, 4.0)
	assert_eq(_scares(1).lurk.step, DenLurk.Step.COUNTS, "the guest sees him count too")
	await wait_until(func() -> bool: return _scares(1).lurk._knocked == 2, 4.0)
	assert_eq(_scares(1).lurk._knocked, 2)
	assert_almost_eq(_scares(1).lurk._burns_for, _scares(0).lurk._burns_for, 0.25, "knock for knock")
	_scares(0).lurk._burns_for = DenLurk.count_seconds()
	await wait_until(func() -> bool: return not _scares(1).lurk.is_on() and not _scares(0).lurk.is_on(), 5.0)
	for side: int in 2:
		assert_false(_scares(side).lurk.is_on(), "side %d" % side)
		assert_false(_scares(side).lurk._flame_light.visible, "side %d" % side)
		assert_false(_scares(side).director.is_playing(), "side %d" % side)


func test_who_comes_later_finds_him_on_his_chair() -> void:
	var port: int = 20000 + randi() % 9000
	_open(port)
	await _he_sits()
	await _join(port)
	await wait_until(func() -> bool: return _scares(1).lurk.is_on(), 3.0)
	assert_eq(_scares(1).lurk.step, DenLurk.Step.SITS)
	assert_false(_scares(1).lurk._lamp.visible)


func test_who_comes_while_he_counts_sees_him_in_the_middle_of_it() -> void:
	var port: int = 20000 + randi() % 9000
	_open(port)
	await _he_sits()
	_scares(0).set_physics_process(false)
	_scares(0).lurk.count(0)
	_scares(0).lurk._burns_for = DenLurk.knock_at(3) + 0.1
	await _join(port)
	await wait_until(func() -> bool: return _scares(1).lurk.is_counting(), 3.0)
	assert_eq(_scares(1).lurk.step, DenLurk.Step.COUNTS)
	assert_gte(_scares(1).lurk._knocked, 4, "he does not begin anew for them")
	assert_almost_eq(_scares(1).lurk._burns_for, _scares(0).lurk._burns_for, 0.35)


func test_who_comes_later_sees_a_coat_that_breathes() -> void:
	var port: int = 20000 + randi() % 9000
	_open(port)
	var farmer: FarmsteadFarmer = _farms[0].hunters.farmer
	farmer.activate(CoatHook.FLOOR + Vector3(0.5, 0.05, 1.2))
	_scares(0).set_physics_process(false)
	_scares(0).hook.walk_up()
	assert_true(_scares(0).hook.is_on())
	await _join(port)
	await wait_until(func() -> bool: return _scares(1).hook.is_on(), 3.0)
	assert_true(_scares(1).hook._likeness.visible)
	assert_false((_farms[1].hunters.farmer as FarmsteadFarmer).visible)
	_scares(0).hook.stop()
	await wait_until(func() -> bool: return not _scares(1).hook.is_on(), 2.0)
	assert_true((_farms[1].hunters.farmer as FarmsteadFarmer).visible)


func test_a_guest_who_leaves_in_the_middle_leaves_no_scare_behind() -> void:
	var port: int = 20000 + randi() % 9000
	_open(port)
	await _join(port)
	var body: Player = await _bodies(DenLurk.SEAT + Vector3(-2.4, 0.05, -1.0))
	await _he_sits()
	_scares(0)._since_hit = 500.0
	_scares(0)._strike(body)
	await wait_seconds(0.5)
	assert_true(_scares(0).director.is_playing())
	_guest_goes()
	body.free()
	await wait_until(func() -> bool: return not _scares(0).director.is_playing() and not _scares(0).lurk.is_on(), 3.0)
	assert_false(_scares(0).director.is_playing())
	assert_false(_scares(0).lurk.is_on())


func test_the_fridge_and_the_light_at_the_gate_are_the_same_for_both() -> void:
	var port: int = 20000 + randi() % 9000
	_open(port)
	await _join(port)
	var body: Player = await _bodies(FarmsteadScares.AT_FRIDGE + Vector3(-1.4, -0.9, 0.6))
	var guest: int = body.get_multiplayer_authority()
	_farms[0].story.phase = FarmsteadStory.Phase.LOOK
	_scares(0).director.start(AselFridge.ID, guest)
	await wait_until(func() -> bool: return _scares(1).asel.visible, 3.0)
	assert_true(_scares(0).asel.visible and _scares(1).asel.visible)
	assert_almost_eq(_scares(1).asel.global_position, _scares(0).asel.global_position, Vector3.ONE * 0.6)
	await wait_until(func() -> bool: return not _scares(0).director.is_playing() and not _scares(1).director.is_playing(), 9.0)
	for side: int in 2:
		assert_false(_scares(side).asel.visible, "side %d" % side)
	(_farms[0].hunters.farmer as FarmsteadFarmer).activate(Vector3(60.0, 0.1, -20.0))
	_scares(0).glass.pass_by()
	await wait_until(func() -> bool: return _scares(1).glass.is_on(), 2.0)
	assert_eq(_scares(1).glass.step, FarmerAtGlass.Step.PASSES)
	_scares(0).glass.stop()
	await wait_until(func() -> bool: return not _scares(1).glass.is_on(), 2.0)
	assert_false(_scares(1).glass.is_on())


func _ambush(side: int, id: String) -> Ambush:
	for card: Ambush in _scares(side).ambushes.cards:
		if card.id == id:
			return card
	return null


func test_what_lies_in_wait_has_the_guest_as_well() -> void:
	var port: int = 20000 + randi() % 9000
	_open(port)
	await _join(port)
	_scares(0).ambushes.allows = func(_at: Vector3) -> bool: return true
	var body: Player = await _bodies(YourLetter.BEFORE)
	# Turned to the lockers: on both sides, as the net would have it.
	for side: int in 2:
		(_sides[side].get_node(NodePath(body.name)) as Player).rotation.y = PI
	_scares(0).ambushes._age = _scares(0).ambushes.settles
	ScareDirector.rhythm._last_hit = -INF
	var struck: Array[int] = []
	for side: int in 2:
		_scares(side).ambushes.struck.connect(func(_id: String) -> void: struck.append(side))
	await wait_until(func() -> bool: return _scares(1).director.playing() == YourLetter.ID, 5.0)
	assert_eq(_scares(1).director.playing(), YourLetter.ID)
	assert_eq(_scares(1).director.run_now().victim_id, int(String(body.name)))
	await wait_until(func() -> bool: return struck.size() == 2, 12.0)
	assert_has(struck, 0)
	assert_has(struck, 1, "both see it")


func test_who_comes_later_finds_the_hook_empty() -> void:
	var port: int = 20000 + randi() % 9000
	_open(port)
	_scares(0).director.leave(FourthCarcass.ID, Transform3D.IDENTITY)
	assert_false((_ambush(0, FourthCarcass.ID) as FourthCarcass).vet.visible)
	await _join(port)
	await wait_until(func() -> bool: return _scares(1).director.has_left(FourthCarcass.ID), 3.0)
	assert_false((_ambush(1, FourthCarcass.ID) as FourthCarcass).vet.visible)
	assert_true(is_instance_valid((_ambush(1, FourthCarcass.ID) as FourthCarcass)._tag))
