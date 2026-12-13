class_name Generator
extends StaticBody3D
## P10, the farm generator (docs/GDD.md): fuel it, set the choke, then pull the cord. The order
## matters: pulling the cord without the choke only coughs, loudly. Once it runs it stays on,
## powers whatever listens to running_changed, and the monsters hear it all the time.

signal running_changed(is_running: bool)

enum Stage { EMPTY, FUELED, CHOKED, RUNNING }

const MODEL: PackedScene = preload("res://assets/models/props/generator.glb")
const COUGH_RADIUS: float = 22.0
## GDD section 11 P10: the running engine is heard 25 m around, continuously.
const RUN_NOISE_RADIUS: float = 25.0
## The pull that starts the engine is as loud as the engine itself.
const START_NOISE_RADIUS: float = RUN_NOISE_RADIUS
const RUN_NOISE_EVERY: float = 2.0
const CORD_SECONDS: float = 1.5

## The item that fuels it; null means it needs no fuel.
@export var fuel: ItemData

var stage: Stage = Stage.EMPTY

var _fuel_spot: Interactable
var _choke: Interactable
var _cord: Interactable
var _noise_clock: float = 0.0
var _hum: AudioStreamPlayer3D
var _smoke: CPUParticles3D


func _ready() -> void:
	add_to_group(&"stateful")
	add_child(PsxMaterial.spawn(MODEL))
	_fuel_spot = _interactable_of(self, "PROMPT_GEN_FUEL", Interactable.Kind.TAP)
	_choke = _make_part("Choke", Vector3(0.45, 0.8, 0.3), "PROMPT_GEN_CHOKE", Interactable.Kind.TAP)
	_cord = _make_part("Cord", Vector3(-0.45, 0.6, 0.3), "PROMPT_GEN_CORD", Interactable.Kind.HOLD)
	_cord.hold_seconds = CORD_SECONDS
	_fuel_spot.interacted.connect(_on_fuel)
	_choke.interacted.connect(_on_choke)
	_cord.interacted.connect(_on_cord)
	multiplayer.peer_connected.connect(_send_state)
	if fuel == null:
		stage = Stage.FUELED
	_update_prompts()


func _physics_process(delta: float) -> void:
	if stage != Stage.RUNNING or not multiplayer.is_server():
		return
	_noise_clock -= delta
	if _noise_clock <= 0.0:
		_noise_clock = RUN_NOISE_EVERY
		NoiseSystem.report(global_position, RUN_NOISE_RADIUS, NoiseSystem.Kind.ENGINE)


func is_running() -> bool:
	return stage == Stage.RUNNING


## Host only: fuel goes in.
func _on_fuel(player: Player) -> void:
	if not multiplayer.is_server() or stage != Stage.EMPTY:
		return
	var can: WorldItem = player.inventory.find_item(fuel)
	if can == null:
		player.show_message("MSG_GEN_NEEDS_FUEL")
		return
	can._apply_consumed.rpc()
	_apply_stage.rpc(Stage.FUELED)


## Host only: the choke lever, only useful once there is fuel.
func _on_choke(player: Player) -> void:
	if not multiplayer.is_server():
		return
	match stage:
		Stage.EMPTY:
			player.show_message("MSG_GEN_NEEDS_FUEL")
		Stage.FUELED:
			_apply_stage.rpc(Stage.CHOKED)


## Host only: the cord starts it only with the choke set; without it, it coughs.
func _on_cord(player: Player) -> void:
	if not multiplayer.is_server():
		return
	match stage:
		Stage.EMPTY:
			player.show_message("MSG_GEN_NEEDS_FUEL")
		Stage.FUELED:
			_cough(player)
		Stage.CHOKED:
			_start(player)


## Host only: the engine catches. The start is loud too.
func _start(player: Player) -> void:
	_apply_stage.rpc(Stage.RUNNING)
	NoiseSystem.report(global_position, START_NOISE_RADIUS, NoiseSystem.Kind.ENGINE, player.get_multiplayer_authority())


## Pulling the cord without the choke: it coughs and the whole farm hears.
func _cough(player: Player) -> void:
	_apply_cough.rpc()
	player.show_message("MSG_GEN_COUGH")
	NoiseSystem.report(global_position, COUGH_RADIUS, NoiseSystem.Kind.ENGINE, player.get_multiplayer_authority())


@rpc("authority", "call_local", "reliable")
func _apply_cough() -> void:
	Sfx.play_at(self, "hit_metal", global_position, 0.0, 0.55, 35.0)


@rpc("authority", "call_local", "reliable")
func _apply_stage(next: int) -> void:
	var was_running: bool = is_running()
	stage = clampi(next, Stage.EMPTY, Stage.RUNNING) as Stage
	_update_hum()
	_update_prompts()
	if is_running() != was_running:
		running_changed.emit(is_running())


## The motor is heard from far off while it runs.
func _update_hum() -> void:
	if _hum == null:
		_hum = Sfx.make_loop("generator", self, 0.0, 45.0)
	if _hum == null:
		return
	if _smoke == null:
		_smoke = Vfx.smoke(self, Color(0.5, 0.5, 0.5, 0.6), 5, 0.2)
		_smoke.position = Vector3(0.3, 0.9, 0.0)
	_smoke.emitting = stage == Stage.RUNNING
	if stage == Stage.RUNNING and not _hum.playing:
		_hum.play()
	elif stage != Stage.RUNNING and _hum.playing:
		_hum.stop()


func get_state() -> Dictionary:
	return {"stage": int(stage)}


func set_state(state: Dictionary) -> void:
	var value: Variant = state.get("stage", 0)
	_apply_stage.rpc(int(value) if value is int or value is float else 0)


func _send_state(peer_id: int) -> void:
	if multiplayer.is_server() and stage != Stage.EMPTY:
		_apply_stage.rpc_id(peer_id, int(stage))


func _update_prompts() -> void:
	_fuel_spot.prompt_key = "PROMPT_GEN_FUEL" if stage == Stage.EMPTY else ""
	_choke.prompt_key = "PROMPT_GEN_CHOKE" if stage == Stage.FUELED else ""
	_cord.prompt_key = "PROMPT_GEN_CORD" if stage in [Stage.FUELED, Stage.CHOKED] else ""


## An Interactable on this body (or a part of it), made if the scene did not bring one.
func _interactable_of(body: Node, prompt: String, interact_kind: Interactable.Kind) -> Interactable:
	var found: Interactable = body.get_node_or_null(^"Interactable") as Interactable
	if found == null:
		found = Interactable.new()
		found.name = "Interactable"
		body.add_child(found)
	found.prompt_key = prompt
	found.kind = interact_kind
	return found


## A small lever or cord handle on the side of the generator, with its own box to look at.
func _make_part(part_name: String, at: Vector3, prompt: String, interact_kind: Interactable.Kind) -> Interactable:
	var part: StaticBody3D = StaticBody3D.new()
	part.name = part_name
	part.position = at
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.25, 0.25, 0.25)
	shape.shape = box
	part.add_child(shape)
	add_child(part)
	return _interactable_of(part, prompt, interact_kind)
