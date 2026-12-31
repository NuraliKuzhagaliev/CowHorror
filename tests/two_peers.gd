class_name TwoPeers
extends Node
## For tests: a host and guests in one process, each in a viewport of its own, joined over the loopback. `open` with the test's
## node, put the same things under `host` and `guest`, `join_late` for one who comes afterwards, `close` at the end.

var host: SubViewport
var guest: SubViewport
var late: SubViewport
var _apis: Array[SceneMultiplayer] = []
var _views: Array[SubViewport] = []
var _port: int = 0


func open() -> void:
	_port = 20000 + randi() % 9000
	host = _session("Host")
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	server.create_server(_port, 4)
	_use(host, server)
	guest = _session("Guest")
	await _join(guest)


## The things of the level have to be under `late` before it is connected: `build` gets the viewport.
func join_late(build: Callable) -> void:
	late = _session("Late")
	build.call(late)
	await _join(late)


func _join(view: SubViewport) -> void:
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	joiner.create_client("127.0.0.1", _port)
	_use(view, joiner)
	for tick: int in 300:
		if joiner.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
			break
		await get_tree().process_frame
	await get_tree().create_timer(0.15).timeout


func _use(view: SubViewport, peer: MultiplayerPeer) -> void:
	var api: SceneMultiplayer = SceneMultiplayer.new()
	api.multiplayer_peer = peer
	get_tree().set_multiplayer(api, view.get_path())
	_apis.append(api)


func id_of(view: SubViewport) -> int:
	return get_tree().get_multiplayer(view.get_path()).get_unique_id()


func _session(called: String) -> SubViewport:
	var view: SubViewport = SubViewport.new()
	view.name = called
	view.own_world_3d = true
	view.size = Vector2i(64, 64)
	add_child(view)
	_views.append(view)
	return view


func close() -> void:
	var paths: Array[NodePath] = []
	for view: SubViewport in _views:
		paths.append(view.get_path())
		remove_child(view)
		view.free()
	await get_tree().process_frame
	for path: NodePath in paths:
		get_tree().set_multiplayer(null, path)
	for api: SceneMultiplayer in _apis:
		api.multiplayer_peer.close()
	await get_tree().process_frame
	queue_free()
