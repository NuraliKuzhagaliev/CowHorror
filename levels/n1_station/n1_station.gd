extends Node3D
## Chapter 1 "The Station" as a raw graybox (docs/story/NEW_STORY_SPEC.md section 1, docs/chapters/n1_mechanics.md):
## the artist's riverside stretch, the steppe road, the abandoned petrol station with its shop and outhouse, Arman's
## elm, the washed-out creek, the corn field and the farm's edge. This script builds the world on every peer in
## `_ready()`; `N1Story` (host) runs the beats.

const CHAPTER: int = 1
const BIKE_COUNT: int = 4
## Sunset turns into night over this many seconds of play (cosmetic, each peer on its own clock).
const DUSK_SECONDS: float = 120.0
## Fog inside the corn is this much thicker than outside.
const CORN_FOG_FACTOR: float = 1.5
const CORN_FOG_BLEND: float = 2.0
## How far ahead of him the trunk he stops at stands (m).
const TRUNK_AHEAD: float = 0.8
## The visible trunk of those two trees (m): the poplar model's own trunk is a thin line, too thin to lean against.
const TRUNK_RADIUS: float = 0.24
const TRUNK_HEIGHT: float = 4.0
const BARK: Color = Color(0.3, 0.22, 0.16)
const COW_MODEL_HEIGHT: float = 2.2

## Under the bridge of the riverside stretch; the bike path leads from here to the steppe road.
var spawn_point: Vector3 = RiversideKit.SPAWN + Vector3(0.0, 0.4, 0.0)
var story: N1Story
var narrator: StoryNarrator
var corn: N1Corn

var _sky: ProceduralSkyMaterial
var _environment: Environment
var _sun: DirectionalLight3D
var _base_fog: float = 0.0
var _clock: float = 0.0
var _was_scripted: bool = false


func _ready() -> void:
	N1Scenes.register_all()
	# Every peer needs the node that plays the story scenes (only the host starts them).
	CutscenePlayer.ensure(self)
	RiversideKit.place(self, true)
	N1World.build_all(self)
	N1Shop.build(self, Net.registry.entries.size())
	corn = N1Corn.build(self)
	_build_bikes()
	_build_arman()
	_build_finds()
	_build_trunks()
	_build_cow()
	_build_zones()
	_build_atmosphere()
	_build_checkpoints()
	StartKit.place(self, spawn_point + Vector3(2.0, 0.0, 0.0), CHAPTER)
	_build_story()
	MapBounds.add_to(self, preload("res://levels/n1_station/bounds.tres"))
	# The cow here is the story's own: the Director neither sends nor recalls her (it is a shared node of Main).
	if MonsterDirector.current != null:
		_was_scripted = MonsterDirector.current.scripted
		MonsterDirector.current.scripted = true


func _exit_tree() -> void:
	if MonsterDirector.current != null:
		MonsterDirector.current.scripted = _was_scripted


func _process(delta: float) -> void:
	_clock += delta
	TimeOfDay.apply_dusk(_sky, _environment, _sun, N1Rules.night_after(_clock, DUSK_SECONDS))
	_follow_corn_fog(delta)


# ---- the people and the things ------------------------------------------------------------

func _build_bikes() -> void:
	for index: int in BIKE_COUNT + 1:
		var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		bike.name = "Bike%d" % index
		bike.surface_probe = N1Rules.surface_at
		if index < BIKE_COUNT:
			# Single file on the 3 m path, a few metres ahead of the spawn, nose along the path.
			bike.position = Vector3(-20.9 - 0.2 * index, 0.1, spawn_point.z - 2.0 - 1.5 * index)
			bike.rotation.y = RiversideKit.SPAWN_YAW
		else:
			# Arman's own bike leans at the rack: a spare.
			bike.position = N1Rules.ARMAN_BIKE_SPOT
			bike.rotation = Vector3(0.0, 1.2, deg_to_rad(12.0))
		add_child(bike)
		var lamp: SpotLight3D = SpotLight3D.new()
		lamp.name = "Lamp"
		lamp.position = Vector3(0.0, 1.0, -0.8)
		lamp.spot_range = 28.0
		lamp.spot_angle = 38.0
		lamp.light_energy = 2.2
		lamp.light_color = Color(1.0, 0.95, 0.8)
		bike.add_child(lamp)


func _build_arman() -> void:
	var mover: ScriptedMover = ScriptedMover.new()
	mover.name = "Arman"
	mover.position = N1Rules.arman_route()[0]
	add_child(mover)
	var bike: Node3D = PsxMaterial.spawn(Vehicle.BIKE_MODEL)
	bike.name = "BikeModel"
	mover.add_child(bike)
	LimbAnimator.attach(bike, mover, LimbAnimator.Kind.BICYCLE)
	var body: ArmanNpc = ArmanNpc.new()
	body.name = "Body"
	body.position = Vector3(0.0, 0.1, 0.0)
	mover.add_child(body)
	var torch: SpotLight3D = SpotLight3D.new()
	torch.name = "Torch"
	torch.position = Vector3(0.3, 1.1, -0.4)
	torch.spot_range = 22.0
	torch.spot_angle = 30.0
	torch.light_energy = 2.5
	body.add_child(torch)
	var talk: StoryProp = StoryProp.new()
	talk.name = "Talk"
	talk.prompt_key = "N1_PROMPT_TALK"
	talk.cooldown = 10.0
	talk.position = Vector3(0.0, 0.9, 0.0)
	talk.collision_layer = 0
	Graybox.add_parts(talk, Vector3(0.5, 1.7, 0.5), Color(0.0, 0.0, 0.0))
	(talk.get_node(^"Mesh") as MeshInstance3D).visible = false
	mover.add_child(talk)


## The two trunks he stands facing when he stops (the first spot, and the one he moves on to): a metre ahead of him
## along the way he walked, so the last pose of the story has a trunk to stand against.
func _build_trunks() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1988
	var ways: Array[Array] = [[N1Rules.SCARED_SPOT, N1Rules.ABDUCTION], [N1Rules.ABDUCTION, N1Rules.ABDUCTION_2]]
	for way: Array in ways:
		var from: Vector3 = way[0]
		var to: Vector3 = way[1]
		var at: Vector3 = to + (to - from).normalized() * TRUNK_AHEAD
		RoadDressing.tree(self, at, rng)
		var cylinder: CylinderMesh = CylinderMesh.new()
		cylinder.top_radius = TRUNK_RADIUS
		cylinder.bottom_radius = TRUNK_RADIUS
		cylinder.height = TRUNK_HEIGHT
		cylinder.radial_segments = 8
		var bark: StandardMaterial3D = StandardMaterial3D.new()
		bark.albedo_color = BARK
		cylinder.material = bark
		var trunk: MeshInstance3D = MeshInstance3D.new()
		trunk.name = "Trunk%d" % get_child_count()
		trunk.mesh = cylinder
		trunk.position = at + Vector3(0.0, TRUNK_HEIGHT / 2.0, 0.0)
		add_child(trunk)
		PsxMaterial.apply_to(trunk)


## What the tree gives up after the scream: the torn jacket, the blood trail, the camcorder. Shut away until then.
func _build_finds() -> void:
	var jacket: StoryProp = StoryProp.new()
	jacket.name = "PropJacket"
	jacket.prompt_key = "N1_PROMPT_INSPECT"
	jacket.position = N1Story.JACKET_SPOT
	jacket.collision_layer = 0
	Graybox.add_parts(jacket, Vector3(0.9, 0.14, 0.7), Color(0.5, 0.06, 0.05))
	jacket.visible = false
	add_child(jacket)
	var jacket_mark: Filmable = Filmable.new()
	jacket_mark.name = "Filmable"
	jacket_mark.category = Filmable.Category.REMAINS
	jacket_mark.height = 0.4
	jacket.add_child(jacket_mark)
	var trail: Node3D = Node3D.new()
	trail.name = "BloodTrail"
	trail.visible = false
	add_child(trail)
	var from: Vector3 = N1Rules.ABDUCTION
	var to: Vector3 = N1Rules.BLOOD_TRAIL_END
	for index: int in 6:
		var at: Vector3 = from.lerp(to, float(index + 1) / 6.0)
		var blot: MeshInstance3D = Graybox.visual(trail, Vector3(0.9 - 0.08 * index, 0.02, 0.5), at + Vector3(0.0, 0.03, 0.0), Color(0.3, 0.02, 0.02))
		blot.rotation.y = 0.35 * index
	var camcorder: WorldItem = Graybox.item(self, "Camcorder", N1Story.camcorder_data(), N1Story.CAMCORDER_SPOT)
	var beacon: OmniLight3D = OmniLight3D.new()
	beacon.name = "RecLight"
	beacon.position = Vector3(0.0, 0.25, 0.0)
	beacon.omni_range = 3.0
	beacon.light_energy = 0.8
	beacon.light_color = Color(1.0, 0.1, 0.05)
	camcorder.add_child(beacon)


func _build_cow() -> void:
	var cow: N1Zorka = N1Zorka.new()
	cow.name = "Cow"
	cow.position = N1Rules.COW_START + Vector3(0.0, 0.2, 0.0)
	cow.visible = false
	cow.collision_layer = 0
	add_child(cow)
	var mark: Filmable = Filmable.new()
	mark.name = "Filmable"
	mark.category = Filmable.Category.ZORKA
	mark.height = COW_MODEL_HEIGHT
	cow.add_child(mark)


func _build_zones() -> void:
	Graybox.zone(self, "FarmZone", N1Rules.FARM_ZONE_SIZE, N1Rules.FARM_ZONE_CENTRE + Vector3(0.0, N1Rules.FARM_ZONE_SIZE.y / 2.0, 0.0))


func _build_checkpoints() -> void:
	var first: Checkpoint = Checkpoint.new()
	first.name = "Checkpoint0"
	first.checkpoint_id = "cp1_0"
	first.level_index = Chapters.level_index(CHAPTER)
	first.size = Vector3(8.0, 2.0, 6.0)
	first.position = Vector3(spawn_point.x, 0.0, spawn_point.z)
	add_child(first)
	# The forecourt checkpoint listens only once the story has reached the station.
	var yard: Checkpoint = Checkpoint.new()
	yard.name = "Checkpoint1"
	yard.checkpoint_id = "cp1_1"
	yard.level_index = Chapters.level_index(CHAPTER)
	yard.size = Vector3(30.0, 3.0, 40.0)
	yard.position = Vector3(N1Rules.CHECKPOINT_SPAWN.x, 0.0, N1Rules.CHECKPOINT_SPAWN.z)
	yard.monitoring = false
	add_child(yard)


func _build_story() -> void:
	narrator = StoryNarrator.new()
	narrator.name = "Narrator"
	add_child(narrator)
	story = N1Story.new()
	story.name = "Story"
	add_child(story)
	story.setup(self, narrator)


# ---- light and sky ------------------------------------------------------------------------

func _build_atmosphere() -> void:
	var parts: Dictionary = TimeOfDay.build_dusk(self)
	_sky = parts["sky"]
	_environment = parts["environment"]
	_sun = parts["sun"]
	_base_fog = _environment.fog_density


## The fog thickens while the local player is inside the corn.
func _follow_corn_fog(delta: float) -> void:
	var inside: bool = false
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player != null and player.is_multiplayer_authority() and N1Rules.in_corn(player.global_position):
			inside = true
	var wanted: float = _base_fog * (CORN_FOG_FACTOR if inside else 1.0)
	_environment.fog_density = lerpf(_environment.fog_density, wanted, clampf(delta / CORN_FOG_BLEND, 0.0, 1.0))
