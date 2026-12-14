class_name WalkieHub
extends Node
## The live walkie-talkie network of a session (docs/story/NEW_MECHANICS.md M14). One node at /root/WalkieHub on every peer
## (made by `ensure`, first by the voice node of the first player). The host decides who talks, switches channels, drains
## and charges batteries and makes the crackle noise; every peer applies the replies, plays the received voice from the
## handsets' speakers and keeps the same numbers. Clients send intent only.

const NODE_NAME: String = "WalkieHub"
## The bus the speakers play on: a band-limited, slightly rough small speaker. Made at run time like `Settings` does.
const BUS: StringName = &"Radio"
const ADOPT_EVERY: float = 0.5
const SYNC_EVERY: float = 1.0
## The most characters of an item path a request may carry.
const MAX_PATH: int = 200

signal transmit_changed(peer: int, channel: int, on: bool)

static var _made: WalkieHub

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _adopt_clock: float = 0.0
var _sync_clock: float = 0.0
var _crackle_clock: float = 0.0
var _dirty: Array[WalkieUnit] = []
var _filter_memory: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])


## The hub of this session, made (and added to the root a moment later) on the first call.
static func ensure(tree: SceneTree) -> WalkieHub:
	var found: WalkieHub = tree.root.get_node_or_null(NODE_NAME) as WalkieHub
	if found != null:
		return found
	if _made != null and is_instance_valid(_made):
		return _made
	_made = WalkieHub.new()
	_made.name = NODE_NAME
	tree.root.add_child.call_deferred(_made)
	return _made


## The radio bus, once.
static func ensure_bus() -> void:
	if AudioServer.get_bus_index(BUS) >= 0:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, BUS)
	AudioServer.set_bus_send(index, Settings.BUS_VOICE if AudioServer.get_bus_index(Settings.BUS_VOICE) >= 0 else &"Master")
	var high: AudioEffectHighPassFilter = AudioEffectHighPassFilter.new()
	high.cutoff_hz = 380.0
	AudioServer.add_bus_effect(index, high)
	var low: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
	low.cutoff_hz = 3400.0
	AudioServer.add_bus_effect(index, low)


## Gives every walkie item of the tree its unit (the dock's handsets, Stepanych's own, one dropped by a test).
static func adopt_walkies(tree: SceneTree) -> void:
	for node: Node in tree.get_nodes_in_group(WorldItem.GROUP):
		var walkie: WorldItem = node as WorldItem
		if walkie != null and walkie.data != null and walkie.data.tool == ItemData.Tool.WALKIE:
			WalkieUnit.of(walkie)


## The handset this player talks through: the one in the hands, else the first charged one he carries. Null if none.
static func handset_of(tree: SceneTree, peer: int) -> WalkieUnit:
	var best: WalkieUnit = null
	for node: Node in tree.get_nodes_in_group(WalkieUnit.GROUP):
		var unit: WalkieUnit = node as WalkieUnit
		if unit.holder_peer() != peer or not unit.is_live():
			continue
		var player: Player = player_of(tree, peer)
		if player != null and player.inventory.held_item() == unit.item:
			return unit
		if best == null or String(unit.item.get_path()) < String(best.item.get_path()):
			best = unit
	return best


static func player_of(tree: SceneTree, peer: int) -> Player:
	for node: Node in tree.get_nodes_in_group(&"players"):
		if node.get_multiplayer_authority() == peer:
			return node as Player
	return null


## Whoever talks through any handset right now: peer id -> that unit.
static func talkers(tree: SceneTree) -> Dictionary[int, WalkieUnit]:
	var found: Dictionary[int, WalkieUnit] = {}
	for node: Node in tree.get_nodes_in_group(WalkieUnit.GROUP):
		var unit: WalkieUnit = node as WalkieUnit
		if unit.transmitter != 0:
			found[unit.transmitter] = unit
	return found


func _ready() -> void:
	_rng.randomize()
	adopt_walkies(get_tree())


func _physics_process(delta: float) -> void:
	_adopt_clock += delta
	if _adopt_clock >= ADOPT_EVERY:
		_adopt_clock = 0.0
		adopt_walkies(get_tree())
	if not multiplayer.is_server():
		return
	_tick_transmissions(delta)
	_sync_clock += delta
	if _sync_clock >= SYNC_EVERY:
		_sync_clock = 0.0
		_flush_dirty()


## Host: marks a handset whose battery or channel changed outside a request (a dock charging it).
func mark_dirty(unit: WalkieUnit) -> void:
	if not _dirty.has(unit):
		_dirty.append(unit)


# ---- requests (owner -> host) ---------------------------------------------------------------------

## The owner asks to switch the channel of the handset in his hands.
func ask_channel(walkie: WorldItem) -> void:
	request_channel.rpc_id(1, String(walkie.get_path()))


## The owner starts or stops talking through his handset.
func ask_transmit(on: bool) -> void:
	request_transmit.rpc_id(1, on)


@rpc("any_peer", "call_local", "reliable")
func request_channel(item_path: String) -> void:
	if not multiplayer.is_server() or item_path.length() > MAX_PATH:
		return
	var sender: int = _sender()
	var unit: WalkieUnit = _unit_at(item_path)
	if unit == null or unit.holder_peer() != sender:
		return
	var player: Player = player_of(get_tree(), sender)
	if player == null or player.is_dead:
		return
	_apply_channel.rpc(item_path, WalkieUnit.MAX_CHANNEL + WalkieUnit.MIN_CHANNEL - unit.channel)


@rpc("any_peer", "call_local", "reliable")
func request_transmit(on: bool) -> void:
	if not multiplayer.is_server():
		return
	var sender: int = _sender()
	var player: Player = player_of(get_tree(), sender)
	if player == null:
		return
	if not on or player.is_dead:
		_stop_peer(sender)
		return
	var unit: WalkieUnit = handset_of(get_tree(), sender)
	if unit == null or unit.transmitter == sender:
		return
	_stop_peer(sender)
	_apply_transmit.rpc(String(unit.item.get_path()), sender)


## Host: a handset stops talking (key released, battery empty, holder dead or gone).
func _stop_peer(peer: int) -> void:
	for unit: WalkieUnit in talkers(get_tree()).values():
		if unit.transmitter == peer:
			_apply_transmit.rpc(String(unit.item.get_path()), 0)


# ---- host: batteries, crackle, stopping ---------------------------------------------------------------

func _tick_transmissions(delta: float) -> void:
	var active: Dictionary[int, WalkieUnit] = talkers(get_tree())
	var crackle: bool = false
	if not active.is_empty():
		_crackle_clock += delta
		if _crackle_clock >= WalkieNet.CRACKLE_EVERY:
			_crackle_clock = 0.0
			crackle = true
	for peer: int in active:
		var unit: WalkieUnit = active[peer]
		var player: Player = player_of(get_tree(), peer)
		if player == null or player.is_dead or not unit.is_live() or unit.holder_peer() != peer:
			_apply_transmit.rpc(String(unit.item.get_path()) if is_instance_valid(unit.item) else "", 0)
			continue
		unit.battery = WalkieNet.drained(unit.battery, delta)
		mark_dirty(unit)
		if unit.battery <= 0.0:
			_apply_transmit.rpc(String(unit.item.get_path()), 0)
			continue
		if crackle:
			_report_crackle(unit)


## The crackle of a talking handset and of every handset that hears it (docs/GDD.md 9.8): a noise of 6 m each.
func _report_crackle(talking: WalkieUnit) -> void:
	NoiseSystem.report(talking.global_position, WalkieNet.CRACKLE_RADIUS, NoiseSystem.Kind.ITEM, talking.transmitter)
	for unit: WalkieUnit in WalkieNet.units(get_tree()):
		if unit != talking and unit.is_live() and unit.channel == talking.channel:
			NoiseSystem.report(unit.global_position, WalkieNet.CRACKLE_RADIUS, NoiseSystem.Kind.ITEM)


func _flush_dirty() -> void:
	if _dirty.is_empty():
		return
	var paths: PackedStringArray = PackedStringArray()
	var channels: PackedInt32Array = PackedInt32Array()
	var batteries: PackedFloat32Array = PackedFloat32Array()
	for unit: WalkieUnit in _dirty:
		if is_instance_valid(unit) and unit.is_inside_tree():
			paths.append(String(unit.item.get_path()))
			channels.append(unit.channel)
			batteries.append(unit.battery)
	_dirty.clear()
	if not paths.is_empty():
		_apply_sync.rpc(paths, channels, batteries)


## Host: a scripted line on a channel. Every live handset on it squelches and shows the text to whoever is near.
func broadcast_line(channel: int, line_id: String) -> void:
	for unit: WalkieUnit in WalkieNet.units(get_tree()):
		if unit.channel == channel and unit.is_live():
			_apply_line.rpc(String(unit.item.get_path()), line_id)


# ---- replies (host -> everyone) ---------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_channel(item_path: String, channel: int) -> void:
	var unit: WalkieUnit = _unit_at(item_path)
	if unit == null or not WalkieUnit.is_channel(channel):
		return
	unit.set_channel(channel)
	WalkieSfx.play_at(unit, "dial_click", unit.global_position, -8.0, 10.0)


@rpc("authority", "call_local", "reliable")
func _apply_transmit(item_path: String, peer: int) -> void:
	if item_path == "":
		return
	var unit: WalkieUnit = _unit_at(item_path)
	if unit == null:
		return
	var was: int = unit.transmitter
	unit.transmitter = peer
	if peer != 0:
		WalkieSfx.play_at(unit, "squelch_on", unit.global_position, -6.0, 14.0, BUS)
		transmit_changed.emit(peer, unit.channel, true)
	elif was != 0:
		WalkieSfx.play_at(unit, "squelch_off", unit.global_position, -6.0, 14.0, BUS)
		transmit_changed.emit(was, unit.channel, false)


@rpc("authority", "call_local", "reliable")
func _apply_sync(paths: PackedStringArray, channels: PackedInt32Array, batteries: PackedFloat32Array) -> void:
	for index: int in mini(paths.size(), mini(channels.size(), batteries.size())):
		var unit: WalkieUnit = _unit_at(paths[index])
		if unit != null:
			unit.set_channel(channels[index])
			unit.battery = clampf(batteries[index], 0.0, 1.0)


@rpc("authority", "call_local", "reliable")
func _apply_line(item_path: String, line_id: String) -> void:
	var unit: WalkieUnit = _unit_at(item_path)
	if unit == null:
		return
	WalkieSfx.play_at(unit, "squelch_on", unit.global_position, -4.0, 16.0, BUS)
	WalkieSfx.play_at(unit, "static_burst", unit.global_position, -8.0, 16.0, BUS)
	var me: Player = _local_player()
	if me != null and me.global_position.distance_to(unit.global_position) <= WalkieNet.LINE_HEARD_DISTANCE:
		_show_line(line_id)


func _show_line(line_id: String) -> void:
	if DialogueDirector.current != null:
		DialogueDirector.current.line_played.emit(tr("RADIO_SPEAKER"), tr(line_id), Color(0.75, 0.95, 0.75))
	else:
		var me: Player = _local_player()
		if me != null:
			me.show_message(line_id)


# ---- voice (every peer, from VoiceChat) ---------------------------------------------------------------

## A talker's voice arrived (decoded to stereo frames). Every live handset on his channel that is not next to him
## plays it from its speaker, narrowed to a speech band, with static that grows beyond 450 m.
func deliver_voice(sender_peer: int, sender_position: Vector3, frames: PackedVector2Array) -> void:
	var talking: WalkieUnit = null
	for node: Node in get_tree().get_nodes_in_group(WalkieUnit.GROUP):
		if (node as WalkieUnit).transmitter == sender_peer:
			talking = node as WalkieUnit
	if talking == null or frames.is_empty() or not WalkieNet.chunk_passes(talking.battery, _rng.randf()):
		return
	var voice: PackedVector2Array = WalkieNet.band_limit(frames, _filter_memory)
	for unit: WalkieUnit in WalkieNet.units(get_tree()):
		if unit == talking or not unit.is_live():
			continue
		var distance: float = sender_position.distance_to(unit.global_position)
		if not WalkieNet.receives(talking.channel, unit.channel, unit.battery, distance) or distance <= WalkieNet.FEEDBACK_DISTANCE:
			continue
		unit.play_voice(WalkieNet.with_static(voice, WalkieNet.static_amount(distance), _rng))


# ---- helpers ----------------------------------------------------------------------------------------

func _sender() -> int:
	var sender: int = multiplayer.get_remote_sender_id()
	return 1 if sender == 0 else sender


func _unit_at(item_path: String) -> WalkieUnit:
	if item_path == "" or item_path.length() > MAX_PATH:
		return null
	return WalkieUnit.of(get_node_or_null(NodePath(item_path)) as WorldItem)


func _local_player() -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		if node.is_multiplayer_authority():
			return node as Player
	return null
