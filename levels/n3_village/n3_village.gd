extends Node3D
## Chapter 3 "The Village" (docs/story/NEW_STORY_SPEC.md section 3, docs/chapters/n3_mechanics.md): the creepy village
## Karaagash, the cow hunting in it, petrol, the police post by the forest and the attack. A raw graybox built in code on
## every peer: N3Village (plots), N3Post (the post), the vehicles, the officers, Zorka and the host's N3Story.

const CHAPTER: int = 3
## The storm of the farm has calmed to a quiet rain; towards the post it stops, and only the wet and the mist are left.
const RAIN: float = 0.45
const DRY_WITHIN: float = 130.0
const CLEARS_IN: float = 14.0
## Which way the moon stands behind the clouds (degrees, SkyRig).
const MOON_HEADING: float = 20.0
const NAV_CELL: float = 0.5
const NAV_BOX: AABB = AABB(Vector3(-150.0, -2.0, -700.0), Vector3(350.0, 12.0, 740.0))
## Where the first player stands; the others stand beside.
var spawn_point: Vector3 = N3Rules.SPAWN_PLAYERS

var story: N3Story
var attack: N3Attack
var storm: Storm
var narrator: StoryNarrator
var zorka: Zorka
var uaz: Vehicle
var niva: Vehicle
var nav_region: NavigationRegion3D

var _nav_map: RID


func _ready() -> void:
	N3Scenes.register_all()
	CutscenePlayer.ensure(self)
	AfterRain.mist(SkyRig.create(self, SkyRig.Kind.NIGHT_CLOUDS, MOON_HEADING).environment)
	var team: int = clampi(maxi(Net.registry.entries.size(), 1), 1, 4)
	N3Village.build(self, SeedService.seed_value, team)
	N3Post.build(self)
	_build_weather()
	_build_uaz()
	_build_officers()
	_build_zorka()
	_build_checkpoint()
	StartKit.place(self, spawn_point + Vector3(2.0, 0.0, 0.0), CHAPTER)
	_bake_navigation()
	_build_story()
	MapBounds.add_to(self, preload("res://levels/n3_village/bounds.tres"))


func _build_weather() -> void:
	AfterRain.soak(self, get_node(^"Ground"))
	storm = Storm.create(self)
	storm.begin(0.1, RAIN)
	var look: Timer = Timer.new()
	look.name = "Weather"
	look.autostart = true
	look.timeout.connect(_follow_weather)
	add_child(look)


## Each peer for itself, by where its own eyes are: after a checkpoint too.
func _follow_weather() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		var is_dry: bool = camera.global_position.distance_to(N3Rules.POST_CENTRE) < DRY_WITHIN
		storm.ease_to(0.0 if is_dry else RAIN, CLEARS_IN)


func _exit_tree() -> void:
	if _nav_map.is_valid():
		NavigationServer3D.map_set_cell_size(_nav_map, 0.25)
		NavigationServer3D.map_set_cell_height(_nav_map, 0.25)


## The UAZ of the last chapter on the road shoulder, empty tank, with its ignition and filler cap (health from the flag `car_health`).
func _build_uaz() -> void:
	uaz = Vehicle.create(Vehicle.Kind.CAR, true)
	uaz.name = "UAZ"
	uaz.position = N3Rules.SPAWN_CAR + Vector3(0.0, 0.1, 0.0)
	uaz.rotation.y = -PI / 2.0
	add_child(uaz)
	uaz.fuel.litres = 0.0
	var saved: Variant = ChapterDirector.current.flag(&"car_health", uaz.max_health) if ChapterDirector.current != null else uaz.max_health
	if (saved is float or saved is int) and float(saved) > 0.0:
		uaz.health = clampf(float(saved), 5.0, uaz.max_health)
	_add_wreck_filmable(uaz)
	niva = get_node(^"Niva") as Vehicle
	_add_wreck_filmable(niva)


func _add_wreck_filmable(car: Vehicle) -> void:
	var filmable: Filmable = Filmable.new()
	filmable.name = "WreckFilmable"
	filmable.category = Filmable.Category.WRECK
	filmable.height = 1.5
	filmable.active = false
	car.add_child(filmable)


func _build_officers() -> void:
	_officer("Bekov", "N3_SPK_BEKOV", N3Post.at(-3.6, 2.2))
	_officer("Sadykov", "N3_SPK_SADYKOV", N3Post.at(-6.5, 4.4))


func _officer(node_name: String, speaker: String, at: Vector3) -> void:
	var officer: N3Officer = N3Officer.new()
	officer.name = node_name
	officer.speaker_key = speaker
	officer.position = at
	officer.rotation.y = PI
	add_child(officer)


## The cow starts far in the east fields; the story sends her away for the first 45 s.
func _build_zorka() -> void:
	zorka = Zorka.new()
	zorka.name = "Zorka"
	zorka.position = Vector3(150.0, 0.0, -150.0)
	add_child(zorka)
	var plain: Filmable = Filmable.new()
	plain.name = "FilmableCow"
	plain.category = Filmable.Category.ZORKA
	plain.height = 2.2
	zorka.add_child(plain)
	var strike: Filmable = Filmable.new()
	strike.name = "FilmableAttack"
	strike.category = Filmable.Category.ZORKA_ATTACK
	strike.height = 2.2
	strike.active = false
	zorka.add_child(strike)


func _build_checkpoint() -> void:
	var checkpoint: Checkpoint = Checkpoint.new()
	checkpoint.name = "Checkpoint0"
	checkpoint.checkpoint_id = "cp%d_0" % CHAPTER
	checkpoint.level_index = Chapters.level_index(CHAPTER)
	checkpoint.size = Vector3(8.0, 2.0, 6.0)
	checkpoint.position = Vector3(spawn_point.x, 0.0, spawn_point.z)
	add_child(checkpoint)


## The cow walks on a mesh baked from the solid boxes (0.7 m radius keeps her out of 1 m doors, the garage is wide).
func _bake_navigation() -> void:
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.agent_radius = 0.7
	mesh.agent_height = 1.9
	mesh.cell_size = NAV_CELL
	mesh.cell_height = 0.25
	mesh.agent_max_climb = 0.3
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	mesh.filter_baking_aabb = NAV_BOX
	nav_region = NavigationRegion3D.new()
	nav_region.name = "NavRegion"
	add_child(nav_region)
	_nav_map = nav_region.get_navigation_map()
	NavigationServer3D.map_set_cell_size(_nav_map, NAV_CELL)
	NavigationServer3D.map_set_cell_height(_nav_map, 0.25)
	nav_region.navigation_mesh = mesh
	nav_region.bake_navigation_mesh(false)


func _build_story() -> void:
	narrator = StoryNarrator.new()
	narrator.name = "Narrator"
	add_child(narrator)
	attack = N3Attack.new()
	attack.name = "Attack"
	add_child(attack)
	story = N3Story.new()
	story.name = "Story"
	add_child(story)
	attack.setup(self, zorka, uaz, niva, get_node(^"Bekov") as N3Officer, get_node(^"Sadykov") as N3Officer, narrator)
	story.setup(self, narrator, attack)
