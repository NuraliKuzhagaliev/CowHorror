extends GutTest
## A host and a guest in one process (as in test_mug_net.gd): both hear the knocks at the toilet door and have the key there, whoever
## joins in the middle of it too; what a friend at home writes reaches the guest's own phone, and the guest may write back.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")


class World:
	extends Node3D

	func has_phone_signal() -> bool:
		return true


var _host: SubViewport
var _client: SubViewport
var _apis: Array[SceneMultiplayer] = []
var _port: int = 0


func before_each() -> void:
	PhoneMemory.clear()
	_host = _session("Host")
	_port = 21000 + randi() % 8000
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(_port, 4), OK)
	_give(_host, server)
	_place(_host)


func after_each() -> void:
	var paths: Array[NodePath] = []
	for side: SubViewport in [_client, _host]:
		if side != null and is_instance_valid(side):
			paths.append(side.get_path())
			side.get_parent().remove_child(side)
			side.free()
	for path: NodePath in paths:
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in _apis:
		api.multiplayer_peer.close()
	_apis.clear()
	_client = null
	PhoneMemory.clear()
	await wait_process_frames(2)


func _session(session_name: String) -> SubViewport:
	var view: SubViewport = SubViewport.new()
	view.name = session_name
	view.own_world_3d = true
	view.size = Vector2i(64, 64)
	add_child(view)
	return view


func _give(side: SubViewport, peer: MultiplayerPeer) -> void:
	var api: SceneMultiplayer = SceneMultiplayer.new()
	api.multiplayer_peer = peer
	get_tree().set_multiplayer(api, side.get_path())
	_apis.append(api)


func _place(side: SubViewport) -> void:
	var world: World = World.new()
	world.name = "World"
	side.add_child(world)
	var friend: RoadFriend = RoadFriend.new()
	friend.name = "Friend"
	world.add_child(friend)
	friend.set_physics_process(false)
	var door: Door = (load("res://game/interaction/door.tscn") as PackedScene).instantiate() as Door
	door.name = "Door"
	world.add_child(door)
	var narrator: StoryNarrator = StoryNarrator.new()
	narrator.name = "Narrator"
	world.add_child(narrator)
	ToiletKnock.create(world, door, friend, Conversation.new(narrator))
	AbsentFriends.create(world, null).set_physics_process(false)


func _join() -> int:
	_client = _session("Client")
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(joiner.create_client("127.0.0.1", _port), OK)
	_give(_client, joiner)
	_place(_client)
	await wait_until(func() -> bool: return _apis[0].get_peers().size() == 1 and joiner.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED, 5.0)
	var peer: int = _apis[1].get_unique_id()
	for side: SubViewport in [_host, _client]:
		for who: int in 2:
			var player: Player = PLAYER.instantiate() as Player
			player.name = str([1, peer][who])
			player.character = [0, 2][who]
			side.get_node(^"World").add_child(player)
			player.set_physics_process(false)
	await wait_seconds(0.2)
	return peer


func _knock(side: SubViewport) -> ToiletKnock:
	return side.get_node("World/" + ToiletKnock.NODE_NAME) as ToiletKnock


func _door(side: SubViewport) -> Door:
	return side.get_node(^"World/Door") as Door


func _player(side: SubViewport, peer: int) -> Player:
	return side.get_node("World/%d" % peer) as Player


func test_the_guest_has_the_key_at_the_door_and_hears_the_same() -> void:
	_door(_host).swing(true, Vector3.BACK, 0.0)
	_knock(_host).begin()
	# The guest comes in the middle of it.
	var peer: int = await _join()
	assert_eq(_door(_client).knocks_with, ToiletKnock.PROMPT)
	var use: Interactable = _door(_client).find_child("Interactable", true, false) as Interactable
	assert_eq(use.prompt_key, ToiletKnock.PROMPT)
	_knock(_host).host_knock(_player(_host, peer))
	assert_true(_knock(_host)._answered.has(peer))
	await wait_seconds(0.3)
	var knocks: int = get_tree().get_nodes_in_group(Sfx.GROUP).filter(func(one: Node) -> bool:
		return ((one as AudioStreamPlayer3D).stream.resource_path as String).contains("wc_knock_")).size()
	assert_eq(knocks, 2, "both machines hear it")
	for step: int in 200:
		_knock(_host).tick(0.05)
	await wait_seconds(0.3)
	assert_eq(_knock(_host).stage, ToiletKnock.Stage.TAKEN)
	assert_false(_door(_client).is_open, "shut for the guest too")
	assert_true(_door(_client).is_locked)
	_knock(_host).end()
	await wait_seconds(0.3)
	assert_false(_door(_client).says_nothing)
	assert_eq(_door(_client).knocks_with, "")


func test_a_friend_at_home_writes_to_the_guest_and_the_guest_writes_back() -> void:
	var peer: int = await _join()
	var friends: AbsentFriends = _host.get_node("World/" + AbsentFriends.NODE_NAME) as AbsentFriends
	var team: Array[Player] = [_player(_host, 1), _player(_host, peer)]
	assert_eq(AbsentFriends.of(team), [1, 3] as Array[int])
	var guest: PhonePost = _player(_client, peer).pocket_light.post
	var host_of_guest: PhonePost = _player(_host, peer).pocket_light.post
	watch_signals(guest)
	watch_signals(host_of_guest)
	friends._write(AbsentFriends.Moment.START, team)
	await wait_seconds(0.3)
	assert_signal_emitted_with_parameters(guest, "came_from_home", [1, "AF_ALI_START"])
	assert_signal_not_emitted(host_of_guest, "came_from_home", "only on the machine it is for")
	# Nobody but the host brings such a message.
	guest._deliver_from_home.rpc_id(1, 1, "AF_ALI_FENCE")
	var said: String = tr("AF_READY_1")
	guest.send(1, said)
	await wait_seconds(0.3)
	assert_signal_not_emitted(host_of_guest, "came_from_home")
	assert_eq(friends._answers.size(), 1, "she has read it")
	friends._answer(peer, 1, Graybox.players(get_tree()).filter(func(player: Player) -> bool: return _host.is_ancestor_of(player)))
	await wait_seconds(0.3)
	assert_signal_emit_count(guest, "came_from_home", 2)
