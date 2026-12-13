class_name Ch5Car
extends Node3D
## The police car of chapter 5 (docs/chapters/ch5_mechanics.md section 3): the battery goes under
## the hood (hold 5 s), the first key turn coughs, the second starts the engine and the real
## vehicle appears in place of the shell. Host decides, every peer shows the result.

signal engine_started
signal installed_changed

const BATTERY: ItemData = preload("res://game/items/data/car_battery.tres")
const HOOD_AT: Vector3 = Vector3(0.0, 0.9, -2.5)
const DOOR_AT: Vector3 = Vector3(-1.3, 0.9, -0.4)

var installed: bool = false
var attempts: int = 0
var engine_on: bool = false
var active: bool = false
var vehicle: Vehicle
## Set by the controller: whether the battery in the charger finished charging.
var charger: Ch5Charger
var shell: Node3D
var place: Transform3D = Transform3D(Basis.IDENTITY, FarmLayout.POLICE_CAR)

var _hood: Interactable
var _key: Interactable
var _clank_clock: float = 0.0
var _surface_hint: int = -1
var _lights: Array[SpotLight3D] = []


func _ready() -> void:
	add_to_group(&"stateful")
	var hood_body: StaticBody3D = Ch5World.prop_body(self, "Hood", Vector3(1.5, 0.5, 0.9), place * HOOD_AT, Color(0.2, 0.25, 0.4))
	hood_body.transform.basis = place.basis
	_hood = Ch5World.interactable(hood_body, "", Interactable.Kind.HOLD, Ch5Rules.INSTALL_HOLD)
	var door_body: StaticBody3D = Ch5World.prop_body(self, "KeyHole", Vector3(0.3, 0.4, 0.6), place * DOOR_AT, Color(0.7, 0.7, 0.2))
	door_body.transform.basis = place.basis
	_key = Ch5World.interactable(door_body, "", Interactable.Kind.TAP)
	_hood.interacted.connect(_on_hood)
	_key.interacted.connect(_on_key)
	multiplayer.peer_connected.connect(_send_state)
	_refresh()


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or not active or installed:
		return
	if _hood.progress > 0.0:
		_clank_clock -= delta
		if _clank_clock <= 0.0:
			_clank_clock = 1.0
			NoiseSystem.report(place.origin, Ch5Rules.INSTALL_CLANK_RADIUS, NoiseSystem.Kind.ITEM)


## Host only: the hold on the hood ran out.
func _on_hood(player: Player) -> void:
	if not multiplayer.is_server() or not active or installed:
		return
	var item: WorldItem = player.inventory.find_item(BATTERY)
	if item == null:
		player.show_message("C5_MSG_NEED_BATTERY")
		return
	if charger == null or not charger.charged:
		player.show_message("C5_MSG_BATTERY_DEAD")
		return
	item._apply_consumed.rpc()
	_apply.rpc(true, attempts, false)


## Host only: a key turn. The first one coughs, the second starts the engine.
func _on_key(player: Player) -> void:
	if not multiplayer.is_server() or not active or not installed or engine_on:
		return
	var next: int = attempts + 1
	if next < Ch5Rules.START_ATTEMPTS_TO_RUN:
		NoiseSystem.report(place.origin, Ch5Rules.START_COUGH_RADIUS, NoiseSystem.Kind.ENGINE, player.get_multiplayer_authority())
		_cough.rpc()
		if DialogueDirector.current != null:
			DialogueDirector.current.bark("BARK_CAR_FAIL", player)
		_apply.rpc(true, next, false)
	else:
		_apply.rpc(true, next, true)


@rpc("authority", "call_local", "reliable")
func _cough() -> void:
	Sfx.play_at(self, "hit_metal", place.origin, 0.0, 0.5, 40.0)
	Vfx.burst(self, place.origin + Vector3.UP, Color(0.3, 0.3, 0.3), 10, 2.0, 0.12)


@rpc("authority", "call_local", "reliable")
func _apply(is_installed: bool, tries: int, running: bool) -> void:
	var started_now: bool = running and not engine_on
	var installed_now: bool = is_installed and not installed
	installed = is_installed
	attempts = tries
	engine_on = running
	_refresh()
	if engine_on:
		_make_vehicle()
	if installed_now:
		installed_changed.emit()
	if started_now:
		engine_started.emit()


func _refresh() -> void:
	if _hood == null:
		return
	_hood.prompt_key = "C5_PROMPT_INSTALL" if (active and not installed) else ""
	_key.prompt_key = "C5_PROMPT_TURN_KEY" if (active and installed and not engine_on) else ""
	_hood.get_parent().visible = not engine_on
	_key.get_parent().visible = not engine_on


## The shell is hidden and its collision switched off, then the real car stands in its place.
func _make_vehicle() -> void:
	if vehicle != null:
		return
	if shell != null:
		shell.visible = false
		for body: Node in shell.find_children("*", "CollisionObject3D", true, false):
			(body as CollisionObject3D).collision_layer = 0
			(body as CollisionObject3D).collision_mask = 0
		if shell is CollisionObject3D:
			(shell as CollisionObject3D).collision_layer = 0
	vehicle = Vehicle.create(Vehicle.Kind.CAR)
	vehicle.name = "PoliceVehicle"
	add_child(vehicle)
	vehicle.global_transform = place
	vehicle.set_multiplayer_authority(1)
	vehicle.surface_probe = _surface_at
	vehicle.restore_health = false
	_add_lights()
	Sfx.play_at(self, "engine_car", place.origin, 0.0, 1.0, 50.0)


## The road is the track plus a metre either side; the rest of the steppe and the yard is soft ground (40 km/h cap).
func _surface_at(point: Vector3) -> StringName:
	var found: Vector3 = Ch5Track.locate(point, _surface_hint)
	if _surface_hint >= 0 and absf(found.y) > 12.0:
		found = Ch5Track.locate(point)
	_surface_hint = int(found.z)
	return &"grass" if absf(found.y) > Ch5Track.HALF_WIDTH + 1.0 else &"road"


func _add_lights() -> void:
	for side: float in [-0.6, 0.6]:
		var light: SpotLight3D = SpotLight3D.new()
		light.position = Vector3(side, 0.9, -2.1)
		light.spot_range = 38.0
		light.spot_angle = 28.0
		light.light_energy = 3.0
		light.shadow_enabled = false
		vehicle.add_child(light)
		_lights.append(light)


func get_state() -> Dictionary:
	var xf: Transform3D = vehicle.global_transform if vehicle != null else place
	return {
		"installed": installed, "attempts": attempts, "engine_on": engine_on,
		"at": [xf.origin.x, xf.origin.y, xf.origin.z], "yaw": xf.basis.get_euler().y,
	}


func set_state(state: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var at: Variant = state.get("at")
	if at is Array and (at as Array).size() == 3 and bool(state.get("engine_on", false)):
		place = Transform3D(Basis(Vector3.UP, float(state.get("yaw", 0.0))), Vector3(float(at[0]), float(at[1]), float(at[2])))
	_apply.rpc(bool(state.get("installed", false)), int(state.get("attempts", 0)), bool(state.get("engine_on", false)))


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server() and (installed or engine_on):
		_apply.rpc_id(peer_id, installed, attempts, engine_on)
