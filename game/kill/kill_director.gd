class_name KillDirector
extends Node
## Starts and ends kill scenes (docs/KILL_SCENE.md). A child of Main on every peer, at the same path, so its calls arrive.
##
## Host: when Zorka catches a player in her combat form (`Zorka.caught_player`, she then holds the victim in HOLD), the
## host takes the victim out of a vehicle seat, drops what they carried, keeps her holding for the whole scene and sends
## ONE reliable event with every number the scene needs. Each peer plays it locally (`KillScene`). At the end the host
## kills the victim through `DeathDirector` (spectator, doom as before) and lets her go. Early ends, decided by the host:
## the victim left the game (cancel), she let go before the arm was torn off (a flare, the Director: the victim lives),
## she let go after it (the victim dies at once).
##
## It also makes sure every level has its `KillRemains` the moment it loads, so a reload or a late joiner finds the store
## at the same path before the save is put back.

const NODE_NAME: String = "KillDirector"
## She is kept holding this much longer than the scene, so the host's end comes first.
const HOLD_MARGIN: float = 3.0
## Meta of a cow: a Callable(victim_peer, kill_id) run at the end of her kill instead of `DeathDirector.kill`.
const HANDLER: StringName = &"kill_handler"

static var current: KillDirector

## Who makes the victim dead at the end (`DeathDirector.current` when not set).
var deaths: DeathDirector
## Running scenes on this peer, by kill id (untyped values: a scene freed with its level is dropped, not read).
var scenes: Dictionary[String, Variant] = {}

var _counter: int = 0
## Untyped values: a cow freed with her level must not break a typed read.
var _cows: Dictionary[String, Variant] = {}
## Host: kills whose early end was already sent.
var _ended: Dictionary[String, bool] = {}


func _init() -> void:
	name = NODE_NAME


func _enter_tree() -> void:
	current = self
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	if current == self:
		current = null
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)


func _ready() -> void:
	multiplayer.peer_disconnected.connect(_on_peer_left)
	for node: Node in get_tree().get_nodes_in_group(&"monsters"):
		_watch(node)


func _on_node_added(node: Node) -> void:
	if node is Zorka:
		_watch.call_deferred(node)
	elif node.name == &"Level" and node.get_parent() is SubViewport:
		_ensure_store.call_deferred(node)


## Every cow of this session (the same multiplayer branch) reports her catches here.
func _watch(node: Node) -> void:
	var cow: Zorka = node as Zorka
	if cow == null or not is_instance_valid(cow) or not cow.is_inside_tree() or cow.multiplayer != multiplayer:
		return
	for connection: Dictionary in cow.caught_player.get_connections():
		if (connection["callable"] as Callable).get_object() == self:
			return
	cow.caught_player.connect(_on_caught.bind(cow))


func _ensure_store(level: Node) -> void:
	if is_instance_valid(level) and level.is_inside_tree():
		KillRemains.ensure_in(level)


func is_running_for(peer: int) -> bool:
	for id: String in scenes.keys():
		var scene: KillScene = _scene(id)
		if scene != null and not scene.is_over() and scene.event.victim_peer == peer:
			return true
	return false


# ---- host ---------------------------------------------------------------------------------------------------------

## Host: a cow has a player (from `Zorka.caught_player`, or a test). `_from_direction` is where she came from.
func _on_caught(player: Player, _from_direction: Vector3, cow: Zorka) -> void:
	start_kill(player, cow)


## Host: begins the kill of `player` by `cow` on every peer. Returns the kill id, or "" when it cannot start.
func start_kill(player: Player, cow: Zorka) -> String:
	if not multiplayer.is_server() or player == null or cow == null or player.is_dead:
		return ""
	var peer: int = player.get_multiplayer_authority()
	if is_running_for(peer):
		return ""
	var event: KillEvent = KillEvent.new()
	_counter += 1
	event.id = "k%d_%x" % [_counter, randi() & 0xffffff]
	event.victim_peer = peer
	event.character = player.character
	event.cow_path = str(get_path_to(cow))
	event.victim_at = player.global_position
	event.victim_yaw = player.global_rotation.y
	var ride: Vehicle = Vehicle.of_peer(peer, get_tree())
	if ride != null:
		# Out of the seat first (the host frees it; the rider's own peer stands up beside the vehicle).
		event.victim_at = ride.exit_point(ride.seat_of(peer))
		ride.release_rider(peer)
	player.inventory.drop_all(true)
	event.cow_at = cow.global_position
	event.cow_yaw = cow.global_rotation.y
	event.seed_value = randi() & 0x7fffffff
	event.arm_side = (event.seed_value >> 3) & 1
	event.catch_seconds = _catch_seconds(cow)
	_cows[event.id] = cow
	cow.extend_hold(event.timeline().total() + HOLD_MARGIN)
	_apply_start.rpc(event.to_array())
	return event.id


## Until her legs are out. A cow caught early in her decay is put straight into the tentacle form (the grab's flash
## hides the jump), so the scene never waits more than `KillTimeline.CATCH_MAX`.
func _catch_seconds(cow: Zorka) -> float:
	if cow.form == null:
		return KillTimeline.CATCH_MIN
	var decay: float = cow.form.decay_time
	if decay < ZorkaCombat.TOTAL - KillTimeline.CATCH_MAX:
		cow.set_combat(true, false)
		decay = ZorkaCombat.TOTAL
	return KillTimeline.catch_for_decay(decay, ZorkaCombat.TOTAL)


func _process(_delta: float) -> void:
	if not multiplayer.is_server():
		return
	for id: String in scenes.keys():
		var scene: KillScene = _scene(id)
		if scene == null or scene.is_over() or _ended.has(id):
			continue
		var cow: Variant = _cows.get(id)
		if cow == null or not is_instance_valid(cow) or (cow as Zorka).state != Zorka.State.HOLD:
			# She let go before the end (a flare, the Director, backstage, a doom that killed the victim). The host's clock
			# alone decides whether that was in time: the clients are told which, never left to judge it themselves.
			_ended[id] = true
			var how: KillScene.Ending = KillScene.Ending.COMMITTED if scene.timeline.is_committed(scene.time) else KillScene.Ending.RESCUED
			_apply_end.rpc(id, how)


func _on_peer_left(peer: int) -> void:
	if not multiplayer.is_server():
		return
	for id: String in scenes.keys():
		var scene: KillScene = _scene(id)
		if scene != null and not scene.is_over() and scene.event.victim_peer == peer:
			_ended[id] = true
			_apply_end.rpc(id, KillScene.Ending.CANCELLED)


## The running scene of a kill id, or null (gone with its level, or over).
func _scene(id: String) -> KillScene:
	var found: Variant = scenes.get(id)
	if found == null or not is_instance_valid(found):
		scenes.erase(id)
		return null
	return found as KillScene


func _on_scene_finished(scene: KillScene) -> void:
	var id: String = scene.event.id
	var cow: Variant = _cows.get(id)
	_forget(id)
	if not multiplayer.is_server():
		return
	if scene.ending == KillScene.Ending.COMPLETE:
		# A story that runs the scene again from a checkpoint of its own takes the death itself.
		if cow != null and is_instance_valid(cow) and (cow as Node).has_meta(HANDLER):
			((cow as Node).get_meta(HANDLER) as Callable).call(scene.event.victim_peer, id)
			(cow as Zorka).release_hold()
			return
		var director: DeathDirector = deaths if deaths != null else DeathDirector.current
		if director != null:
			director.kill(scene.event.victim_peer)
	if cow != null and is_instance_valid(cow):
		(cow as Zorka).release_hold()


## A scene is over or was freed with its level (a reload, a chapter change): nothing of it is kept.
func _forget(id: String) -> void:
	scenes.erase(id)
	_cows.erase(id)
	_ended.erase(id)


# ---- every peer ---------------------------------------------------------------------------------------------------

@rpc("authority", "call_local", "reliable")
func _apply_start(data: Array) -> void:
	var event: KillEvent = KillEvent.from_array(data)
	if event == null or scenes.has(event.id):
		return
	var cow: Zorka = get_node_or_null(event.cow_path) as Zorka
	var victim: Player = _player_of(event.victim_peer)
	var level: Node = _level_of(cow, victim)
	if level == null:
		return
	var store: KillRemains = KillRemains.ensure_in(level)
	var scene: KillScene = KillScene.new()
	scene.name = "KillScene_" + event.id
	level.add_child(scene)
	scenes[event.id] = scene
	if cow != null:
		_cows[event.id] = cow
	scene.finished.connect(_on_scene_finished)
	scene.tree_exiting.connect(_forget.bind(event.id))
	scene.start(event, victim, cow, store, _late_by())


@rpc("authority", "call_local", "reliable")
func _apply_end(id: String, how: int) -> void:
	var scene: KillScene = _scene(id)
	if scene == null:
		return
	if how < 0 or how > KillScene.Ending.COMMITTED:
		return
	scene.end_early(how as KillScene.Ending)


## A client hears of a kill half a round trip after the host started it, and starts that far in (no more than 0.3 s).
func _late_by() -> float:
	if multiplayer.is_server():
		return 0.0
	var ping: int = Net.ping_ms(1) if multiplayer.multiplayer_peer == Net.multiplayer.multiplayer_peer else -1
	return clampf(float(ping) * 0.0005, 0.0, 0.3) if ping > 0 else 0.0


## This session's player with that peer (a test runs two sessions in one process).
func _player_of(peer: int) -> Player:
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.get_multiplayer_authority() == peer and player.multiplayer == multiplayer:
			return player
	return null


## Where the scene and the remains live: the level that holds the cow (a SubViewport's "Level"), else the cow's parent.
## Without the cow (not found on this peer) the game's level is looked up, never the victim's parent (Players), which
## would put the store at another path than the host's.
func _level_of(cow: Node, victim: Node) -> Node:
	if cow != null:
		var walk: Node = cow
		while walk.get_parent() != null:
			if walk.get_parent() is SubViewport and walk.name == &"Level":
				return walk
			walk = walk.get_parent()
		return cow.get_parent()
	if victim == null:
		return null
	var holder: Node = victim.get_parent()
	while holder != null and not holder is SubViewport:
		holder = holder.get_parent()
	return holder.get_node_or_null(^"Level") if holder != null else null
