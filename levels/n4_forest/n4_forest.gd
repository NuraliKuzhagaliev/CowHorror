extends Node3D
## Chapter 4 "The Forest" (docs/story/NEW_STORY_SPEC.md section 4, docs/chapters/n4_mechanics.md): the pine forest, the
## trail, the ranger tower with its radio room, the three fuse panels of the line, the cow, and the beat machine
## `N4Story`. Raw graybox built in code on every peer in `_ready()` (same names, same order); only the host decides.
## Permanent death (`Chapters.TABLE` "permadeath"): the dead stay dead, a wipe ends the game with STATIC.

const CHAPTER: int = N4Rules.CHAPTER
## Which way the moon stands behind the clouds (degrees, SkyRig), and how much brighter than elsewhere the air is: under
## pines the trail has to be readable.
const MOON_HEADING: float = 20.0
const AIR: float = 1.6
const DAWN_SECONDS: float = 9.0
## Where the first player stands; the others stand beside.
var spawn_point: Vector3 = N4Rules.SPAWN

## The last scene of those who lived: day breaks, on every peer (N4Scenes).
var is_morning: bool = false:
	set(value):
		is_morning = value
		if value:
			(get_node(^"SkyRig") as SkyRig).change_to(SkyRig.Kind.DAWN, DAWN_SECONDS)

var forest: N4Forest
var station: N4Station
var story: N4Story
var narrator: StoryNarrator
var zorka: Zorka
var worker: N4Worker
var body: N4Worker
var line_sync: LineSync


func _ready() -> void:
	N4Scenes.register_all()
	var sky: SkyRig = SkyRig.create(self, SkyRig.Kind.NIGHT_CLOUDS, MOON_HEADING)
	sky.environment.ambient_light_energy *= AIR
	AfterRain.mist(sky.environment)
	forest = N4Forest.new(self)
	forest.build()
	AfterRain.soak(self, find_child("Ground", true, false))
	station = N4Station.new()
	station.name = "Station"
	add_child(station)
	_build_people()
	_build_checkpoints()
	_build_filmables()
	_build_line()
	_build_zorka()
	StartKit.place(self, spawn_point + Vector3(2.0, 0.0, 0.0), CHAPTER)
	narrator = StoryNarrator.new()
	narrator.name = "Narrator"
	add_child(narrator)
	story = N4Story.new()
	story.name = "Story"
	add_child(story)
	story.setup(self, narrator)
	MapBounds.add_to(self, preload("res://levels/n4_forest/bounds.tres"))
	if multiplayer.is_server():
		forest.bake_navigation()


func _exit_tree() -> void:
	if forest != null:
		forest.restore_navigation_map()


# ---- the parts ---------------------------------------------------------------------------------

func _build_people() -> void:
	worker = N4Worker.new()
	worker.name = "Stepanych"
	worker.visible = false
	add_child(worker)
	body = N4Worker.new()
	body.name = "StepanychBody"
	body.visible = false
	add_child(body)
	# The body is looked at (E) beside panel A, with the walkie of the dead man at his hip.
	var prop: StoryProp = StoryProp.new()
	prop.name = "BodyProp"
	prop.prompt_key = "N4_PROMPT_INSPECT"
	prop.position = N4Rules.PANELS[0] + N4Rules.BODY_OFFSET + Vector3(0.0, 0.3, 0.0)
	Graybox.add_parts(prop, Vector3(0.8, 0.5, 1.9), Color(0.0, 0.0, 0.0, 0.0))
	(prop.get_node(^"Mesh") as MeshInstance3D).visible = false
	add_child(prop)
	var data: ItemData = load("res://game/items/data/walkie_talkie.tres") as ItemData
	Graybox.item(self, "StepanychWalkie", data, prop.position + Vector3(0.6, 0.4, 0.0))


## cp4_0 at the trail head, cp4_1 in the cabin (armed at CCTV), cp4_2 in the clearing (armed at POWER_ON).
func _build_checkpoints() -> void:
	_checkpoint("Checkpoint0", "cp4_0", Vector3(8.0, 2.0, 6.0), Vector3(spawn_point.x, 0.0, spawn_point.z), false)
	_checkpoint("Checkpoint1", "cp4_1", Vector3(11.0, 2.5, 7.0), Vector3(0.0, 0.0, -262.0), true)
	_checkpoint("Checkpoint2", "cp4_2", Vector3(2.0 * N4Rules.PROGRESS_RADIUS_RETURN, 3.0, 2.0 * N4Rules.PROGRESS_RADIUS_RETURN), Vector3(0.0, 0.0, -250.0), true)


func _checkpoint(node_name: String, id: String, size: Vector3, at: Vector3, gated: bool) -> void:
	var checkpoint: Checkpoint = GatedCheckpoint.new() if gated else Checkpoint.new()
	checkpoint.name = node_name
	checkpoint.checkpoint_id = id
	checkpoint.level_index = Chapters.level_index(CHAPTER)
	checkpoint.size = size
	checkpoint.position = at
	if gated:
		(checkpoint as GatedCheckpoint).armed = false
	add_child(checkpoint)


## Everything worth filming gets a marker (M2.2): the cow, the body, the panels.
func _build_filmables() -> void:
	var remains: Filmable = Filmable.new()
	remains.name = "BodyFilmable"
	remains.category = Filmable.Category.REMAINS
	remains.height = 0.5
	body.add_child(remains)


func _build_line() -> void:
	line_sync = LineSync.new()
	line_sync.name = "LineSync"
	add_child(line_sync)
	line_sync.power = station.power


func _build_zorka() -> void:
	zorka = Zorka.new()
	zorka.name = "Zorka"
	# The story saves and restores her itself (she is not in the world before WAIT).
	zorka.saves_in_checkpoint = false
	add_child(zorka)
	N4Story.park(zorka)
	var cow_filmable: Filmable = Filmable.new()
	cow_filmable.name = "ZorkaFilmable"
	cow_filmable.category = Filmable.Category.ZORKA
	cow_filmable.height = 1.4
	zorka.add_child(cow_filmable)
