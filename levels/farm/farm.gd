extends Node3D
## The Rassvet farm: the level of chapters 4 and 5 (docs/chapters/ch4_mechanics.md). Chapter 4 plays here
## from the barn (FarmLayout.SPAWN_CH4); chapter 5 continues in the same world and is added by
## `farm_escape.gd` (builder D), which is attached when it exists. Everything is built in code as a
## graybox from the modules in game/ch4/, all on every peer in _ready, in the same order.

const ESCAPE_MODULE: String = "res://levels/farm/farm_escape.gd"
const CHAPTER: int = 4

## Where player 0 stands; the others stand 1 m to the right (Main does that).
var spawn_point: Vector3 = FarmLayout.SPAWN_CH4
var spawn_step: Vector3 = Vector3.RIGHT

var progress: Ch4Progress
var yard: FarmYard
var barn: FarmBarn
var house: FarmHouse
var cellar: FarmCellar
var power: FarmPower
var monsters: FarmMonsters
var scares: FarmScares
var resources: FarmResources
var keeper: KeyItemKeeper
var checkpoints: Dictionary[String, GatedCheckpoint] = {}

var _modules: Array[Node] = []


## Chapter 5 started from the chapter list: the farm is as chapter 4 leaves it (power on, the farmer awake).
func _finish_chapter_four_quietly() -> void:
	for flag: StringName in [&"gen", &"power", &"done"]:
		progress.set_flag(flag)


func _ready() -> void:
	# Chapter 5 started from the chapter list begins at the barn office door, not in the barn.
	if ChapterDirector.current != null and ChapterDirector.current.chapter == 5:
		spawn_point = FarmLayout.SPAWN_CH5
		spawn_step = FarmLayout.SPAWN_STEP_CH5
	var statics: Node3D = Node3D.new()
	statics.name = "Statics"
	add_child(statics)
	var builder: GrayBuilder = GrayBuilder.new(self, statics)
	progress = _module(Ch4Progress.new(), "Progress")
	yard = _module(FarmYard.new(), "Yard")
	barn = _module(FarmBarn.new(), "Barn")
	house = _module(FarmHouse.new(), "House")
	cellar = _module(FarmCellar.new(), "Cellar")
	power = _module(FarmPower.new(), "Power")
	resources = _module(FarmResources.new(), "Resources")
	yard.build(builder)
	barn.build(builder, progress)
	house.build(builder, progress)
	cellar.build(builder, progress)
	power.build(builder, progress, barn)
	resources.build(builder, FarmResources.team_size())
	# The navigation meshes are baked from everything solid built so far.
	monsters = _module(FarmMonsters.new(), "Monsters")
	monsters.build(builder, progress)
	scares = _module(FarmScares.new(), "Scares")
	scares.build(builder, progress, barn, house, cellar, monsters)
	checkpoints = FarmCheckpoints.build(self, progress)
	FarmHints.build(self, progress, barn, house, cellar)
	keeper = _module(KeyItemKeeper.new(), "Keeper")
	_guard_key_items()
	StartKit.place(self, spawn_point + Vector3(2.0, 0.0, 0.0), CHAPTER)
	add_child(RoomReverb.new())
	progress.flag_changed.connect(_on_flag)
	if ChapterDirector.current != null and ChapterDirector.current.chapter == 5 and multiplayer.is_server():
		_finish_chapter_four_quietly.call_deferred()
	progress.restored.connect(_arm_checkpoints)
	_arm_checkpoints()
	_attach_escape()
	MapBounds.add_to(self, preload("res://levels/farm/bounds.tres"))


## Every module learns of a change in the facts: lights, locks, checkpoints.
func _on_flag(flag: StringName, value: bool) -> void:
	for module: Node in [yard, barn, house, cellar, power]:
		module.call(&"apply_flag", flag, value)
	_arm_checkpoints()


func _arm_checkpoints() -> void:
	var facts: Dictionary = {}
	for flag: StringName in Ch4Progress.FLAGS:
		facts[flag] = progress.has(flag)
	var open: Dictionary[String, bool] = FarmCheckpoints.armed_for(facts)
	for id: String in open:
		checkpoints[id].arm(open[id])


func _guard_key_items() -> void:
	for item: WorldItem in [barn.fuse_a, barn.fuse_b, house.fuse_c, house.shed_key, power.canister, power.wrench, power.spark_plug, cellar.keys, cellar.badge]:
		keeper.guard(item)
	for node_name: String in ["Ladder", "Crate"]:
		keeper.guard(get_node(node_name) as WorldItem)


## Chapter 5 is a module of its own; until it is delivered the farm runs chapter 4 only.
func _attach_escape() -> void:
	if ResourceLoader.exists(ESCAPE_MODULE):
		var module: GDScript = load(ESCAPE_MODULE) as GDScript
		module.call(&"attach", self)


func _module(node: Node, node_name: String) -> Variant:
	node.name = node_name
	add_child(node)
	_modules.append(node)
	return node
