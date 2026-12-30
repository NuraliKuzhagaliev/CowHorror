class_name Ch5Controller
extends Node3D
## Chapter 5 on the farm (docs/chapters/ch5_mechanics.md): builds the escape world, runs the stage
## machine, ties the parts together (charger, car, ashes, gate, chase, finale) and keeps the
## progress for checkpoints. The host decides; every peer builds the same nodes in _ready().

signal stage_changed(stage: int)

const WORLD_ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const DATA_DIR: String = "res://game/items/data/"
const OBJECTIVES: Dictionary = {
	Ch5Rules.Stage.CHARGE: "OBJ_C5_CHARGE", Ch5Rules.Stage.INSTALL: "OBJ_C5_INSTALL", Ch5Rules.Stage.START: "OBJ_C5_START",
	Ch5Rules.Stage.READY: "OBJ_C5_GATE", Ch5Rules.Stage.CHASE: "OBJ_C5_DRIVE",
}
const BARN_STARE: Vector3 = Vector3(0.0, 0.0, -12.0)

var _spawn_checkpoint: Checkpoint
var stage: Ch5Rules.Stage = Ch5Rules.Stage.INACTIVE
var farm: Node3D
var charger: Ch5Charger
var car: Ch5Car
var gate: Ch5Gate
var ashes: Ch5Ashes
var chase: Ch5Chase
var finale: Ch5Finale
## How many flares the car had to supply at the chase start (they are rebuilt after a reload).
var car_flares: int = 0

var _items_built: bool = false
var _home: Dictionary[String, Vector3] = {}
var _lost_for: Dictionary[String, float] = {}
var _guard_clock: float = 0.0
var _waves_sent: int = 0
var _wave_retry: float = 0.0
var _wave_tries: int = 0
var _director_paused: bool = false
var _restore_chase: bool = false
var _restore_clock: float = 0.0
var _seen_chapter: int = 0


## Builds the controller for a farm; the farm adds it as a child.
static func create(for_farm: Node3D) -> Ch5Controller:
	var controller: Ch5Controller = Ch5Controller.new()
	controller.name = "Ch5"
	controller.farm = for_farm
	return controller


func _ready() -> void:
	add_to_group(&"stateful")
	_ensure_shells()
	Ch5World.build_land(self)
	Ch5World.build_track(self)
	_build_parts()
	_build_checkpoints()
	multiplayer.peer_connected.connect(_send_state)
	if ChapterDirector.current != null:
		_seen_chapter = ChapterDirector.current.chapter
		ChapterDirector.current.chapter_changed.connect(_on_chapter_changed)
		if _seen_chapter == 5:
			_activate(false)


func _exit_tree() -> void:
	_pause_director(false)


## The sky grows lighter along the chase (every peer, from where the car is): the night turns toward dawn
## and the finale's dawn beat only finishes it.
const DAWN_AT_BRIDGE: float = 0.55


func _process(_delta: float) -> void:
	if stage < Ch5Rules.Stage.CHASE or car == null or car.vehicle == null:
		return
	var sky: WorldEnvironment = get_parent().find_child("Sky", true, false) as WorldEnvironment
	if sky == null or sky.environment == null:
		return
	var along: float = clampf(Ch5Track.locate(car.vehicle.global_position).x / maxf(Ch5Track.length(), 1.0), 0.0, 1.0)
	TimeOfDay.blend_to_dawn(sky.environment, TimeOfDay.Preset.FARM_NIGHT, along * DAWN_AT_BRIDGE)


func _physics_process(delta: float) -> void:
	if not multiplayer.is_server() or stage == Ch5Rules.Stage.INACTIVE:
		return
	_guard_items(delta)
	_run_holdout(delta)
	_watch_chase_start()
	_run_restore(delta)


# ---- building -------------------------------------------------------------------------------

func _ensure_shells() -> void:
	var wanted: Dictionary = {
		"PoliceCar": [FarmLayout.POLICE_CAR, Vector3(1.9, 1.4, 4.0)],
		"Gate": [FarmLayout.GATE_CENTRE, Vector3(FarmLayout.GATE_WIDTH, 3.0, 0.3)],
	}
	for shell_name: String in wanted:
		if Ch5World.shell(farm, shell_name) == null:
			var size: Vector3 = (wanted[shell_name] as Array)[1] as Vector3
			var body: Node3D = Ch5World.box(farm, size, (wanted[shell_name] as Array)[0] + Vector3(0.0, size.y / 2.0, 0.0), Color(0.3, 0.35, 0.5))
			body.name = shell_name


func _build_parts() -> void:
	charger = Ch5Charger.new()
	charger.name = "Charger"
	charger.position = FarmLayout.MACHINERY_SHED + Ch5Rules.CHARGER_OFFSET
	add_child(charger)
	charger.charged_changed.connect(_on_charged)
	car = Ch5Car.new()
	car.name = "Car"
	var shell: Node3D = Ch5World.shell(farm, "PoliceCar")
	car.shell = shell
	car.place = Transform3D(Basis(Vector3.UP, shell.global_rotation.y), FarmLayout.POLICE_CAR) if shell != null else car.place
	car.charger = charger
	add_child(car)
	car.installed_changed.connect(_on_installed)
	car.engine_started.connect(_on_engine_started)
	gate = Ch5Gate.new()
	gate.name = "GateLogic"
	gate.gate_shell = Ch5World.shell(farm, "Gate")
	add_child(gate)
	gate.opened.connect(_on_gate_opened)
	ashes = Ch5Ashes.new()
	ashes.name = "Ashes"
	ashes.position = Vector3.ZERO
	add_child(ashes)
	chase = Ch5Chase.new()
	chase.name = "Chase"
	chase.car = car
	add_child(chase)
	chase.bridge_reached.connect(_on_bridge_reached)
	finale = Ch5Finale.new()
	finale.name = "Finale"
	add_child(finale)
	finale.finished.connect(_on_finale_finished)


func _build_checkpoints() -> void:
	var index: int = Chapters.level_index(5)
	_checkpoint("cp5_0", FarmLayout.SPAWN_CH5, index, true)
	_checkpoint("cp5_1", car.place.origin + Vector3(3.0, 0.0, 0.0), index, false)
	_checkpoint("cp5_2", Vector3(0.0, 0.0, float(Ch5Rules.CHASE["start_line_z"]) + 2.0), index, false)


## Areas exist for the spawn (a trigger) and for the other two, which are reached by script.
func _checkpoint(id: String, at: Vector3, index: int, trigger: bool) -> void:
	var point: Checkpoint = Checkpoint.new()
	point.name = id
	point.checkpoint_id = id
	point.level_index = index
	point.position = at
	point.size = Vector3(4.0, 3.0, 4.0)
	add_child(point)
	point.owner = farm
	# The spawn point is a live trigger only once chapter 5 is on (the fuse box room is used in chapter 4).
	point.monitoring = false
	if trigger:
		_spawn_checkpoint = point


## The things of the chapter that lie about: built when chapter 5 is on, the same on every peer.
func _build_items() -> void:
	if _items_built:
		return
	_items_built = true
	var shed: Vector3 = FarmLayout.MACHINERY_SHED + Ch5Rules.SHELF_OFFSET
	Ch5World.box(self, Vector3(2.6, 1.0, 0.5), shed + Vector3(0.0, 0.5, 0.0), Color(0.35, 0.28, 0.2))
	var trunk: Transform3D = car.place * Transform3D(Basis.IDENTITY, Ch5Rules.TRUNK_OFFSET)
	var battery: WorldItem = _item("Battery", "car_battery", trunk.origin + Vector3(1.0, 0.3, 0.4))
	charger.battery_item = battery
	Ch5World.box(self, Vector3(0.6, 0.3, 0.4), trunk.origin + Vector3(-0.6, 0.15, 0.0), Color(0.8, 0.45, 0.1), false)
	# The box in the trunk: always the same flares, whatever the team size (GDD 10.1).
	for index: int in ResourcePlanner.flares(5, 1):
		_item("TrunkFlare_%d" % index, "flare_round", trunk.origin + Vector3(-0.8 + 0.4 * float(index), 0.5, 0.0))
	_item("Matches", "matches", shed + Vector3(-0.8, 1.05, 0.0))
	# [SHOULD] a hand flare (GDD 10): 60 s of light that keeps the cow away and draws the farmer.
	_item("HandFlare", "hand_flare", shed + Vector3(-0.8, 1.05, 0.3))
	ashes.canister_item = _item("Canister", "canister", FarmLayout.GENERATOR_SHED + Ch5Rules.CANISTER_OFFSET)
	var team: int = clampi(Ch5World.team_size(get_tree()), 1, 4)
	for index: int in ResourcePlanner.batteries(5, team):
		_item("Spare_%d" % index, "battery", shed + Vector3(0.2 + 0.3 * index, 1.05, 0.0))
	for index: int in ResourcePlanner.firecrackers(5, team):
		_item("Firecracker_%d" % index, "firecrackers", shed + Vector3(0.2 + 0.3 * index, 1.05, 0.2))
	for index: int in 4:
		_item("Bottle_%d" % index, "bottle", shed + Vector3(-1.0 + 0.3 * index, 1.15, -0.1))
	# The start kit already lies at the spawn: farm.gd places it for chapters 4 and 5 alike.
	_set_stage_flags()


func _item(item_name: String, data_name: String, at: Vector3) -> WorldItem:
	var item: WorldItem = WORLD_ITEM.instantiate() as WorldItem
	item.name = item_name
	item.data = load(DATA_DIR + data_name + ".tres") as ItemData
	item.position = at
	add_child(item)
	_home[item_name] = at
	return item


# ---- the chapter starts ---------------------------------------------------------------------

func _on_chapter_changed(chapter: int) -> void:
	var was: int = _seen_chapter
	_seen_chapter = chapter
	if chapter == 5 and stage == Ch5Rules.Stage.INACTIVE:
		_activate(was == 4)


## `live`: the team just came from chapter 4 and is moved to the spawn of chapter 5.
func _activate(live: bool) -> void:
	_build_items()
	if _spawn_checkpoint != null:
		_spawn_checkpoint.monitoring = true
	if not multiplayer.is_server():
		return
	if stage == Ch5Rules.Stage.INACTIVE:
		_set_stage(Ch5Rules.Stage.CHARGE)
	if live:
		_teleport_team()


func _teleport_team() -> void:
	var slot: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		player.respawn.rpc_id(player.get_multiplayer_authority(), FarmLayout.SPAWN_CH5 + FarmLayout.SPAWN_STEP_CH5 * float(slot))
		slot += 1


func _set_stage(next: Ch5Rules.Stage) -> void:
	if not multiplayer.is_server() or next <= stage:
		return
	_net_stage.rpc(int(next))
	_set_objective_later()


func _set_objective_later() -> void:
	await get_tree().create_timer(0.8, false).timeout
	if Notebook.current != null and OBJECTIVES.has(stage):
		Notebook.current.set_objective(String(OBJECTIVES[stage]))


@rpc("authority", "call_local", "reliable")
func _net_stage(next: int) -> void:
	stage = clampi(next, 0, Ch5Rules.Stage.DONE) as Ch5Rules.Stage
	_set_stage_flags()
	stage_changed.emit(int(stage))


func _set_stage_flags() -> void:
	var on: bool = stage >= Ch5Rules.Stage.CHARGE
	charger.active = on and stage < Ch5Rules.Stage.READY
	car.active = on and stage < Ch5Rules.Stage.READY
	gate.active = on and stage <= Ch5Rules.Stage.CHASE
	gate.car_ready = stage >= Ch5Rules.Stage.READY
	ashes.enabled = on and stage < Ch5Rules.Stage.CHASE
	charger._refresh()
	car._refresh()
	gate._refresh()


# ---- stage events (host) --------------------------------------------------------------------

func _on_charged() -> void:
	if multiplayer.is_server() and stage == Ch5Rules.Stage.CHARGE:
		_set_stage(Ch5Rules.Stage.INSTALL)


func _on_installed() -> void:
	if multiplayer.is_server() and stage < Ch5Rules.Stage.START:
		_set_stage(Ch5Rules.Stage.START)


func _on_engine_started() -> void:
	if not multiplayer.is_server() or stage >= Ch5Rules.Stage.READY:
		return
	_set_stage(Ch5Rules.Stage.READY)
	_zorka_stares()
	_reach("cp5_1", car.place.origin + Vector3(3.0, 0.5, 0.0))


func _reach(id: String, spawn: Vector3) -> void:
	if CheckpointService.current != null:
		CheckpointService.current.reach(farm, id, spawn, Chapters.level_index(5))


## The headlights find Zorka standing by the barn (SCRIPT beat 5.2).
func _zorka_stares() -> void:
	var cow: Zorka = Ch5World.monsters_of(get_tree())["cow"] as Zorka
	if cow == null or cow.is_hunting():
		return
	if cow.state == Zorka.State.BACKSTAGE:
		cow.call(&"_return_from_backstage")
	cow.global_position = BARN_STARE
	cow.look_at(car.place.origin, Vector3.UP)
	cow.rotation.x = 0.0
	cow.rotation.z = 0.0
	cow.call(&"_on_noise", car.place.origin, 9999.0, NoiseSystem.Kind.ENGINE, 0)


func _on_gate_opened(first_time: bool) -> void:
	if not multiplayer.is_server() or not first_time or ashes.farmer_gone:
		return
	var farmer: Farmer = Ch5World.monsters_of(get_tree())["farmer"] as Farmer
	if farmer != null and farmer.state != Zorka.State.BACKSTAGE:
		farmer.call(&"_on_noise", FarmLayout.GATE_CENTRE, 9999.0, NoiseSystem.Kind.ENGINE, 0)


# ---- the hold-out ---------------------------------------------------------------------------

func _run_holdout(delta: float) -> void:
	var charging: bool = charger.is_charging()
	_pause_director(charging)
	if not charging:
		return
	_wave_retry = maxf(_wave_retry - delta, 0.0)
	var times: Array[float] = Ch5Rules.wave_times(charger.required)
	if _waves_sent >= times.size() or charger.charge < times[_waves_sent] or _wave_retry > 0.0:
		return
	if _send_wave(_waves_sent):
		_waves_sent += 1
		_wave_tries = 0
	else:
		_wave_tries += 1
		_wave_retry = Ch5Rules.WAVE_RETRY
		if _wave_tries >= Ch5Rules.WAVE_TRIES:
			_waves_sent += 1
			_wave_tries = 0


## Sends the monster of this wave to the shed, once, if it is free to go. Returns whether it went.
func _send_wave(index: int) -> bool:
	var found: Dictionary = Ch5World.monsters_of(get_tree())
	var monster: Zorka = (found["cow"] if Ch5Rules.wave_is_cow(index) else found["farmer"]) as Zorka
	if monster == null:
		return true
	if monster.is_hunting() or monster.state in [Zorka.State.BACKSTAGE, Zorka.State.STUNNED, Zorka.State.FLEE]:
		return false
	monster.call(&"_on_noise", charger.global_position, 9999.0, NoiseSystem.Kind.ENGINE, 0)
	return true


## The hold-out is a scripted sequence: the Director's peak rule is off while the charger runs.
func _pause_director(paused: bool) -> void:
	if paused == _director_paused:
		return
	_director_paused = paused
	if MonsterDirector.current != null:
		MonsterDirector.current.process_mode = Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT


# ---- the chase and the finale ---------------------------------------------------------------

func _watch_chase_start() -> void:
	if stage != Ch5Rules.Stage.READY or car.vehicle == null:
		return
	var vehicle: Vehicle = car.vehicle
	var living: int = Ch5World.living_players(get_tree()).size()
	var aboard: int = 0
	for peer: int in vehicle.occupants:
		if peer != 0:
			aboard += 1
	if Ch5Rules.chase_may_start(vehicle.global_position.z, vehicle.driver() != 0, living, aboard):
		_start_chase()


func _start_chase() -> void:
	_set_stage(Ch5Rules.Stage.CHASE)
	gate.lock_open()
	ensure_flares()
	_send_monsters_backstage()
	_reach("cp5_2", car.vehicle.global_position)
	chase.begin(car.vehicle)


func _send_monsters_backstage() -> void:
	for monster: Variant in Ch5World.monsters_of(get_tree()).values():
		if monster != null:
			(monster as Zorka).go_backstage(9999.0)


## Two flares are always to be had: if fewer lie about or are carried, the car supplies them.
func ensure_flares() -> void:
	var have: int = 0
	for node: Node in get_tree().get_nodes_in_group(WorldItem.GROUP):
		var item: WorldItem = node as WorldItem
		if item != null and item.data.tool == ItemData.Tool.FLARE_AMMO and item.state != WorldItem.State.CONSUMED:
			have += 1
	var missing: int = maxi(ResourcePlanner.flares(5, 1) - have, 0)
	if missing > 0:
		_make_car_flares.rpc(missing)


@rpc("authority", "call_local", "reliable")
func _make_car_flares(count: int) -> void:
	car_flares = count
	for index: int in count:
		if get_node_or_null("CarFlare_%d" % index) == null:
			_item("CarFlare_%d" % index, "flare_round", car.place.origin + Vector3(0.0, 1.5, 0.6 * float(index)))


func _on_bridge_reached() -> void:
	if not multiplayer.is_server():
		return
	_set_stage(Ch5Rules.Stage.FINALE)
	finale.begin(car.vehicle)


func _on_finale_finished() -> void:
	if multiplayer.is_server():
		_set_stage(Ch5Rules.Stage.DONE)


# ---- reload at CP5.2 ------------------------------------------------------------------------

## After a load into the chase stage: wait for the bodies, seat everyone, restart the chase.
func _run_restore(delta: float) -> void:
	if not _restore_chase or car.vehicle == null:
		return
	_restore_clock += delta
	if _restore_clock >= 1.0 and car.vehicle.occupants.count(0) == car.vehicle.occupants.size():
		_seat_everyone(car.vehicle)
	if _restore_clock >= 3.0:
		_restore_chase = false
		_send_monsters_backstage()
		chase.begin(car.vehicle)


func _seat_everyone(vehicle: Vehicle) -> void:
	var peers: Array[int] = []
	for player: Player in Ch5World.living_players(get_tree()):
		peers.append(player.get_multiplayer_authority())
	peers.sort()
	var seats: Array[int] = []
	seats.resize(vehicle.occupants.size())
	seats.fill(0)
	for index: int in mini(peers.size(), seats.size()):
		seats[index] = peers[index]
	vehicle._apply_occupants.rpc(seats)


# ---- items that cannot be lost --------------------------------------------------------------

## An item of the chapter that ends up out of reach goes back where it was after 30 s.
func _guard_items(delta: float) -> void:
	_guard_clock += delta
	if _guard_clock < 1.0:
		return
	_guard_clock = 0.0
	for item_name: String in _home:
		var item: WorldItem = get_node_or_null(item_name) as WorldItem
		if item == null or item.state != WorldItem.State.IN_WORLD:
			_lost_for.erase(item_name)
			continue
		var gone: bool = item.global_position.y < -2.0 or absf(item.global_position.x) > 400.0
		if not gone:
			_lost_for.erase(item_name)
			continue
		_lost_for[item_name] = _lost_for.get(item_name, 0.0) + 1.0
		if _lost_for[item_name] >= Ch5Rules.ITEM_RETURN_SECONDS:
			_lost_for.erase(item_name)
			item.release(_home[item_name], Vector3.ZERO)


# ---- save -----------------------------------------------------------------------------------

func get_state() -> Dictionary:
	return {"stage": int(stage), "car_flares": car_flares}


func set_state(saved: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var restored: int = clampi(int(saved.get("stage", 0)), 0, Ch5Rules.Stage.DONE)
	var flares: int = clampi(int(saved.get("car_flares", 0)), 0, 2)
	# A save taken during the finale comes back as the chase; nothing later is kept.
	if restored >= Ch5Rules.Stage.FINALE:
		restored = Ch5Rules.Stage.CHASE
	_net_stage.rpc(restored)
	# The notebook is restored after the world; the line of the restored stage is set again afterwards.
	_set_objective_later()
	if flares > 0:
		_make_car_flares.rpc(flares)
	if restored == Ch5Rules.Stage.CHASE:
		_restore_chase = true
		_restore_clock = 0.0


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server():
		_net_stage.rpc_id(peer_id, int(stage))
