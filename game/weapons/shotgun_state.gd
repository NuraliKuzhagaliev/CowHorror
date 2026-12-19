class_name ShotgunState
extends Node
## The part of a shotgun that is shared by all peers (docs/story/NEW_MECHANICS.md M12): the shells loaded, the host's
## reload timer and the shot itself. A child named "GunState" of the gun's `WorldItem`, made on every peer by the level
## (`ShotgunState.place` or `attach`). The owner's `ShotgunTool` only asks; the host decides, casts the pellets, applies
## the effects and the noise, and tells everybody. Stateful: the loaded shells are saved.

signal loaded_changed(count: int)
signal fired(player: Player)

const NODE_NAME: String = "GunState"
const SHELL: ItemData = preload("res://game/items/data/shell.tres")
const GUN: ItemData = preload("res://game/items/data/shotgun.tres")
## Pellets hit the world (layer 1) and the monsters (layer 4); never players (layer 2).
const PELLET_MASK: int = 1 | (1 << 3)

var loaded: int = 0
var reloading: bool = false

var _next_shot: float = 0.0
var _reload_left: float = 0.0
var _reload_player: Player
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _immune_until: Dictionary[int, float] = {}


## A shotgun item in `parent` with `shells` loaded. Call on every peer (like everything a level builds).
static func place(parent: Node, node_name: String, at: Vector3, shells: int) -> WorldItem:
	var gun: WorldItem = Graybox.item(parent, node_name, GUN, at)
	attach(gun, shells)
	return gun


static func attach(item: WorldItem, shells: int) -> ShotgunState:
	var existing: ShotgunState = of(item)
	if existing != null:
		existing.loaded = clampi(shells, 0, ShotgunRules.CAPACITY)
		return existing
	var made: ShotgunState = ShotgunState.new()
	made.name = NODE_NAME
	made.loaded = clampi(shells, 0, ShotgunRules.CAPACITY)
	item.add_child(made)
	made.add_to_group(&"stateful")
	return made


static func of(item: Node) -> ShotgunState:
	return item.get_node_or_null(NODE_NAME) as ShotgunState if item != null else null


func gun() -> WorldItem:
	return get_parent() as WorldItem


# ---- owner side: asks ----------------------------------------------------------------------------

## Owner: fire in `direction`. `moving` is only a hint that widens the spread.
func ask_fire(direction: Vector3, moving: bool) -> void:
	if multiplayer.is_server():
		_request_fire(direction, moving)
	else:
		_request_fire.rpc_id(1, direction, moving)


func ask_reload() -> void:
	if multiplayer.is_server():
		_request_reload()
	else:
		_request_reload.rpc_id(1)


# ---- host side -----------------------------------------------------------------------------------

## Who asked (the host asks itself without an RPC).
func _sender() -> int:
	var remote: int = multiplayer.get_remote_sender_id()
	return remote if remote != 0 else multiplayer.get_unique_id()


func _shooter() -> Player:
	var item: WorldItem = gun()
	if item == null or item.state != WorldItem.State.HELD:
		return null
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.get_multiplayer_authority() == item.holder_id:
			return player
	return null


## Whether this peer may use this gun now: it holds it in the hands, alive and not hidden.
func _may_use(sender: int) -> Player:
	var player: Player = _shooter()
	if player == null or player.is_dead or player.get_multiplayer_authority() != sender:
		return null
	if player.inventory.held_item() != gun() or player.hiding.is_in_spot():
		return null
	return player


@rpc("any_peer", "call_remote", "reliable")
func _request_fire(direction: Vector3, moving: bool) -> void:
	if not multiplayer.is_server() or not direction.is_finite() or direction.length() < 0.5:
		return
	var player: Player = _may_use(_sender())
	if player == null:
		return
	_cancel_reload()
	var now: float = Time.get_ticks_msec() / 1000.0
	if now < _next_shot:
		return
	if loaded <= 0:
		_next_shot = now + ShotgunRules.BARREL_COOLDOWN
		_apply_dry.rpc()
		return
	_next_shot = now + ShotgunRules.BARREL_COOLDOWN
	_apply_loaded.rpc(loaded - 1)
	_shoot(player, direction.normalized(), moving)


func _shoot(player: Player, direction: Vector3, moving: bool) -> void:
	var peer: int = player.get_multiplayer_authority()
	var ride: Vehicle = Vehicle.of_peer(peer, get_tree())
	var eye: Vector3 = player.view_transform().origin
	var excluded: Array[RID] = [player.get_rid()]
	var solo_driver: bool = false
	if ride != null:
		var seat: int = maxi(ride.shown_seat(peer), 0)
		var side: float = -1.0 if ride.seat_offsets[seat].x <= 0.0 else 1.0
		excluded.append(ride.get_rid())
		solo_driver = seat == 0
		# The shot leaves from the window but goes where the crosshair is: first what the view ray hits, else 25 m ahead.
		var sight: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye, eye + direction * ShotgunTool.RANGE, PELLET_MASK)
		sight.exclude = excluded
		var seen: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(sight)
		var aim_point: Vector3 = seen.get("position", eye + direction * ShotgunTool.RANGE) as Vector3
		eye = ShotgunRules.muzzle_from_vehicle(eye, ride.global_basis.x, side)
		if aim_point.distance_to(eye) > 0.5:
			direction = (aim_point - eye).normalized()
	var spread: float = ShotgunRules.spread_multiplier(moving, ride != null, solo_driver)
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var per_monster: Dictionary[int, int] = {}
	var monsters: Dictionary[int, Node3D] = {}
	var end: Vector3 = eye + direction * ShotgunTool.RANGE
	for pellet: Vector3 in ShotgunRules.pellet_directions(direction, spread, _rng):
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye, eye + pellet * ShotgunTool.RANGE, PELLET_MASK)
		ray.exclude = excluded
		var hit: Dictionary = space.intersect_ray(ray)
		if hit.is_empty():
			continue
		var monster: Node3D = _monster_of(hit["collider"] as Node)
		if monster != null:
			var key: int = monster.get_instance_id()
			per_monster[key] = int(per_monster.get(key, 0)) + 1
			monsters[key] = monster
	for key: int in per_monster:
		if ShotgunRules.counts_as_hit(per_monster[key]):
			end = monsters[key].global_position + Vector3.UP
			_hit_monster(monsters[key], eye)
	NoiseSystem.report(eye, ShotgunTool.NOISE, NoiseSystem.Kind.ENGINE, peer)
	_apply_shot.rpc(eye, end)
	fired.emit(player)


static func _monster_of(node: Node) -> Node3D:
	while node != null:
		if node.is_in_group(&"monsters"):
			return node as Node3D
		node = node.get_parent()
	return null


## Applies a hit that counted: a car pursuer falls back, a cow staggers, a farmer staggers 1.5 s.
func _hit_monster(monster: Node3D, from: Vector3) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	for pursuit: Node in get_tree().get_nodes_in_group(&"car_pursuits"):
		if (pursuit as CarPursuit).pursuer == monster and (pursuit as CarPursuit).running:
			(pursuit as CarPursuit).shot_hit()
			return
	var id: int = monster.get_instance_id()
	if now < float(_immune_until.get(id, 0.0)):
		return
	_immune_until[id] = now + ShotgunRules.IMMUNE_ON_FOOT
	if monster is Farmer:
		# The farmer is a Zorka subclass: his stagger is 1.5 s through the stun, never the cow's `on_shot`.
		monster.call(&"on_stunned", ShotgunRules.FARMER_STAGGER)
	elif monster.has_method(&"on_shot"):
		monster.call(&"on_shot", from)


@rpc("any_peer", "call_remote", "reliable")
func _request_reload() -> void:
	if not multiplayer.is_server() or _may_use(_sender()) == null:
		return
	var player: Player = _may_use(_sender())
	if loaded >= ShotgunRules.CAPACITY or reloading or player.inventory.find_item(SHELL) == null:
		return
	if Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) != null:
		return
	reloading = true
	_reload_left = ShotgunRules.RELOAD_SECONDS
	_reload_player = player


func _cancel_reload() -> void:
	reloading = false
	_reload_player = null


func _physics_process(delta: float) -> void:
	if not reloading or not multiplayer.is_server():
		return
	var player: Player = _reload_player
	if not is_instance_valid(player) or player.is_dead or player.inventory.held_item() != gun() \
			or Vehicle.of_peer(player.get_multiplayer_authority(), get_tree()) != null:
		_cancel_reload()
		return
	_reload_left -= delta
	if _reload_left > 0.0:
		return
	var shell: WorldItem = player.inventory.find_item(SHELL)
	if shell == null or loaded >= ShotgunRules.CAPACITY:
		_cancel_reload()
		return
	shell._apply_consumed.rpc()
	_apply_loaded.rpc(loaded + 1)
	_apply_reload_sound.rpc()
	_reload_left = ShotgunRules.RELOAD_SECONDS
	if loaded >= ShotgunRules.CAPACITY or player.inventory.find_item(SHELL) == null:
		_cancel_reload()


# ---- every peer ----------------------------------------------------------------------------------

@rpc("any_peer", "call_local", "reliable")
func _apply_loaded(count: int) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender == 0 or sender == 1:
		loaded = clampi(count, 0, ShotgunRules.CAPACITY)
		loaded_changed.emit(loaded)


@rpc("authority", "call_local", "reliable")
func _apply_shot(from: Vector3, to: Vector3) -> void:
	var muzzle: Vector3 = from + (to - from).normalized() * 0.9 + Vector3.DOWN * 0.12
	VehSfx.play_at(self, "shot", muzzle, 2.0, randf_range(0.95, 1.05), ShotgunTool.NOISE)
	Vfx.flash(self, muzzle, Color(1.0, 0.75, 0.35), 8.0, 10.0, 0.15)
	Vfx.burst(self, muzzle, Color(1.0, 0.85, 0.5, 0.9), 24, 5.0, 0.07)
	Vfx.burst(self, to, Color(0.8, 0.7, 0.5, 0.8), 8, 2.0, 0.05)


@rpc("authority", "call_local", "reliable")
func _apply_dry() -> void:
	VehSfx.play_at(self, "dry_click", gun().global_position if gun() != null else Vector3.ZERO, 0.0, 1.0, 12.0)


@rpc("authority", "call_local", "reliable")
func _apply_reload_sound() -> void:
	VehSfx.play_at(self, "reload", gun().global_position if gun() != null else Vector3.ZERO, 0.0, 1.0, 14.0)


func get_state() -> Dictionary:
	return {"loaded": loaded}


## Host only (a checkpoint reload).
func set_state(state: Dictionary) -> void:
	var saved: Variant = state.get("loaded", loaded)
	if multiplayer.is_server() and (saved is int or saved is float):
		_cancel_reload()
		_apply_loaded.rpc(clampi(int(saved), 0, ShotgunRules.CAPACITY))
