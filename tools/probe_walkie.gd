extends Node3D
## Two-process probe of the walkie network (not shipped): `godot --headless --path . res://tools/probe_walkie.tscn -- host`
## in one process and `-- join` in another. Both build the same lab (a player per peer, handsets marked as carried, one on
## channel 2). The client asks to talk, the host runs the real hub; the probe then feeds synthetic PCM through the same
## `deliver_voice` that VoiceChat calls, and every peer prints what its handsets heard. Prints PROBE lines.

const PORT: int = 27931
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const DATA: ItemData = preload("res://game/items/data/walkie_talkie.tres")

var _host: bool = false
var _clock: float = 0.0
var _step: int = 0
var _crackles: int = 0
var _fed_at: float = -1.0
var _reported: bool = false
var _units: Dictionary[String, WorldItem] = {}


func _ready() -> void:
	_host = OS.get_cmdline_user_args()[0] == "host"
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if _host:
		peer.create_server(PORT, 2)
	else:
		peer.create_client("127.0.0.1", PORT)
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	if not _host:
		multiplayer.connected_to_server.connect(func() -> void:
			await get_tree().create_timer(0.3).timeout
			_build(multiplayer.get_unique_id()))
	var noise: NoiseSystem = NoiseSystem.new()
	add_child(noise)
	noise.noise_made.connect(func(_at: Vector3, radius: float, _kind: int, _peer: int) -> void:
		if radius == WalkieNet.CRACKLE_RADIUS:
			_crackles += 1)
	add_child(DeathDirector.new())
	WalkieHub.ensure(get_tree())


func _on_peer_connected(id: int) -> void:
	if _host:
		await get_tree().create_timer(1.0).timeout
		_build(id)


## Every peer builds the same nodes, so the paths match (the host does it when the client connects).
func _build(client_id: int) -> void:
	if not _units.is_empty():
		return
	for id: int in [1, client_id]:
		var player: Player = PLAYER.instantiate()
		player.name = str(id)
		player.set_multiplayer_authority(id)
		player.position = Vector3(0.0 if id == 1 else 120.0, 0.05, 0.0)
		add_child(player)
	for spec: Array in [["Mine1", 1, 1, 0.0], ["Mine2", client_id, 1, 120.0], ["OnTwo", 1, 2, 3.0], ["Spare", 0, 1, 60.0]]:
		var walkie: WorldItem = ITEM.instantiate()
		walkie.name = spec[0]
		walkie.data = DATA
		walkie.position = Vector3(float(spec[3]), 0.2, 0.0)
		add_child(walkie)
		_units[spec[0]] = walkie
		if int(spec[1]) != 0:
			walkie.state = WorldItem.State.HELD
			walkie.holder_id = int(spec[1])
		await get_tree().process_frame
		WalkieUnit.of(walkie).set_channel(int(spec[2]))
	print("PROBE ", "host" if _host else "client", " built ", _units.size(), " handsets")


@rpc("any_peer", "call_local", "reliable")
func feed(frames: PackedVector2Array) -> void:
	_fed_at = _clock
	var sender: int = multiplayer.get_remote_sender_id()
	sender = 1 if sender == 0 else sender
	var from: Player = WalkieHub.player_of(get_tree(), sender)
	WalkieHub.ensure(get_tree()).deliver_voice(sender, from.global_position, frames)


func _report(label: String) -> void:
	var line: String = "PROBE %s %s:" % ["host" if _host else "client", label]
	for key: String in _units:
		var unit: WalkieUnit = WalkieUnit.of(_units[key])
		line += " %s[ch%d tx=%d rx=%s]" % [key, unit.channel, unit.transmitter, unit.is_receiving()]
	print(line, " crackles=", _crackles)


func _physics_process(delta: float) -> void:
	if _units.size() < 4:
		_clock += delta
		if _clock > 15.0:
			print("PROBE timeout waiting for the peer")
			get_tree().quit(1)
		return
	_clock += delta
	if not _host and _step == 0 and _clock > 3.0:
		_step = 1
		WalkieHub.ensure(get_tree()).ask_transmit(true)
	if _step == 1 and _clock > 4.0:
		_step = 2
		var frames: PackedVector2Array = PackedVector2Array()
		for index: int in 1024:
			frames.append(Vector2(sin(index * 0.3) * 0.4, sin(index * 0.3) * 0.4))
		if not _host:
			feed.rpc(frames)
	if _fed_at >= 0.0 and not _reported and _clock > _fed_at + 0.25:
		_reported = true
		_report("quarter of a second after the voice")
	if _clock > 9.0:
		_report("at the end")
		print("PROBE done ", "host" if _host else "client")
		get_tree().quit(0)
