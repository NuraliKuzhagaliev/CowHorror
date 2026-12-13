class_name FarmPower
extends Node
## Part 4C: the generator shed, the machinery shed and the rule "generator running + three matching fuses
## = the farm wakes up" (docs/chapters/ch4_mechanics.md sections 2.4, 2.5 and 4.4).

const CANISTER: ItemData = preload("res://game/items/data/canister.tres")
const WRENCH: ItemData = preload("res://game/items/data/wrench.tres")
const SPARK_PLUG: ItemData = preload("res://game/items/data/spark_plug.tres")
const SHED_KEY: ItemData = preload("res://game/items/data/shed_key.tres")
const MATCHES: ItemData = preload("res://game/items/data/matches.tres")
const GENERATOR_AT: Vector3 = Vector3(-47.5, 0.0, -4.0)
const TRACTOR_AT: Vector3 = Vector3(-50.0, 0.9, -28.0)

var generator: FarmGenerator
var shed_lock: Ch4KeyLock
var canister: WorldItem
var wrench: WorldItem
var spark_plug: WorldItem
var plug_source: SparkPlugSource
var shed_door: Door

var _b: GrayBuilder
var _progress: Ch4Progress
var _barn: FarmBarn
var _seen_seed: int = -1


func build(builder: GrayBuilder, progress: Ch4Progress, barn: FarmBarn) -> void:
	_b = builder
	_progress = progress
	_barn = barn
	_build_generator_shed()
	_build_machinery_shed()
	for slot: ColourSocket in barn.sockets:
		slot.placed_changed.connect(_on_slot_changed)
	generator.running_changed.connect(_on_running_changed)
	_refresh_seeded()


func _process(_delta: float) -> void:
	if SeedService.seed_value != _seen_seed:
		_refresh_seeded()


func apply_flag(flag: StringName, value: bool) -> void:
	if flag == &"escaped":
		generator.hints_open = value


func _build_generator_shed() -> void:
	shed_door = _b.root.get_node("GeneratorShedDoor") as Door
	shed_lock = Ch4KeyLock.new()
	shed_lock.name = "ShedLock"
	shed_lock.door = shed_door
	shed_lock.key = SHED_KEY
	shed_lock.position = Vector3(-41.7, 1.3, -2.6)
	_b.add_parts(shed_lock, Vector3(0.2, 0.3, 0.3), Color(0.3, 0.3, 0.32))
	_b.make_interactable(shed_lock)
	_b.root.add_child(shed_lock)
	_b.note("ShedNote", Vector3(-41.7, 1.8, -5.0), "C4_D12_TITLE", "C4_D12_TEXT")
	generator = FarmGenerator.new()
	generator.name = "Generator"
	generator.fuel = CANISTER
	generator.plug_item = SPARK_PLUG
	generator.wrench_item = WRENCH
	generator.position = GENERATOR_AT
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.4, 1.0, 0.9)
	shape.shape = box
	shape.position.y = 0.5
	generator.add_child(shape)
	_b.root.add_child(generator)
	_b.hide_spot("ShedCrate", Vector3(-44.0, 0.0, -1.6), PI, Vector3(1.0, 0.8, 0.9), 1, 0.5)


func _build_machinery_shed() -> void:
	var tractor: SparkPlugSource = SparkPlugSource.new()
	tractor.name = "Tractor"
	tractor.collision_layer = 1
	tractor.position = TRACTOR_AT
	_b.add_parts(tractor, Vector3(3.0, 1.8, 1.8), Color(0.2, 0.4, 0.2))
	_b.decor(tractor, Vector3(0.9, 1.0, 1.0), Vector3(-1.9, 0.0, 0.0), Color(0.15, 0.3, 0.15), "Engine")
	_b.make_interactable(tractor)
	spark_plug = _b.hidden_item("SparkPlug", SPARK_PLUG, TRACTOR_AT + Vector3(0.0, 1.5, 1.4))
	plug_source = tractor
	plug_source.plug = spark_plug
	_b.root.add_child(tractor)
	_b.box(_b.root, Vector3(2.4, 0.9, 0.8), Vector3(-51.0, 0.45, -33.0), Color(0.45, 0.35, 0.25), "Workbench")
	wrench = _b.item("Wrench", WRENCH, Vector3(-51.0, 1.0, -33.0))
	_b.box(_b.root, Vector3(2.0, 1.6, 0.5), Vector3(-46.0, 0.8, -34.5), Color(0.4, 0.4, 0.42), "Shelf")
	_b.item("Matches", MATCHES, Vector3(-46.0, 1.7, -34.4))
	_b.box(_b.root, Vector3(1.2, 0.8, 0.6), Vector3(-41.0, 0.4, -27.5), Color(0.5, 0.45, 0.15), "BatteryCharger")
	canister = _b.item("Canister", CANISTER, Ch4Rules.CANISTER_SPOTS[0])
	_b.hide_spot("ToolLocker", Vector3(-52.0, 0.0, -26.0), PI / 2.0, Vector3(0.9, 1.9, 0.9), 1, 1.55)


## The fuel can lies at one of two spots, by the seed (which may arrive after the level).
func _refresh_seeded() -> void:
	_seen_seed = SeedService.seed_value
	if canister.state == WorldItem.State.IN_WORLD and not canister.get_meta(&"moved", false):
		canister.global_position = Ch4Rules.CANISTER_SPOTS[Ch4Rules.canister_spot(_seen_seed)]
		canister.set_meta(&"moved", true)


func _on_running_changed(_running: bool) -> void:
	_check_power.call_deferred()


func _on_slot_changed(_count: int) -> void:
	_check_power.call_deferred()


## Host only: the engine runs; with all three fuses in, the farm wakes up. It looks at the state at the end
## of the frame, so a checkpoint that is being put back (node after node) cannot trip it half way.
func _check_power() -> void:
	if not multiplayer.is_server():
		return
	if generator.is_running():
		_progress.set_flag(&"gen")
		if _barn.sockets.all(func(slot: ColourSocket) -> bool: return slot.is_complete()):
			_progress.set_flag(&"power")
