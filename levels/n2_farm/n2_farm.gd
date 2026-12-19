extends Node3D
## Chapter 2 "The Farm" (docs/story/NEW_STORY_SPEC.md section 2, docs/chapters/n2_mechanics.md): the team comes out of the
## corn at the Rassvet farm, finds the farmer awake and the old UAZ on blocks, repairs it together, escapes when the cow
## kills the farmer, and drives until the petrol runs out at the village sign. A raw graybox built in code on every
## peer, in the same order, with fixed node names. The classes are `N2*` in game/story/n2/.

const CHAPTER: int = 2
const CHECKPOINTS: Array[Dictionary] = [
	{"id": "cp2_0", "at": Vector3(40.0, 0.0, -84.0), "size": Vector3(8.0, 2.0, 6.0)},
	{"id": "cp2_1", "at": Vector3(-40.0, 0.0, -24.0), "size": Vector3(26.0, 2.0, 22.0)},
	{"id": "cp2_2", "at": Vector3(-40.0, 0.0, -24.0), "size": Vector3(26.0, 2.0, 22.0)},
	{"id": "cp2_3", "at": Vector3(-40.0, 0.0, -24.0), "size": Vector3(26.0, 2.0, 22.0)},
]

const NIGHT_AMBIENT: float = 0.5
const NIGHT_FOG: float = 0.006
const NIGHT_MOON: float = 0.1

## Where the first player stands; the others stand 1 m to the right (Main does that).
var spawn_point: Vector3 = N2Rules.SPAWN
var spawn_step: Vector3 = Vector3.RIGHT

var narrator: StoryNarrator
var compound: N2Compound
var house: N2House
var field: N2Field
var repair: N2Repair
var monsters: N2Monsters
var escape: N2Escape
var chase: N2Chase
var story: N2Story
var keeper: KeyItemKeeper
var checkpoints: Dictionary[String, GatedCheckpoint] = {}


func _ready() -> void:
	N2Scenes.register_all()
	var statics: Node3D = Node3D.new()
	statics.name = "Statics"
	add_child(statics)
	var builder: GrayBuilder = GrayBuilder.new(self, statics)
	narrator = StoryNarrator.new()
	narrator.name = "Narrator"
	add_child(narrator)
	compound = _module(N2Compound.new(), "Compound")
	house = _module(N2House.new(), "House")
	field = _module(N2Field.new(), "Field")
	repair = _module(N2Repair.new(), "Repair")
	monsters = _module(N2Monsters.new(), "Monsters")
	compound.build(self, builder)
	_tune_night()
	house.build(self, builder)
	field.build(self, builder)
	repair.build(self, builder)
	# The farmer's navigation mesh is baked from everything solid built so far.
	monsters.build(self, builder)
	escape = _module(N2Escape.new(), "Escape")
	chase = _module(N2Chase.new(), "Chase")
	escape.setup(self, monsters, repair, compound, narrator)
	checkpoints = _build_checkpoints()
	story = _module(N2Story.new(), "Story")
	story.setup(self, narrator, {
		"compound": compound, "house": house, "repair": repair, "monsters": monsters,
		"escape": escape, "chase": chase, "checkpoints": checkpoints,
	})
	keeper = _module(KeyItemKeeper.new(), "Keeper")
	_guard_key_items()
	StartKit.place(self, spawn_point + Vector3(2.0, 0.0, 0.0), CHAPTER)
	add_child(RoomReverb.new())
	MapBounds.add_to(self, preload("res://levels/n2_farm/bounds.tres"))


func _module(node: Node, node_name: String) -> Variant:
	node.name = node_name
	add_child(node)
	return node


func _build_checkpoints() -> Dictionary[String, GatedCheckpoint]:
	var made: Dictionary[String, GatedCheckpoint] = {}
	for entry: Dictionary in CHECKPOINTS:
		var point: GatedCheckpoint = GatedCheckpoint.new()
		point.name = "Checkpoint%s" % String(entry["id"]).get_slice("_", 1)
		point.checkpoint_id = entry["id"]
		point.level_index = Chapters.level_index(CHAPTER)
		point.size = entry["size"]
		point.position = entry["at"]
		point.armed = entry["id"] == "cp2_0"
		add_child(point)
		made[point.checkpoint_id] = point
	return made


func _guard_key_items() -> void:
	for item: WorldItem in [compound.wheel, compound.petrol_can, compound.jack, compound.lug_wrench, house.rotor]:
		keeper.guard(item)
	keeper.guard(get_node(^"TractorBattery") as WorldItem)


## The farm's night is made for a flashlight; this chapter also drives a car across open fields, so the ambient light
## is a little brighter and the fog thinner (graybox readability, like the road of chapter 3).
func _tune_night() -> void:
	var sky: WorldEnvironment = get_node_or_null("Sky") as WorldEnvironment
	if sky != null and sky.environment != null:
		sky.environment.ambient_light_energy = NIGHT_AMBIENT
		sky.environment.fog_density = NIGHT_FOG
	var moon: DirectionalLight3D = get_node_or_null("Moon") as DirectionalLight3D
	if moon != null:
		moon.light_energy = NIGHT_MOON
