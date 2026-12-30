class_name Ch5Ashes
extends Node3D
## P15 "Ashes" (docs/chapters/ch5_mechanics.md section 4): fuel at three spots in the barn, light
## it, the barn burns, the herd panics, the farmer walks into the fire and never comes out.

signal ignited

const CANISTER: ItemData = preload("res://game/items/data/canister.tres")
const MATCHES: ItemData = preload("res://game/items/data/matches.tres")
const SPOTS: Array[Vector3] = [Vector3(0.0, 0.0, -4.0), Vector3(0.0, 0.0, -14.0), Vector3(0.0, 0.0, -24.0)]
const PILE_AT: Vector3 = Vector3(0.0, 0.5, 6.0)
const FARMER_GOAL: Vector3 = Vector3(0.0, 0.0, -14.0)
const FLAME_GRID_X: Array[float] = [-10.0, -5.0, 0.0, 5.0, 10.0]
const FLAME_GRID_Z: Array[float] = [-5.0, -15.0, -25.0]

var poured: Array[bool] = [false, false, false]
var fuel_left: int = Ch5Rules.POURS_PER_CANISTER
var burn: Ch5Rules.Burn = Ch5Rules.Burn.NONE
var farmer_gone: bool = false
var enabled: bool = false:
	set(value):
		enabled = value
		_refresh_spots()

var fire_seconds: float = 0.0
var spots: Array[Ch5FuelSpot] = []
var canister_item: WorldItem

var _exposure: Dictionary[int, float] = {}
var _flames: Array[MeshInstance3D] = []
var _lights: Array[OmniLight3D] = []
var _farmer_clock: float = 0.0
var _farmer_path: PackedVector3Array = PackedVector3Array()
var _farmer_walk: float = 0.0
var _farmer_started: bool = false
var _enrage_clock: float = 0.0
var _flicker_clock: float = 0.0
var _fx_built: bool = false


func _ready() -> void:
	add_to_group(&"stateful")
	for index: int in SPOTS.size():
		var spot: Ch5FuelSpot = Ch5FuelSpot.new()
		spot.name = "Spot%d" % index
		spot.position = SPOTS[index]
		add_child(spot)
		spot.pour_requested.connect(_on_pour.bind(index))
		spot.light_requested.connect(_on_light.bind(index))
		spots.append(spot)
	multiplayer.peer_connected.connect(_send_state)
	_refresh_spots()


func _process(delta: float) -> void:
	if burn == Ch5Rules.Burn.FIRE:
		if not multiplayer.is_server():
			fire_seconds += delta
		_animate_fire(delta)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	if burn != Ch5Rules.Burn.FIRE:
		return
	fire_seconds += delta
	_burn_players(delta)
	_run_farmer(delta)
	_enrage_clock -= delta
	if _enrage_clock <= 0.0:
		_enrage_clock = 2.0
		enrage_zorka()
	if fire_seconds >= Ch5Rules.FIRE_SECONDS:
		burn = Ch5Rules.Burn.DONE
		_push()


# ---- host: pouring and lighting -------------------------------------------------------------

func _on_pour(player: Player, index: int) -> void:
	if not multiplayer.is_server() or not enabled or burn != Ch5Rules.Burn.NONE or poured[index]:
		return
	var can: WorldItem = player.inventory.find_item(CANISTER)
	if can == null or fuel_left <= 0:
		player.show_message("C5_MSG_NEED_CANISTER" if fuel_left > 0 else "C5_MSG_CANISTER_EMPTY")
		return
	fuel_left -= 1
	poured[index] = true
	if fuel_left <= 0:
		can._apply_consumed.rpc()
	NoiseSystem.report(to_global(SPOTS[index]), 8.0, NoiseSystem.Kind.ITEM, player.get_multiplayer_authority())
	_push()


func _on_light(player: Player, by_flare: bool, index: int) -> void:
	if not multiplayer.is_server() or not enabled or burn != Ch5Rules.Burn.NONE:
		return
	if not by_flare and (player == null or player.inventory.find_item(MATCHES) == null):
		if player != null:
			player.show_message("C5_MSG_NEED_MATCHES")
		return
	match Ch5Rules.light_result(poured):
		Ch5Rules.Light.NOTHING:
			_message_all("C5_MSG_NOTHING_TO_BURN")
		Ch5Rules.Light.FLICKER:
			NoiseSystem.report(to_global(SPOTS[index]), Ch5Rules.FLICKER_NOISE, NoiseSystem.Kind.ITEM)
			_message_all("C5_MSG_NOT_CATCHING")
			_flicker.rpc(index)
		Ch5Rules.Light.BURN:
			ignite()


## Host only: the barn catches fire.
func ignite() -> void:
	if not multiplayer.is_server() or burn != Ch5Rules.Burn.NONE:
		return
	burn = Ch5Rules.Burn.FIRE
	fire_seconds = 0.0
	_farmer_clock = 0.0
	_farmer_started = false
	_exposure.clear()
	if ChapterDirector.current != null:
		ChapterDirector.current.set_flag(&"barn_burned", true)
	_rescue_items()
	_panic_herd()
	_push()
	ignited.emit()


func _rescue_items() -> void:
	var index: int = 0
	for node: Node in get_tree().get_nodes_in_group(WorldItem.GROUP):
		var item: WorldItem = node as WorldItem
		if item != null and item.state == WorldItem.State.IN_WORLD and _inside_barn(item.global_position):
			item.release(PILE_AT + Vector3(float(index % 5) * 0.5, 0.0, float(index / 5) * 0.5), Vector3.ZERO)
			index += 1


func _panic_herd() -> void:
	var cows: Array[Node] = get_tree().get_nodes_in_group(&"herd_cows")
	for index: int in cows.size():
		var delay: float = Ch5Rules.HERD_PANIC_SECONDS * float(index) / float(maxi(cows.size(), 1))
		get_tree().create_timer(delay, false).timeout.connect(_moo.bind(cows[index]))


func _moo(cow: Node) -> void:
	if is_instance_valid(cow) and burn != Ch5Rules.Burn.NONE:
		cow.call(&"_moo", 0)


static func _inside_barn(point: Vector3) -> bool:
	return point.x > FarmLayout.BARN_MIN.x and point.x < FarmLayout.BARN_MAX.x and point.z > FarmLayout.BARN_MIN.z and point.z < FarmLayout.BARN_MAX.z


## Zorka is angrier for the rest of the chapter: hearing +15%.
func enrage_zorka() -> void:
	var cow: Zorka = Ch5World.monsters_of(get_tree())["cow"] as Zorka
	if cow != null:
		cow.hearing_bonus = Ch5Rules.ZORKA_ENRAGE


func _message_all(key: String) -> void:
	for player: Player in Ch5World.living_players(get_tree()):
		player.show_message(key)


## Whoever stands in the flames for 6 s dies.
func _burn_players(delta: float) -> void:
	if fire_seconds < Ch5Rules.FIRE_SPREAD_SECONDS or DeathDirector.current == null:
		return
	for player: Player in Ch5World.living_players(get_tree()):
		var peer: int = player.get_multiplayer_authority()
		var exposure: float = Ch5Rules.burn_exposure(_exposure.get(peer, 0.0), _inside_barn(player.global_position), delta)
		_exposure[peer] = exposure
		if Ch5Rules.burn_is_lethal(exposure):
			_exposure[peer] = 0.0
			DeathDirector.current.kill(peer)


# ---- the farmer walks into the fire ---------------------------------------------------------

func _run_farmer(delta: float) -> void:
	if farmer_gone:
		return
	var farmer: Farmer = Ch5World.monsters_of(get_tree())["farmer"] as Farmer
	if farmer == null:
		farmer_gone = true
		_push()
		return
	_farmer_clock += delta
	if _farmer_clock < Ch5Rules.FARMER_LEAVES_AFTER:
		return
	if not _farmer_started:
		_farmer_started = true
		_farmer_walk = 0.0
		farmer.state = Zorka.State.BACKSTAGE
		farmer.sight_meter = 0.0
		_farmer_path = _path_to(farmer.global_position, FARMER_GOAL)
		_freeze_farmer.rpc(true)
	_farmer_walk += delta
	var pos: Vector3 = farmer.global_position
	var step: float = Ch5Rules.FARMER_WALK_SPEED * delta
	while step > 0.0 and not _farmer_path.is_empty():
		var to: Vector3 = _farmer_path[0] - pos
		to.y = 0.0
		if to.length() <= step:
			pos = Vector3(_farmer_path[0].x, pos.y, _farmer_path[0].z)
			step -= to.length()
			_farmer_path.remove_at(0)
		else:
			pos += to.normalized() * step
			step = 0.0
	var arrived: bool = _farmer_path.is_empty() or _farmer_walk >= Ch5Rules.FARMER_MAX_WALK
	_farmer_pose.rpc(pos if not arrived else FARMER_GOAL, arrived)
	if arrived:
		farmer_gone = true
		_push()


func _path_to(from: Vector3, to: Vector3) -> PackedVector3Array:
	var map: RID = get_world_3d().navigation_map
	var path: PackedVector3Array = NavigationServer3D.map_get_path(map, from, to, true)
	if path.size() < 2:
		path = PackedVector3Array([to])
	return path


@rpc("authority", "call_local", "reliable")
func _freeze_farmer(frozen: bool) -> void:
	var farmer: Farmer = Ch5World.monsters_of(get_tree())["farmer"] as Farmer
	if farmer != null:
		farmer.process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT


@rpc("authority", "call_local", "unreliable_ordered")
func _farmer_pose(at: Vector3, gone: bool) -> void:
	var farmer: Farmer = Ch5World.monsters_of(get_tree())["farmer"] as Farmer
	if farmer == null:
		return
	var heading: Vector3 = at - farmer.global_position
	farmer.global_position = at
	if heading.length() > 0.01:
		farmer.rotation.y = atan2(-heading.x, -heading.z)
	if gone:
		_hide_farmer(farmer)


func _hide_farmer(farmer: Farmer) -> void:
	farmer.process_mode = Node.PROCESS_MODE_DISABLED
	farmer.visible = false
	farmer.collision_layer = 0
	farmer.global_position = Vector3(0.0, -60.0, 0.0)
	farmer.state = Zorka.State.BACKSTAGE


# ---- state and look -------------------------------------------------------------------------

func _push() -> void:
	_apply.rpc(poured, fuel_left, int(burn), farmer_gone)


@rpc("authority", "call_local", "reliable")
func _apply(new_poured: Array, left: int, new_burn: int, gone: bool) -> void:
	var was: Ch5Rules.Burn = burn
	for index: int in poured.size():
		poured[index] = bool(new_poured[index]) if index < new_poured.size() else false
	fuel_left = left
	burn = clampi(new_burn, 0, Ch5Rules.Burn.DONE) as Ch5Rules.Burn
	farmer_gone = gone
	_refresh_spots()
	if burn != Ch5Rules.Burn.NONE:
		_build_fire()
		if was == Ch5Rules.Burn.NONE and burn == Ch5Rules.Burn.FIRE:
			fire_seconds = 0.0
			Sfx.play_at(self, "bang", global_position + Vector3(0.0, 1.0, -14.0), 3.0, 0.6, 80.0)
	if burn == Ch5Rules.Burn.DONE:
		_set_embers()
	if gone and burn == Ch5Rules.Burn.DONE:
		var farmer: Farmer = Ch5World.monsters_of(get_tree())["farmer"] as Farmer
		if farmer != null and farmer.visible:
			_hide_farmer(farmer)


@rpc("authority", "call_local", "reliable")
func _flicker(index: int) -> void:
	Vfx.burst(self, to_global(SPOTS[index]) + Vector3.UP * 0.2, Color(1.0, 0.55, 0.15), 14, 2.0, 0.1)
	Vfx.flash(self, to_global(SPOTS[index]) + Vector3.UP, Color(1.0, 0.5, 0.2), 3.0, 8.0, float(Ch5Rules.FLICKER_SECONDS))


func _refresh_spots() -> void:
	for index: int in spots.size():
		spots[index].poured = poured[index]
		spots[index].enabled = enabled and burn == Ch5Rules.Burn.NONE
		spots[index].refresh()


func _build_fire() -> void:
	if _fx_built:
		return
	_fx_built = true
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(1.0, 0.45, 0.1)
	for x: float in FLAME_GRID_X:
		for z: float in FLAME_GRID_Z:
			var flame: MeshInstance3D = MeshInstance3D.new()
			var mesh: BoxMesh = BoxMesh.new()
			mesh.size = Vector3(1.2, 1.0, 1.2)
			mesh.material = paint
			flame.mesh = mesh
			flame.position = Vector3(x, 0.0, z)
			flame.scale = Vector3(1.0, 0.05, 1.0)
			add_child(flame)
			_flames.append(flame)
	for z: float in FLAME_GRID_Z:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color(1.0, 0.5, 0.15)
		light.light_energy = 3.0
		light.omni_range = 20.0
		light.position = Vector3(0.0, 3.0, z)
		add_child(light)
		_lights.append(light)
		var smoke: CPUParticles3D = Vfx.smoke(self, Color(0.2, 0.18, 0.17, 0.7), 12, 1.2)
		smoke.position = Vector3(0.0, 4.0, z)
		smoke.emitting = true


func _animate_fire(delta: float) -> void:
	_flicker_clock += delta
	var spread: float = clampf(fire_seconds / Ch5Rules.FIRE_SPREAD_SECONDS, 0.0, 1.0)
	for index: int in _flames.size():
		var wave: float = 0.75 + 0.25 * sin(_flicker_clock * 9.0 + float(index) * 1.7)
		var height: float = lerpf(0.1, 4.2, spread) * wave * (0.6 + float(index % 3) * 0.25)
		_flames[index].scale = Vector3(1.0, height, 1.0)
		_flames[index].position.y = height / 2.0
	for light: OmniLight3D in _lights:
		light.light_energy = (2.0 + 2.0 * spread) * (0.85 + 0.15 * sin(_flicker_clock * 13.0))


func _set_embers() -> void:
	for flame: MeshInstance3D in _flames:
		flame.scale = Vector3(1.0, 0.15, 1.0)
		flame.position.y = 0.075
		((flame.mesh as BoxMesh).material as StandardMaterial3D).albedo_color = Color(0.5, 0.1, 0.05)
	for light: OmniLight3D in _lights:
		light.light_energy = 0.6


func get_state() -> Dictionary:
	return {"poured": poured.duplicate(), "fuel_left": fuel_left, "burn": int(burn), "farmer_gone": farmer_gone}


func set_state(saved: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var list: Variant = saved.get("poured", [])
	for index: int in poured.size():
		poured[index] = bool((list as Array)[index]) if list is Array and index < (list as Array).size() else false
	fuel_left = clampi(int(saved.get("fuel_left", Ch5Rules.POURS_PER_CANISTER)), 0, Ch5Rules.POURS_PER_CANISTER)
	var saved_burn: int = clampi(int(saved.get("burn", 0)), 0, Ch5Rules.Burn.DONE)
	# A save taken in the middle of the fire comes back as embers: the farmer is gone.
	burn = Ch5Rules.Burn.DONE if saved_burn != Ch5Rules.Burn.NONE else Ch5Rules.Burn.NONE
	farmer_gone = bool(saved.get("farmer_gone", false)) or burn == Ch5Rules.Burn.DONE
	_push()


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server():
		_apply.rpc_id(peer_id, poured, fuel_left, int(burn), farmer_gone)
