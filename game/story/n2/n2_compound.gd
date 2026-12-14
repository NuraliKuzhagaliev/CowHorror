class_name N2Compound
extends Node
## The farm of chapter 2 as a graybox: the yard of `FarmYard` (fence, sheds, tower, silo, lamps, the monsters' points)
## patched for this story (no cellar pit, a gap in the north fence, a chained gate), the barn with its herd, the
## generator shed with the lug wrench, the burnt Lada with the jack, and the finds of the farm (docs/story/NEW_STORY_SPEC.md
## section 2.1). The farmhouse is `N2House`, the UAZ and its repair `N2Repair`, the field and road `N2Field`.
## Built on every peer in the same order with fixed node names.

const HEIGHT: float = 5.0
const COW_Z: Array[float] = [-2.0, -6.0, -10.0, -14.0, -18.0, -22.0]
const AISLE_COW_Z: Array[float] = [-1.2, -7.0, -9.0, -13.5, -15.5, -18.0, -23.0, -25.0, -27.0, -29.0]
const WALL: Color = Color(0.42, 0.38, 0.33)
const BLOOD: Color = Color(0.32, 0.03, 0.03)

var yard: FarmYard
var gate: VehicleBreakable
var north_planks: WeakBarrier
var cows: Array[HerdCow] = []
var wheel: WorldItem
var petrol_can: WorldItem
var jack: WorldItem
var lug_wrench: WorldItem
var props: Dictionary[StringName, StoryProp] = {}
var lada_hide: HideSpot

var _b: GrayBuilder
var _level: Node3D
var _seen_seed: int = -1


func build(level: Node3D, builder: GrayBuilder) -> void:
	_level = level
	_b = builder
	yard = FarmYard.new()
	yard.name = "Yard"
	level.add_child(yard)
	yard.build(builder)
	_patch_yard()
	_build_barn()
	_build_generator_shed()
	_build_machinery_shed()
	_build_lada()
	_build_gate()
	_place_seeded()


func _process(_delta: float) -> void:
	if SeedService.seed_value != _seen_seed:
		_place_seeded()


## The seed may arrive after the level: the wheel and the petrol move once to their spot, while they still lie untouched.
func _place_seeded() -> void:
	_seen_seed = SeedService.seed_value
	_move_once(wheel, N2Rules.pick_spot(_seen_seed, N2Rules.WHEEL_SPOTS, 1))
	_move_once(petrol_can, N2Rules.pick_spot(_seen_seed, N2Rules.PETROL_SPOTS, 2))


func _move_once(item: WorldItem, to: Vector3) -> void:
	if item != null and item.state == WorldItem.State.IN_WORLD and not item.get_meta(&"moved", false):
		item.global_position = to
		item.home = to
		item.set_meta(&"moved", true)


# ---- the yard patched ---------------------------------------------------------------------------------------

func _patch_yard() -> void:
	# No cellar in this chapter: fill the pit and the chute mouth of the yard floor.
	_b.box(_b.statics, Vector3(20.0, 1.0, 24.0), Vector3(34.0, -0.5, -42.0), Color(0.3, 0.32, 0.26), "PitFill")
	_b.box(_b.statics, Vector3(8.0, 1.0, 2.0), Vector3(20.0, -0.5, -50.0), Color(0.3, 0.32, 0.26), "ChuteFill")
	yard.bell.queue_free()
	yard.car_note.queue_free()
	yard.gate.queue_free()
	# The north fence is one long box: cut the gap the team arrives through and the planks the cow breaks.
	for node: Node in _b.statics.get_children():
		var body: StaticBody3D = node as StaticBody3D
		if body != null and body.position.is_equal_approx(Vector3(0.0, FarmYard.FENCE_HEIGHT / 2.0, FarmLayout.FENCE_Z_NORTH)):
			body.queue_free()
	var gaps: Array[Vector2] = [N2Rules.FENCE_GAP, Vector2(N2Rules.COW_ENTRY.x - 2.0, N2Rules.COW_ENTRY.x + 2.0)]
	_b.wall_x(-60.0, 60.0, FarmLayout.FENCE_Z_NORTH, gaps, 0.0, FarmYard.FENCE_HEIGHT)
	north_planks = _b.weak_barrier("NorthPlanks", Vector3(N2Rules.COW_ENTRY.x, FarmYard.FENCE_HEIGHT / 2.0, FarmLayout.FENCE_Z_NORTH), Vector3(4.0, FarmYard.FENCE_HEIGHT, 0.4), Color(0.4, 0.3, 0.2))
	# A fence has no business being a hiding place for the cow: both yard barriers of chapter 4 stay as plain cover.


func _build_gate() -> void:
	gate = VehicleBreakable.new()
	gate.name = "ChainedGate"
	gate.min_speed = N2Rules.GATE_MIN_SPEED
	gate.position = N2Rules.GATE_AT + Vector3(0.0, FarmYard.FENCE_HEIGHT / 2.0, 0.0)
	_b.add_parts(gate, Vector3(FarmLayout.GATE_WIDTH, FarmYard.FENCE_HEIGHT, 0.4), Color(0.33, 0.33, 0.36))
	_b.decor(gate, Vector3(FarmLayout.GATE_WIDTH * 0.9, 0.12, 0.5), Vector3(0.0, 0.2, 0.0), Color(0.55, 0.55, 0.5), "Chain")
	_level.add_child(gate)


# ---- the barn -----------------------------------------------------------------------------------------------

func _build_barn() -> void:
	_b.wall_height = HEIGHT
	var s: Node3D = _b.statics
	# South end: the far doorway (2.4 m). North end: the front doors stand open (4.2 m).
	_b.wall_x(-14.0, 14.0, 0.0, [Vector2(-1.2, 1.2)] as Array[Vector2])
	_b.wall_x(-14.0, 14.0, -30.0, [Vector2(-2.1, 2.1)] as Array[Vector2])
	_b.wall_z(-30.0, 0.0, -14.0, [] as Array[Vector2])
	_b.wall_z(-30.0, 0.0, 14.0, [Vector2(-9.5, -8.5)] as Array[Vector2])
	_b.door("HatchDoor", Vector3(14.0, 0.0, -8.5), false, 90.0, true)
	# The east wing: milking room, feed kitchen and office behind 1 m doors.
	_b.wall_z(-30.0, 0.0, 6.0, [Vector2(-21.0, -20.0), Vector2(-12.0, -11.0), Vector2(-5.0, -4.0)] as Array[Vector2])
	_b.door("MilkingDoor", Vector3(6.0, 0.0, -20.0), false, 90.0, true)
	_b.door("KitchenDoor", Vector3(6.0, 0.0, -11.0), false, 90.0, true)
	_b.door("OfficeDoor", Vector3(6.0, 0.0, -4.0), false, 90.0, true)
	_b.wall_x(6.0, 14.0, -8.0, [] as Array[Vector2])
	_b.wall_x(6.0, 14.0, -16.0, [] as Array[Vector2])
	# Stall boards of the west side.
	for z: float in [-4.0, -8.0, -12.0, -16.0, -20.0]:
		_b.box(s, Vector3(6.0, 1.2, 0.2), Vector3(-11.0, 0.6, z), Color(0.4, 0.3, 0.2))
	for index: int in COW_Z.size():
		cows.append(_cow("Cow%d" % index, Vector3(-11.0, 0.0, COW_Z[index]), -PI / 2.0))
	for index: int in AISLE_COW_Z.size():
		cows.append(_cow("Cow%d" % (COW_Z.size() + index), Vector3(4.6, 0.0, AISLE_COW_Z[index]), PI / 2.0))
	_build_barn_finds()
	_build_barn_hiding()


func _cow(node_name: String, at: Vector3, yaw: float) -> HerdCow:
	var cow: HerdCow = HerdCow.new()
	cow.name = node_name
	cow.position = at
	cow.rotation.y = yaw
	_level.add_child(cow)
	return cow


func _build_barn_finds() -> void:
	# The bloody stall: a torn shirt and a dark pool (filmable remains).
	_b.decor(_level, Vector3(2.4, 0.03, 1.8), Vector3(-11.0, 0.02, -25.0), BLOOD, "StallBlood")
	props[&"Shirt"] = _prop("ShirtProp", Vector3(-11.0, 0.15, -25.0), Vector3(0.7, 0.3, 0.6), Color(0.55, 0.45, 0.35), "N2_PROMPT_SHIRT", "N2_BARK_STALL")
	# The feed trough with clothes and bones.
	_b.box(_level, Vector3(0.9, 0.7, 4.0), Vector3(-6.4, 0.35, -26.0), Color(0.35, 0.28, 0.2), "Trough")
	_b.decor(_level, Vector3(0.6, 0.14, 1.2), Vector3(-6.4, 0.78, -25.4), Color(0.7, 0.68, 0.6), "Bones")
	_b.decor(_level, Vector3(0.7, 0.12, 0.8), Vector3(-6.4, 0.8, -27.0), Color(0.3, 0.35, 0.5), "TroughClothes")
	props[&"Trough"] = _prop("TroughProp", Vector3(-6.4, 0.45, -24.2), Vector3(0.5, 0.5, 0.5), Color(0.5, 0.4, 0.3), "N2_PROMPT_TROUGH", "")
	# The wheel (heavy, two-person) and the little can of petrol; the seed picks their spot (W1 / W2, P1 / P2).
	wheel = _b.item("UazWheel", N2Items.data("uaz_wheel"), N2Rules.WHEEL_SPOTS[0])
	_b.box(_level, Vector3(1.2, 0.3, 1.2), N2Rules.WHEEL_SPOTS[0] - Vector3(0.0, 0.3, 0.0), Color(0.3, 0.3, 0.3), "WheelPallet1")
	_b.box(_level, Vector3(1.2, 0.3, 1.2), N2Rules.WHEEL_SPOTS[1] - Vector3(0.0, 0.3, 0.0), Color(0.3, 0.3, 0.3), "WheelPallet2")
	petrol_can = _b.item("PetrolCan", N2Items.data("petrol_can_small"), N2Rules.PETROL_SPOTS[0])
	FuelCan.attach(petrol_can, N2Rules.PETROL_LITRES)
	_b.box(_level, Vector3(1.2, 0.8, 0.8), N2Rules.PETROL_SPOTS[0] - Vector3(0.0, 0.5, 0.0), Color(0.4, 0.3, 0.2), "FeedShelf")
	_b.note("FeedNote", Vector3(6.3, 1.4, -14.0), "C4_D7_TITLE", "C4_D7_TEXT")
	# Spare batteries and bottles for the flashlights and the throws (ResourcePlanner, chapter 2).
	var team: int = N2Rules.team_size(get_tree())
	for index: int in ResourcePlanner.batteries(N2Rules.CHAPTER, team):
		_b.item("Battery%d" % index, load("res://game/items/data/battery.tres") as ItemData, Vector3(-3.0 + 0.4 * index, 0.2, -3.5))
	for index: int in ResourcePlanner.bottles(N2Rules.CHAPTER):
		_b.item("Bottle%d" % index, load("res://game/items/data/bottle.tres") as ItemData, Vector3(-12.0 + 0.45 * index, 0.2, -1.0))
	for index: int in ResourcePlanner.firecrackers(N2Rules.CHAPTER, team):
		_b.item("Firecrackers%d" % index, load("res://game/items/data/firecrackers.tres") as ItemData, Vector3(9.0 + 0.4 * index, 0.9, -2.0))
	for index: int in ResourcePlanner.hand_flares(N2Rules.CHAPTER):
		_b.item("HandFlare%d" % index, load("res://game/items/data/hand_flare.tres") as ItemData, Vector3(-3.0, 0.2, -20.0))


func _build_barn_hiding() -> void:
	var straw: HideSpot = _b.hide_spot("StrawBed", Vector3(-12.5, 0.0, -17.0), -PI / 2.0, Vector3(1.0, 0.55, 1.8), 1, 0.35)
	straw.kind = HideSpot.Kind.UNDER_BED
	var locker: HideSpot = _b.hide_spot("OfficeLocker", Vector3(8.0, 0.0, -29.4), 0.0, Vector3(0.9, 1.9, 0.9), 1, 1.55)
	locker.kind = HideSpot.Kind.LOCKER
	var hay: HideSpot = _b.hide_spot("HayHide", Vector3(-4.0, 0.0, -28.0), 0.0, Vector3(1.6, 1.0, 1.4), 2, 0.7)
	hay.kind = HideSpot.Kind.HAY


# ---- sheds and the Lada -------------------------------------------------------------------------------------

func _build_generator_shed() -> void:
	var door: Door = _level.get_node(^"GeneratorShedDoor") as Door
	door.is_locked = false
	var at: Vector3 = FarmLayout.GENERATOR_SHED
	_b.box(_level, Vector3(2.6, 0.9, 0.8), at + Vector3(-1.0, 0.45, -2.4), Color(0.4, 0.3, 0.2), "GeneratorBench")
	lug_wrench = _b.item("LugWrench", N2Items.data("lug_wrench"), at + Vector3(-1.0, 1.0, -2.4))
	_b.box(_level, Vector3(1.4, 1.1, 1.0), at + Vector3(2.0, 0.55, 1.8), Color(0.3, 0.38, 0.3), "DeadGenerator")


func _build_machinery_shed() -> void:
	var at: Vector3 = FarmLayout.MACHINERY_SHED
	# The tractor with the battery, the workbench; the UAZ itself is `N2Repair`'s.
	_b.box(_level, Vector3(4.0, 1.8, 2.0), at + Vector3(-4.2, 0.9, -3.4), Color(0.2, 0.4, 0.22), "Tractor")
	_b.box(_level, Vector3(1.6, 1.6, 1.4), at + Vector3(-5.6, 2.6, -3.4), Color(0.18, 0.34, 0.2), "TractorCab")
	_b.item("TractorBattery", N2Items.car_battery(), at + Vector3(-1.9, 1.5, -3.4))
	var spot: SearchSpot = SearchSpot.build(_level, "TractorBatterySpot", Vector3(0.5, 0.4, 0.5), at + Vector3(-1.9, 1.1, -3.4), Color(0.15, 0.15, 0.15), [&"TractorBattery"])
	spot.prompt_key = "N2_PROMPT_UNBOLT"
	spot.seconds = N2Rules.HOLD_SECONDS[N2Rules.Step.BATTERY]
	spot.noise_radius = 8.0
	_b.box(_level, Vector3(2.6, 0.9, 0.8), at + Vector3(-4.0, 0.45, 3.8), Color(0.4, 0.3, 0.2), "ShedBench")
	_b.decor(_level, Vector3(0.5, 0.2, 0.4), at + Vector3(-4.0, 1.0, 3.8), Color(0.5, 0.5, 0.55), "Vise")
	_b.hide_spot("ShedCrates", at + Vector3(-3.0, 0.0, 4.2), 0.0, Vector3(1.0, 1.0, 0.8), 1, 0.6).kind = HideSpot.Kind.OTHER


func _build_lada() -> void:
	# The burnt Lada at the shell slot of the police car: scorched, with the jack in the trunk.
	var car: Node3D = _level.get_node(^"PoliceCar") as Node3D
	for body: Node in car.get_children():
		var mesh: MeshInstance3D = body.get_node_or_null(^"Mesh") as MeshInstance3D
		if mesh != null:
			mesh.material_override = GrayBuilder.material(Color(0.1, 0.09, 0.08))
	jack = _b.item("Jack", N2Items.data("jack"), FarmLayout.POLICE_CAR + Vector3(-2.4, 0.9, 0.0))
	SearchSpot.build(_level, "LadaTrunk", Vector3(0.3, 0.5, 1.2), FarmLayout.POLICE_CAR + Vector3(-2.35, 0.9, 0.0), Color(0.12, 0.1, 0.1), [&"Jack"])
	lada_hide = _b.hide_spot("LadaHide", FarmLayout.POLICE_CAR + Vector3(0.0, 0.0, 2.1), 0.0, Vector3(2.6, 0.7, 0.9), 1, 0.35)
	lada_hide.kind = HideSpot.Kind.UNDER_BED


func _prop(node_name: String, at: Vector3, size: Vector3, colour: Color, prompt: String, bark: String) -> StoryProp:
	var prop: StoryProp = StoryProp.new()
	prop.name = node_name
	prop.position = at
	prop.prompt_key = prompt
	prop.bark_id = bark
	Graybox.add_parts(prop, size, colour)
	var film: Filmable = Filmable.new()
	film.name = "Filmable"
	film.category = Filmable.Category.REMAINS
	film.height = size.y
	prop.add_child(film)
	_level.add_child(prop)
	return prop
