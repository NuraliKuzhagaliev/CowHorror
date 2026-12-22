extends GutTest
## Whoever comes into a running game is told how the fuel cans, the power and the panels stand. Host and client in one
## process; the client's copy is built as new, then it is let in.

const PORT: int = 24797

var _ends: Array[Node] = []


func after_each() -> void:
	for end: Node in _ends:
		var path: NodePath = end.get_path()
		end.multiplayer.multiplayer_peer.close()
		end.free()
		get_tree().set_multiplayer(null, path)
	_ends.clear()
	await wait_process_frames(2)


func _end(peer: ENetMultiplayerPeer) -> Node3D:
	var end: Node3D = Node3D.new()
	end.name = "End%d" % _ends.size()
	var api: MultiplayerAPI = MultiplayerAPI.create_default_interface()
	api.multiplayer_peer = peer
	get_tree().set_multiplayer(api, NodePath(str(get_path()) + "/" + end.name))
	add_child(end)
	_ends.append(end)
	var item: WorldItem = Graybox.item(end, "Can", load("res://game/items/data/canister.tres") as ItemData, Vector3.ZERO)
	FuelCan.attach(item, 10.0)
	var power: TowerPower = TowerPower.new()
	power.name = "Power"
	end.add_child(power)
	for letter: String in ["A", "B"]:
		FusePanel.build(end, "Panel" + letter, letter, Vector3(2.0, 1.0, 0.0), 0.0)
	return end


func test_a_newcomer_sees_the_world_as_it_is_now() -> void:
	var server: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	assert_eq(server.create_server(PORT, 2), OK)
	var host: Node3D = _end(server)
	await wait_process_frames(2)
	FuelCan.of(host.get_node(^"Can")).set_litres(4.0)
	(host.get_node(^"Power") as TowerPower).cut()
	(host.get_node(^"PanelA") as FusePanel).set_state({"open": true, "on": true})
	var joiner: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	joiner.create_client("127.0.0.1", PORT)
	var client: Node3D = _end(joiner)
	assert_eq(FuelCan.litres_of(client.get_node(^"Can") as WorldItem), 10.0)
	await wait_until(func() -> bool: return client.multiplayer.get_peers().size() == 1, 3.0)
	await wait_seconds(0.3)
	assert_eq(FuelCan.litres_of(client.get_node(^"Can") as WorldItem), 4.0)
	assert_eq((client.get_node(^"Power") as TowerPower).state, TowerPower.State.CUT)
	var panel: FusePanel = client.get_node(^"PanelA") as FusePanel
	assert_true(panel.is_open and panel.is_on)
	assert_false((client.get_node(^"PanelB") as FusePanel).is_on)
