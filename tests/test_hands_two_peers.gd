extends GutTest
## A host and a client in one process (each its own branch with its own SceneMultiplayer, ENet over localhost and its
## own World3D), so the hands are checked through real replication: what the client holds, the host sees held the
## same way; the client's flashlight is a torch in the hand on the host's screen too; a throw swings the arm on both
## and leaves the hand at the release moment, along the client's look, up included.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ITEM_SCENE: PackedScene = preload("res://game/items/world_item.tscn")
## Looking up this far (radians) before the throw.
const LOOK_UP: float = 0.5

var _host: SubViewport
var _client: SubViewport
var _host_api: SceneMultiplayer
var _client_api: SceneMultiplayer
var _client_id: int = 0


func before_each() -> void:
	_host = _session("Host")
	_client = _session("Client")
	var port: int = 20000 + randi() % 9000
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(port, 4), OK)
	_host_api = SceneMultiplayer.new()
	_host_api.multiplayer_peer = server
	get_tree().set_multiplayer(_host_api, _host.get_path())
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", port), OK)
	_client_api = SceneMultiplayer.new()
	_client_api.multiplayer_peer = joiner
	get_tree().set_multiplayer(_client_api, _client.get_path())
	await wait_until(func() -> bool: return _client_api.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 5.0)
	_client_id = _client_api.get_unique_id()
	for side: SubViewport in [_host, _client]:
		_build_world(side)


func after_each() -> void:
	# The bodies leave while their sessions still run, so each synchronizer is let go by its own session.
	var paths: Array[NodePath] = []
	for side: SubViewport in [_client, _host]:
		if is_instance_valid(side):
			paths.append(side.get_path())
			side.get_parent().remove_child(side)
			side.free()
	await wait_process_frames(1)
	for path: NodePath in paths:
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in [_client_api, _host_api]:
		if api != null and api.multiplayer_peer != null:
			api.multiplayer_peer.close()
	await wait_process_frames(2)


## A branch with its own physics world.
func _session(session_name: String) -> SubViewport:
	var view: SubViewport = SubViewport.new()
	view.name = session_name
	view.own_world_3d = true
	view.size = Vector2i(64, 64)
	add_child(view)
	return view


func _build_world(side: SubViewport) -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	ground.name = "Ground"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	side.add_child(ground)
	for peer: int in [1, _client_id]:
		var player: Player = PLAYER_SCENE.instantiate() as Player
		player.name = str(peer)
		player.character = 1
		side.add_child(player)
		player.global_position = Vector3(0.0 if peer == 1 else 2.0, 0.0, 0.0)
	var item: WorldItem = ITEM_SCENE.instantiate() as WorldItem
	item.name = "Bottle"
	item.data = load("res://game/items/data/bottle.tres") as ItemData
	side.add_child(item)
	item.global_position = Vector3(5.0, 0.2, 5.0)


func _player(side: SubViewport, peer: int) -> Player:
	return side.get_node(str(peer)) as Player


func _bottle(side: SubViewport) -> WorldItem:
	return side.get_node(^"Bottle") as WorldItem


## The client picks the bottle up (the host decides) and looks up.
func _hold_and_look_up() -> void:
	_bottle(_host).take(_player(_host, _client_id))
	_player(_client, _client_id).set_pitch(LOOK_UP)
	await wait_seconds(0.8)


func test_the_host_sees_the_bottle_held_the_way_the_client_holds_it() -> void:
	await _hold_and_look_up()
	var own: WorldItem = _bottle(_client)
	var seen: WorldItem = _bottle(_host)
	assert_eq(own.state, WorldItem.State.HELD)
	assert_eq(seen.state, WorldItem.State.HELD)
	assert_almost_eq(own.draw_amount(), 1.0, 0.01)
	assert_almost_eq(seen.draw_amount(), 1.0, 0.01)
	assert_lt(own.global_position.distance_to(seen.global_position), 0.08, "the same place in the hand on both screens")
	assert_lt(rad_to_deg(own.global_basis.y.angle_to(seen.global_basis.y)), 6.0, "turned the same way")
	var eyes: Vector3 = _player(_host, _client_id).view_transform().origin
	assert_between(seen.global_position.distance_to(eyes), 0.25, 0.75, "held up in front, not at the hip")


## What a wrist cannot do the hand gives up by the view alone: neither the breathing of the body nor the other place the
## owner has his shoulder at turns the bottle.
func test_a_held_bottle_stands_still_and_alike_on_both_screens() -> void:
	await _hold_and_look_up()
	for look: float in [0.5, 0.0, -0.5]:
		_player(_client, _client_id).set_pitch(look)
		await wait_seconds(1.0)
		var first: Vector3 = _bottle(_client).global_basis.y
		var drift: float = 0.0
		var apart: float = 0.0
		for frame: int in 120:
			await wait_process_frames(1)
			var own: Vector3 = _bottle(_client).global_basis.y
			drift = maxf(drift, rad_to_deg(first.angle_to(own)))
			apart = maxf(apart, rad_to_deg(own.angle_to(_bottle(_host).global_basis.y)))
		assert_lt(drift, 1.5, "look %.1f: it stands still for its owner" % look)
		assert_lt(apart, 4.0, "look %.1f: the others see it turned the same way" % look)


## A changed game of the client: the backpack and the camera answer it so many times a second and no more, for each is
## heard and seen by everybody. Whoever presses now and then is always answered.
func test_a_flood_from_the_client_is_cut_short() -> void:
	for side: SubViewport in [_host, _client]:
		var camera: WorldItem = ITEM_SCENE.instantiate() as WorldItem
		camera.name = "Camcorder"
		camera.data = ItemCatalog.data(ItemCatalog.CAMERA)
		side.add_child(camera)
		camera.global_position = Vector3(5.0, 0.2, 6.0)
	await _hold_and_look_up()
	(_host.get_node(^"Camcorder") as WorldItem).take(_player(_host, _client_id))
	await wait_seconds(0.8)
	var own: Player = _player(_client, _client_id)
	var seen: Player = _player(_host, _client_id)
	var path: String = String(_bottle(_host).get_path())
	var turns: Array[int] = [0]
	seen.inventory.changed.connect(func() -> void: turns[0] += 1)
	for turn: int in 20:
		own.inventory._request_put_away.rpc_id(1)
		own.inventory._request_take_out.rpc_id(1, path)
	await wait_seconds(0.3)
	assert_between(turns[0], 1, 12, "of forty")
	await wait_seconds(1.2)
	turns[0] = 0
	own.inventory._request_put_away.rpc_id(1)
	own.inventory._request_take_out.rpc_id(1, path)
	await wait_seconds(0.3)
	assert_gt(turns[0], 0, "honest presses count again")
	await wait_seconds(1.2)
	var flips: int = 0
	var began: int = Time.get_ticks_msec()
	for turn: int in 40:
		var before: bool = seen.camera_strap.is_raised
		own.camera_strap._request_raise.rpc_id(1, turn % 2 == 0)
		await wait_physics_frames(2)
		flips += int(before != seen.camera_strap.is_raised)
	# As many as the budget holds, and what comes back to it meanwhile: a busy computer takes longer over the forty.
	var most: float = Interactor.REQUESTS_A_SECOND * (1.0 + (Time.get_ticks_msec() - began) / 1000.0)
	assert_between(flips, 1, ceili(most), "of forty")
	await wait_seconds(1.2)
	own.camera_strap._request_raise.rpc_id(1, true)
	await wait_until(func() -> bool: return seen.camera_strap.is_raised and own.camera_strap.is_raised, 1.0)
	assert_true(own.camera_strap.is_raised, "and it goes up for whoever asks once")
	own.camera_strap._request_raise.rpc_id(1, false)
	await wait_until(func() -> bool: return not own.camera_strap.is_raised, 1.0)
	assert_false(own.camera_strap.is_raised)


func test_the_clients_flashlight_is_a_torch_in_the_hand_on_the_hosts_screen() -> void:
	await _hold_and_look_up()
	(_player(_client, _client_id).get_node(^"%Flashlight") as Flashlight).set_on(true)
	await wait_seconds(0.8)
	var seen: CharacterAnimator = _player(_host, _client_id).get_node(^"%Animator") as CharacterAnimator
	var own: CharacterAnimator = _player(_client, _client_id).get_node(^"%Animator") as CharacterAnimator
	assert_true(seen.torch_in_hand(), "the host sees the torch")
	assert_true(own.torch_in_hand(), "the client holds the torch")
	var seen_torch: Node3D = seen.get_node(^"HandTorch") as Node3D
	var own_torch: Node3D = own.get_node(^"HandTorch") as Node3D
	assert_lt(seen_torch.global_position.distance_to(own_torch.global_position), 0.1, "the same hand on both screens")
	var beam: SpotLight3D = _player(_host, _client_id).get_node(^"%Flashlight") as SpotLight3D
	assert_true(beam.visible, "the beam is on")
	assert_lt(beam.global_position.distance_to(seen.torch_tip().origin), 0.01, "the beam comes out of the torch")
	var look: Vector3 = -_player(_host, _client_id).view_transform().basis.z
	assert_lt(rad_to_deg((-beam.global_basis.z).angle_to(look)), 10.0, "and shines where the client looks")
	var right_hand_item: Vector3 = _bottle(_host).global_position
	assert_gt(seen_torch.global_position.distance_to(right_hand_item), 0.2, "the bottle keeps the right hand, the torch the left")


func test_a_guests_dead_flashlight_is_thrown_away_on_both_screens() -> void:
	for side: SubViewport in [_host, _client]:
		var torch: WorldItem = ITEM_SCENE.instantiate() as WorldItem
		torch.name = "Torch"
		torch.data = ItemCatalog.data(ItemCatalog.FLASHLIGHT)
		side.add_child(torch)
		torch.global_position = Vector3(6.0, 0.2, 5.0)
	await wait_seconds(0.2)
	(_host.get_node(^"Torch") as WorldItem).take(_player(_host, _client_id))
	await wait_seconds(0.6)
	var own: Flashlight = _player(_client, _client_id).flashlight
	var seen: Flashlight = _player(_host, _client_id).flashlight
	assert_true(own.is_out, "the guest has it in the hand")
	assert_true(seen.is_out, "the host sees that")
	own.toggle()
	await wait_seconds(0.4)
	assert_true(seen.is_on)
	assert_true(seen.visible)
	own.charge = 0.00001
	await wait_seconds(Flashlight.THROW_AFTER + 0.6)
	assert_eq((_host.get_node(^"Torch") as WorldItem).state, WorldItem.State.CONSUMED, "the host has used it up")
	assert_eq((_client.get_node(^"Torch") as WorldItem).state, WorldItem.State.CONSUMED)
	assert_false(seen.is_in_hand(), "and it is in no hand any more")
	_player(_client, _client_id).pocket_light.read(true)
	await wait_seconds(0.8)
	assert_gt(_player(_host, _client_id).animator.light_amount(ItemCatalog.PHONE), 0.9, "so the phone can be seen there")


func test_a_grabbed_guests_flashlight_is_in_no_hand_on_the_hosts_screen() -> void:
	for side: SubViewport in [_host, _client]:
		var torch: WorldItem = ITEM_SCENE.instantiate() as WorldItem
		torch.name = "Torch"
		torch.data = ItemCatalog.data(ItemCatalog.FLASHLIGHT)
		side.add_child(torch)
		torch.global_position = Vector3(6.0, 0.2, 5.0)
	await wait_seconds(0.2)
	(_host.get_node(^"Torch") as WorldItem).take(_player(_host, _client_id))
	await wait_seconds(0.6)
	var seen: Player = _player(_host, _client_id)
	assert_true(seen.flashlight.is_out)
	var seat: CarrySeat = CarrySeat.new()
	_host.add_child(seat)
	seen.be_carried(seat)
	assert_false(seen.flashlight.is_out)
	seen.carrier = null


func test_a_guest_puts_the_flashlight_down_and_no_screen_shows_two() -> void:
	for side: SubViewport in [_host, _client]:
		var torch: WorldItem = ITEM_SCENE.instantiate() as WorldItem
		torch.name = "Torch"
		torch.data = ItemCatalog.data(ItemCatalog.FLASHLIGHT_YELLOW)
		side.add_child(torch)
		torch.global_position = Vector3(6.0, 0.2, 5.0)
	await wait_seconds(0.2)
	(_host.get_node(^"Torch") as WorldItem).take(_player(_host, _client_id))
	await wait_seconds(0.8)
	(_player(_client, _client_id).inventory as Inventory).put_down()
	for _tick: int in 30:
		await wait_physics_frames(1)
		for side: SubViewport in [_host, _client]:
			if (side.get_node(^"Torch") as WorldItem).state != WorldItem.State.IN_WORLD:
				continue
			for kind: StringName in Flashlight.MAKES:
				var amount: float = _player(side, _client_id).animator.light_amount(kind)
				if amount > 0.0:
					fail_test("%s still has a %s in the hand (%.2f)" % [side.name, kind, amount])
					return
	pass_test("the hand is empty everywhere")


func test_a_guest_lays_the_bottle_down_where_they_look_and_it_stands_there_on_both_screens() -> void:
	_bottle(_host).take(_player(_host, _client_id))
	var guest: Player = _player(_client, _client_id)
	guest.set_pitch(-1.0)
	await wait_seconds(0.8)
	guest.inventory.put_down()
	assert_true(guest.inventory.is_laying(), "the own hand does not wait for the host")
	var place: Vector3 = guest.inventory._laying_at.origin
	await wait_seconds(0.2)
	assert_true(_player(_host, _client_id).inventory.is_laying(), "the host sees the hand go there")
	await wait_seconds(1.2)
	for side: SubViewport in [_host, _client]:
		assert_eq(_bottle(side).state, WorldItem.State.IN_WORLD)
		assert_lt(_bottle(side).global_position.distance_to(place), 0.03, String(side.name))
	assert_false(guest.inventory.is_laying())


func test_a_guest_cannot_lay_a_thing_through_the_world() -> void:
	_bottle(_host).take(_player(_host, _client_id))
	await wait_seconds(0.8)
	var guest: Player = _player(_client, _client_id)
	var far: Transform3D = Transform3D(Basis.IDENTITY, guest.global_position + Vector3(0.0, 0.2, -5.0))
	guest.inventory._lay(_bottle(_client), far)
	guest.inventory._request_lay.rpc_id(1, far)
	await wait_seconds(0.8)
	assert_eq(_bottle(_host).state, WorldItem.State.HELD, "five metres away: the host does not believe it")
	assert_false(guest.inventory.is_laying(), "and the hand comes back")


func test_a_throw_swings_the_arm_then_leaves_the_hand_along_the_look() -> void:
	await _hold_and_look_up()
	var host_copy: Player = _player(_host, _client_id)
	(_player(_client, _client_id).inventory as Inventory).use_held(0.6)
	await wait_seconds(0.08)
	var seen: CharacterAnimator = host_copy.get_node(^"%Animator") as CharacterAnimator
	assert_eq(seen.get(&"_driver").get(&"gesture_kind"), InteractionDriver.Gesture.THROW, "the host sees the arm swing")
	assert_eq(_bottle(_host).state, WorldItem.State.HELD, "still in the hand before the release moment")
	var thrown: WorldItem = _bottle(_host)
	var waited: float = 0.08
	var last_held: Vector3 = thrown.global_position
	while thrown.state == WorldItem.State.HELD and waited < 1.0:
		last_held = thrown.global_position
		await wait_physics_frames(1)
		waited += 1.0 / Engine.physics_ticks_per_second
	assert_eq(thrown.state, WorldItem.State.IN_WORLD, "released")
	# It left from the palm where the host last showed it (a frame of flight may already be behind it).
	var step: Vector3 = thrown.linear_velocity / Engine.physics_ticks_per_second
	var gap: float = minf(thrown.global_position.distance_to(last_held), (thrown.global_position - step).distance_to(last_held))
	assert_lt(gap, 0.15, "released from the hand the host showed, not from the eyes")
	assert_almost_eq(waited, PosePlanner.THROW_RELEASE, 0.06, "at the release moment of the swing")
	var direction: Vector3 = thrown.linear_velocity.normalized()
	assert_gt(direction.y, 0.35, "thrown upwards, the way the client looked")
	assert_lt(direction.z, -0.5, "and ahead")
	var eyes: Vector3 = host_copy.view_transform().origin
	assert_between(thrown.global_position.distance_to(eyes), 0.15, Inventory.MAX_RELEASE_REACH + 0.2, "it left from the hand")
	await wait_seconds(0.15)
	assert_eq(_bottle(_client).state, WorldItem.State.IN_WORLD, "the client sees it fly too")
	assert_lt(_bottle(_client).global_position.distance_to(_bottle(_host).global_position), 0.5, "in the same place")
