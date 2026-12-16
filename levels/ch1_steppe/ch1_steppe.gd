extends Node3D
## Chapter 1 "The Disappearance" as a raw graybox (docs/chapters/ch1_mechanics.md): a steppe road to
## the windbreak camp, the tree line, a well, the kurgan, a far ridge, a second road to the lights of
## Sukhodol. This script only builds the world; Ch1Story runs the beats. Z grows to the south, so the
## roads run to -z (and the second one to +x).

const BRANCH: ItemData = preload("res://game/ch1/data/branch.tres")
const MATCHES: ItemData = preload("res://game/items/data/matches.tres")
const WHISTLE: ItemData = preload("res://game/items/data/whistle.tres")
const COW_MODEL: PackedScene = preload("res://assets/models/creatures/herd_cow_0.glb")
const GRASS: Color = Color(0.2, 0.22, 0.14)
const ROAD: Color = Color(0.3, 0.27, 0.22)
const WOOD: Color = Color(0.3, 0.2, 0.12)
const CONCRETE: Color = Color(0.5, 0.5, 0.48)
## Sunset turns into night over this many seconds of play (cosmetic, each peer on its own clock).
const DUSK_SECONDS: float = 200.0

## Under the bridge of the riverside stretch; the bike path leads from here to the steppe road.
var spawn_point: Vector3 = RiversideKit.SPAWN + Vector3(0.0, 0.4, 0.0)
var story: Ch1Story
var narrator: StoryNarrator

var _sky: ProceduralSkyMaterial
var _environment: Environment
var _sun: DirectionalLight3D
var _clock: float = 0.0


func _ready() -> void:
	# Every peer needs the node that plays the story scenes (only the host starts them).
	CutscenePlayer.ensure(self)
	RiversideKit.place(self)
	_build_ground()
	_build_roads()
	_build_camp()
	_build_trees()
	_build_kurgan_and_ridge()
	_build_town()
	_build_bikes()
	_build_arman()
	_build_things()
	_build_zones()
	_build_atmosphere()
	_build_checkpoint()
	StartKit.place(self, spawn_point + Vector3(2.0, 0.0, 0.0), 1)
	_build_story()
	MapBounds.add_to(self, preload("res://levels/ch1_steppe/bounds.tres"))


func _process(delta: float) -> void:
	_clock += delta
	_follow_dusk(clampf(_clock / DUSK_SECONDS, 0.0, 1.0))


# ---- the world ----------------------------------------------------------------------------

func _build_ground() -> void:
	# The steppe starts where the riverside stretch ends (z = 0), so the river is not covered.
	Graybox.box(self, Vector3(2400.0, 1.0, 1654.0), Vector3(500.0, -0.5, -823.0), GRASS)


func _build_roads() -> void:
	var points: PackedVector3Array = Ch1Rules.ROAD_1
	for index: int in range(1, points.size()):
		Graybox.strip(self, Vector2(points[index - 1].x, points[index - 1].z), Vector2(points[index].x, points[index].z), 10.0, ROAD)
	Graybox.strip(self, Vector2(0.0, 0.0), Vector2(0.0, -9.0), 10.0, ROAD)
	var end: Vector3 = Ch1Rules.ROAD_2_START + Vector3(Ch1Rules.ROAD_2_LENGTH, 0.0, 0.0)
	Graybox.strip(self, Vector2(Ch1Rules.ROAD_2_START.x, Ch1Rules.ROAD_2_START.z), Vector2(end.x, end.z), 10.0, ROAD)
	# Posts at the edge of the road give the eye something to count while riding.
	for index: int in 28:
		var along: float = 50.0 * (index + 1)
		for side: float in [-6.0, 6.0]:
			var at: Vector3 = PathWalker.point_at(points, along)
			Graybox.visual(self, Vector3(0.2, 1.2, 0.2), at + Vector3(side, 0.6, 0.0), WOOD)
	for index: int in 24:
		var x: float = Ch1Rules.ROAD_2_START.x + 50.0 * (index + 1)
		for side: float in [-6.0, 6.0]:
			Graybox.visual(self, Vector3(0.2, 1.2, 0.2), Vector3(x, 0.6, Ch1Rules.ROAD_2_START.z + side), WOOD)


func _build_camp() -> void:
	Graybox.visual(self, Vector3(2.4, 0.03, 1.8), Ch1Rules.BLANKET + Vector3(0.0, 0.02, 0.0), Color(0.55, 0.2, 0.18))
	var backpack: StaticBody3D = Graybox.box(self, Vector3(0.45, 0.55, 0.28), Ch1Rules.BACKPACK + Vector3(0.0, 0.28, 0.0), Color(0.2, 0.3, 0.2))
	backpack.name = "Backpack"
	# The dry pond, a shallow dark pan.
	Graybox.visual(self, Vector3(26.0, 0.04, 14.0), Vector3(32.0, 0.02, -1445.0), Color(0.16, 0.14, 0.1))
	_build_well()


func _build_well() -> void:
	var at: Vector3 = Ch1Rules.WELL
	for wall: Array in [
		[Vector3(2.0, 0.9, 0.4), Vector3(0.0, 0.45, -0.8)], [Vector3(2.0, 0.9, 0.4), Vector3(0.0, 0.45, 0.8)],
		[Vector3(0.4, 0.9, 1.2), Vector3(-0.8, 0.45, 0.0)], [Vector3(0.4, 0.9, 1.2), Vector3(0.8, 0.45, 0.0)],
	]:
		Graybox.box(self, wall[0] as Vector3, at + (wall[1] as Vector3), CONCRETE)
	Graybox.box(self, Vector3(0.3, 0.18, 0.22), at + Vector3(0.95, 1.0, 0.45), Color(0.4, 0.4, 0.38))


func _build_trees() -> void:
	var x: float = -47.0
	while x <= 47.0:
		if not _in_gap(x):
			var trunk: StaticBody3D = Graybox.box(self, Vector3(0.6, 8.0, 0.6), Vector3(x, 4.0, Ch1Rules.TREE_LINE_Z), Color(0.25, 0.2, 0.14))
			Graybox.visual(trunk, Vector3(3.2, 3.2, 3.2), Vector3(0.0, 5.0, 0.0), Color(0.1, 0.17, 0.09))
		x += 3.5


func _in_gap(x: float) -> bool:
	for gap: Vector2 in Ch1Rules.TREE_GAPS:
		if x > gap.x - 1.0 and x < gap.y + 1.0:
			return true
	return false


func _build_kurgan_and_ridge() -> void:
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = Ch1Rules.KURGAN_TOP_RADIUS
	cone.bottom_radius = 45.0
	cone.height = Ch1Rules.KURGAN_HEIGHT
	cone.radial_segments = 20
	cone.rings = 1
	var mound: StaticBody3D = StaticBody3D.new()
	mound.name = "Kurgan"
	mound.collision_layer = 1
	mound.position = Ch1Rules.KURGAN + Vector3(0.0, Ch1Rules.KURGAN_HEIGHT / 2.0, 0.0)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = cone.create_trimesh_shape()
	mound.add_child(shape)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = cone
	mesh.material_override = Graybox.material(Color(0.24, 0.22, 0.14))
	mound.add_child(mesh)
	add_child(mound)
	# The far ridge and the silhouette that stands on it for a moment.
	Graybox.box(self, Vector3(160.0, 10.0, 30.0), Vector3(Ch1Rules.RIDGE_COW.x, 5.0, Ch1Rules.RIDGE_COW.z - 15.0), Color(0.14, 0.13, 0.1))
	var cow: Node3D = Node3D.new()
	cow.name = "RidgeCow"
	cow.visible = false
	cow.position = Ch1Rules.RIDGE_COW
	cow.rotation.y = -PI / 2.0
	var model: Node3D = COW_MODEL.instantiate() as Node3D
	model.scale = Vector3.ONE * 3.5
	var black: StandardMaterial3D = StandardMaterial3D.new()
	black.albedo_color = Color.BLACK
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = black
	cow.add_child(model)
	add_child(cow)


## The lights of Sukhodol at the end of the second road: dark houses, a few lit windows, the police post.
func _build_town() -> void:
	var road_z: float = Ch1Rules.ROAD_2_START.z
	for index: int in 10:
		var x: float = 1150.0 + index * 6.5
		var side: float = -1.0 if index % 2 == 0 else 1.0
		var at: Vector3 = Vector3(x, 2.0, road_z + side * (18.0 + (index % 3) * 4.0))
		Graybox.box(self, Vector3(8.0, 4.0, 7.0), at, Color(0.25 + 0.02 * (index % 3), 0.22, 0.2))
		if index % 3 == 0:
			Graybox.visual(self, Vector3(1.2, 1.0, 0.1), at + Vector3(0.0, 0.3, -side * 3.55), Color(1.0, 0.8, 0.45), true)
			var lamp: OmniLight3D = OmniLight3D.new()
			lamp.position = at + Vector3(0.0, 0.5, -side * 5.0)
			lamp.omni_range = 14.0
			lamp.light_color = Color(1.0, 0.8, 0.5)
			add_child(lamp)
	var post: Vector3 = Vector3(1222.0, 0.0, road_z)
	Graybox.box(self, Vector3(14.0, 4.0, 12.0), post + Vector3(0.0, 2.0, 0.0), Color(0.85, 0.85, 0.82))
	Graybox.visual(self, Vector3(14.1, 0.6, 12.1), post + Vector3(0.0, 1.6, 0.0), Color(0.15, 0.3, 0.6))
	Graybox.visual(self, Vector3(1.6, 1.4, 0.1), post + Vector3(-7.1, 2.4, 0.0), Color(1.0, 0.95, 0.7), true).rotation.y = PI / 2.0
	var glow: OmniLight3D = OmniLight3D.new()
	glow.position = post + Vector3(-12.0, 4.0, 0.0)
	glow.omni_range = 45.0
	glow.light_energy = 2.5
	glow.light_color = Color(1.0, 0.92, 0.7)
	add_child(glow)


func _build_bikes() -> void:
	for index: int in 4:
		var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		bike.name = "Bike%d" % index
		# Single file on the 3 m path, a few metres ahead of the spawn, nose along the path.
		bike.position = Vector3(-20.9 - 0.2 * index, 0.1, spawn_point.z - 2.0 - 1.5 * index)
		bike.rotation.y = RiversideKit.SPAWN_YAW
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
	mover.position = Ch1Rules.arman_route()[0]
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
	var parked: Node3D = PsxMaterial.spawn(Vehicle.BIKE_MODEL)
	parked.name = "ParkedBike"
	parked.visible = false
	parked.position = Vector3(-8.0, 0.35, -1440.0)
	parked.rotation = Vector3(0.0, 0.6, deg_to_rad(80.0))
	add_child(parked)


func _build_things() -> void:
	var spots: Array[int] = Ch1Rules.branch_spots(SeedService.seed_value)
	for index: int in spots.size():
		Graybox.item(self, "Branch%d" % index, BRANCH, Ch1Rules.BRANCH_SPOTS[spots[index]] + Vector3(0.0, 0.1, 0.0))
	Graybox.item(self, "Matches", MATCHES, Ch1Rules.BACKPACK + Vector3(0.6, 0.15, 0.5))
	Graybox.item(self, "Whistle", WHISTLE, Ch1Rules.WELL + Vector3(0.95, 1.15, 0.2))
	var fire: CampFire = CampFire.new()
	fire.name = "Fire"
	fire.branch = BRANCH
	fire.matches = MATCHES
	fire.position = Ch1Rules.FIRE_PIT
	add_child(fire)
	_note("TripPlan", "C1_DOC_PLAN_TITLE", "C1_DOC_PLAN_TEXT", Ch1Rules.BACKPACK + Vector3(0.1, 0.05, -0.55))
	_build_find_props()


func _build_find_props() -> void:
	var spot: Vector3 = Ch1Rules.FIND_SPOT
	var torch: StoryProp = _prop("PropFlashlight", Vector3(0.28, 0.07, 0.08), spot + Vector3(-1.0, 0.04, 0.6), Color(0.15, 0.15, 0.15), "C1_PROMPT_INSPECT")
	torch.bark_id = "C1_BARK_FIND_ARMAN_ITEM"
	var light: SpotLight3D = SpotLight3D.new()
	light.name = "Light"
	light.position = Vector3(0.0, 0.1, -0.15)
	light.spot_range = 12.0
	light.spot_angle = 25.0
	light.light_energy = 2.0
	light.visible = false
	torch.add_child(light)
	var cap: StoryProp = _prop("PropCap", Vector3(0.32, 0.12, 0.32), Vector3(-14.5, 1.55, Ch1Rules.TREE_LINE_Z + 1.4), Color(0.1, 0.25, 0.5), "C1_PROMPT_INSPECT")
	cap.bark_id = "C1_BARK_FIND_ARMAN_ITEM"
	Graybox.visual(cap, Vector3(0.1, 1.6, 0.1), Vector3(0.0, -0.8, 0.0), Color(0.25, 0.2, 0.14))
	var shoes: StoryProp = _prop("PropSneakers", Vector3(0.4, 0.12, 0.32), spot + Vector3(1.2, 0.06, 0.4), Color(0.85, 0.85, 0.85), "C1_PROMPT_INSPECT")
	shoes.bark_id = "C1_BARK_FIND_ARMAN_ITEM"
	var well: StoryProp = _prop("PropWell", Vector3(1.2, 0.1, 1.2), Ch1Rules.WELL + Vector3(0.0, 0.9, 0.0), Color(0.12, 0.09, 0.06), "C1_PROMPT_LOOK_DOWN")
	well.cooldown = 8.0
	well.bark_id = "C1_BARK_WELL"


func _prop(node_name: String, size: Vector3, at: Vector3, colour: Color, prompt: String) -> StoryProp:
	var prop: StoryProp = StoryProp.new()
	prop.name = node_name
	prop.prompt_key = prompt
	prop.position = at
	prop.collision_layer = 1
	Graybox.add_parts(prop, size, colour)
	add_child(prop)
	return prop


func _note(node_name: String, title_key: String, text_key: String, at: Vector3) -> NoteSheet:
	var sheet: NoteSheet = NoteSheet.new()
	sheet.name = node_name
	sheet.title_key = title_key
	sheet.text_key = text_key
	sheet.position = at
	Graybox.add_parts(sheet, Vector3(0.3, 0.03, 0.4), Color(0.9, 0.88, 0.75))
	Graybox.add_interactable(sheet, "PROMPT_READ")
	add_child(sheet)
	return sheet


func _build_zones() -> void:
	Graybox.zone(self, "TreeLineZone", Vector3(100.0, 6.0, 30.0), Vector3(0.0, 3.0, Ch1Rules.TREE_LINE_Z - 2.0))
	Graybox.zone(self, "EndZone", Vector3(14.0, 4.0, 30.0), Vector3(Ch1Rules.END_ZONE_X + 6.0, 2.0, Ch1Rules.ROAD_2_START.z))


func _build_checkpoint() -> void:
	var checkpoint: Checkpoint = Checkpoint.new()
	checkpoint.name = "Checkpoint0"
	checkpoint.checkpoint_id = "cp1_0"
	checkpoint.level_index = Chapters.level_index(1)
	checkpoint.size = Vector3(8.0, 2.0, 6.0)
	checkpoint.position = Vector3(spawn_point.x, 0.0, spawn_point.z)
	add_child(checkpoint)


func _build_story() -> void:
	narrator = StoryNarrator.new()
	narrator.name = "Narrator"
	add_child(narrator)
	var phone: PhoneService = PhoneService.new()
	phone.name = "Phone"
	add_child(phone)
	story = Ch1Story.new()
	story.name = "Story"
	add_child(story)
	story.setup(self, narrator)


# ---- light and sky ------------------------------------------------------------------------

func _build_atmosphere() -> void:
	var parts: Dictionary = TimeOfDay.build_dusk(self)
	_sky = parts["sky"]
	_environment = parts["environment"]
	_sun = parts["sun"]


## 0 is the sunset of the first minute, 1 the full night.
func _follow_dusk(night: float) -> void:
	TimeOfDay.apply_dusk(_sky, _environment, _sun, night)
