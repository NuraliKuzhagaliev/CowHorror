class_name FarmBarn
extends Node
## Part 4A: the barn of the farm (docs/chapters/ch4_mechanics.md section 0), built from the barn_east
## slice: the west half has the stalls and the hayloft, the east wing is the office with the fuse cabinet
## (south), the feed kitchen with the hatch (middle) and the milking room with the fuse niche (north).

const FUSE_RED: ItemData = preload("res://game/ch4/data/fuse_red.tres")
const FUSE_BLUE: ItemData = preload("res://game/ch4/data/fuse_blue.tres")
const FUSE_YELLOW: ItemData = preload("res://game/ch4/data/fuse_yellow.tres")
const LADDER: ItemData = preload("res://game/items/data/ladder.tres")
const COW_NAMES: Array[String] = ["Malinka", "Zvezda", "Romashka", "Buryonka", "Dymka", "Pestraya"]
const COW_Z: Array[float] = [-2.0, -6.0, -10.0, -14.0, -18.0, -22.0]
## The ten other cows stand along the east side of the aisle, clear of the three wing doors.
const AISLE_COW_Z: Array[float] = [-1.2, -7.0, -9.0, -13.5, -15.5, -18.0, -23.0, -25.0, -27.0, -29.0]
const FUSE_B_SPOTS: Array[Vector3] = [Vector3(-12.0, 2.8, -28.0), Vector3(-9.0, 2.8, -25.0), Vector3(-12.0, 2.8, -22.5)]
const LOFT_TOP: float = 2.6
const HEIGHT: float = 5.0
const TANK_PUZZLE: StringName = &"farm_tank"

var cows: Array[HerdCow] = []
var tank_lock: CodeLock
var board: NoteSheet
var fuse_a: WorldItem
var fuse_b: WorldItem
var ladder_spot: ItemSocket
var ramp: StaticBody3D
var sockets: Array[ColourSocket] = []
var labels: Array[MeshInstance3D] = []
var lamps: Array[OmniLight3D] = []
var hatch: Door
## The planks over the barn's front doors: a weak barrier (chapter 4), nothing a player needs.
var north_planks: WeakBarrier
var grinder: Node3D

var _b: GrayBuilder
var _seen_seed: int = -1
var _blade: MeshInstance3D
var _grinding: bool = false


func build(builder: GrayBuilder, progress: Ch4Progress) -> void:
	_b = builder
	_build_walls()
	_build_loft()
	_build_ramp()
	_build_west()
	_build_milking_room()
	_build_kitchen()
	_build_office()
	_build_cows()
	_build_lamps()
	progress.watch(fuse_a, &"fuse_a")
	progress.watch(fuse_b, &"fuse_b")
	_refresh_seeded()


func _process(delta: float) -> void:
	if SeedService.seed_value != _seen_seed:
		_refresh_seeded()
	if _grinding and _blade != null:
		_blade.rotate_y(delta * 14.0)


## Lamps, grinder and conveyor follow the power.
func apply_flag(flag: StringName, value: bool) -> void:
	if flag != &"power":
		return
	for lamp: OmniLight3D in lamps:
		lamp.visible = value
	_grinding = value


# ---- walls and loft -----------------------------------------------------------------------

func _build_walls() -> void:
	var s: Node3D = _b.statics
	_b.wall_height = HEIGHT
	# South end: the far-end doorway, 2.4 m wide. North end: the front doors, shut for good since chapter 3.
	_b.wall_x(-14.0, 14.0, 0.0, [Vector2(-1.2, 1.2)] as Array[Vector2])
	_b.wall_x(-14.0, 14.0, -30.0, [Vector2(-2.1, 2.1)] as Array[Vector2])
	north_planks = _b.weak_barrier("BarnNorthPlanks", Vector3(0.0, HEIGHT / 2.0, -30.0), Vector3(4.2, HEIGHT, 0.3), Color(0.3, 0.2, 0.12))
	_b.wall_z(-30.0, 0.0, -14.0, [] as Array[Vector2])
	# The hatch of the feed kitchen in the east wall.
	_b.wall_z(-30.0, 0.0, 14.0, [Vector2(-9.5, -8.5)] as Array[Vector2])
	hatch = _b.door("HatchDoor", Vector3(14.0, 0.0, -8.5), false, 90.0, true)
	# The east wing: three rooms with 1 m doors (hinges at the far end of each gap).
	_b.wall_z(-30.0, 0.0, 6.0, [Vector2(-21.0, -20.0), Vector2(-12.0, -11.0), Vector2(-5.0, -4.0)] as Array[Vector2])
	_b.door("MilkingDoor", Vector3(6.0, 0.0, -20.0), false, 90.0, true)
	_b.door("KitchenDoor", Vector3(6.0, 0.0, -11.0), false, 90.0, true)
	_b.door("OfficeDoor", Vector3(6.0, 0.0, -4.0), false, 90.0, true)
	_b.wall_x(6.0, 14.0, -8.0, [] as Array[Vector2])
	_b.wall_x(6.0, 14.0, -16.0, [] as Array[Vector2])
	# The fuse niche in the milking room: a recess closed by a locked door.
	_b.wall_x(12.5, 14.0, -27.0, [] as Array[Vector2])
	_b.wall_x(12.5, 14.0, -28.0, [] as Array[Vector2])


func _build_loft() -> void:
	var s: Node3D = _b.statics
	for z: float in [-4.0, -8.0, -12.0, -16.0, -20.0]:
		_b.box(s, Vector3(6.0, 1.2, 0.2), Vector3(-11.0, 0.6, z), Color(0.4, 0.3, 0.2))
	# The loft deck is a ledge for the boost route; the hay bale beside it is a step.
	var deck: Climbable = Climbable.new()
	deck.name = "LoftDeck"
	deck.collision_layer = 1
	deck.position = Vector3(-10.0, LOFT_TOP - 0.15, -25.25)
	_b.add_parts(deck, Vector3(8.0, 0.3, 9.5), Color(0.5, 0.4, 0.25))
	_b.make_interactable(deck, "PROMPT_CLIMB")
	s.add_child(deck)
	var bale: Climbable = Climbable.new()
	bale.name = "HayBale"
	bale.collision_layer = 1
	bale.position = Vector3(-4.6, 0.6, -27.5)
	_b.add_parts(bale, Vector3(1.6, 1.2, 1.6), Color(0.62, 0.52, 0.28))
	_b.make_interactable(bale, "PROMPT_CLIMB")
	s.add_child(bale)
	var boost: BoostSpot = BoostSpot.new()
	boost.name = "LoftBoost"
	boost.collision_layer = 1
	boost.position = Vector3(-5.2, 0.3, -29.3)
	_b.add_parts(boost, Vector3(0.6, 0.6, 0.6), Color(0.3, 0.55, 0.3))
	_b.make_interactable(boost, "PROMPT_GIVE_BOOST")
	s.add_child(boost)
	deck.boost = boost
	_b.box(s, Vector3(8.0, 0.9, 0.2), Vector3(-10.0, LOFT_TOP + 0.45, -29.7), Color(0.5, 0.4, 0.25))
	for z: float in [-30.0, -20.5]:
		_b.box(s, Vector3(0.3, LOFT_TOP, 0.3), Vector3(-6.2, LOFT_TOP / 2.0, z + 0.2), Color(0.35, 0.27, 0.18))


## The ladder against the loft is a ramp that appears when it is placed, after the navigation meshes
## are baked: she cannot climb it (docs/GDD.md section 9.2).
func _build_ramp() -> void:
	ramp = StaticBody3D.new()
	ramp.name = "LadderRamp"
	ramp.collision_layer = 0
	ramp.visible = false
	var length: float = Vector2(3.5, LOFT_TOP).length()
	_b.add_parts(ramp, Vector3(length, 0.15, 1.2), Color(0.45, 0.32, 0.18))
	ramp.position = Vector3(-4.25, LOFT_TOP / 2.0, -25.0)
	ramp.rotation.z = -atan2(LOFT_TOP, 3.5)
	_b.root.add_child(ramp)


# ---- things to use ------------------------------------------------------------------------

func _build_west() -> void:
	_b.item("Ladder", LADDER, Vector3(-4.0, 0.3, -12.0))
	ladder_spot = ItemSocket.new()
	ladder_spot.name = "LadderSpot"
	ladder_spot.accepts = LADDER
	ladder_spot.needed = 1
	ladder_spot.prompt_key = "PROMPT_PLACE_LADDER"
	ladder_spot.missing_key = "MSG_NEED_LADDER"
	ladder_spot.position = Vector3(-2.4, 0.5, -26.2)
	_b.add_parts(ladder_spot, Vector3(0.3, 1.0, 0.3), Color(0.6, 0.45, 0.2))
	_b.root.add_child(ladder_spot)
	ladder_spot.placed_changed.connect(_on_ladder_changed)
	fuse_b = _b.item("FuseB", FUSE_BLUE, FUSE_B_SPOTS[0])
	_b.hide_spot("LoftHay", Vector3(-11.0, LOFT_TOP, -29.0), 0.0, Vector3(1.6, 0.9, 1.4), 2, 0.7)
	_b.hide_spot("StrawBed", Vector3(-12.5, 0.0, -17.0), -PI / 2.0, Vector3(1.0, 0.55, 1.8), 1, 0.35)
	for i: int in 2:
		_b.item("Bottle%d" % (i + 1), load("res://game/items/data/bottle.tres") as ItemData, Vector3(-3.0 + i * 0.5, 0.2, -3.0))


func _build_milking_room() -> void:
	var niche_door: Door = _b.door("NicheDoor", Vector3(12.5, 0.0, -27.0), true)
	tank_lock = CodeLock.new()
	tank_lock.name = "TankLock"
	tank_lock.puzzle_id = TANK_PUZZLE
	tank_lock.digits = 3
	tank_lock.door = niche_door
	tank_lock.hint_keys = PackedStringArray(["HINT_BARN_1", "HINT_BARN_2", "HINT_BARN_3"])
	tank_lock.position = Vector3(12.3, 1.3, -25.6)
	_b.add_parts(tank_lock, Vector3(0.4, 0.6, 0.2), Color(0.2, 0.5, 0.6))
	_b.make_interactable(tank_lock)
	_b.root.add_child(tank_lock)
	board = _b.note("MilkBoard", Vector3(6.3, 1.4, -24.0), "DOC_MILK_TITLE", "DOC_MILK_TEXT")
	fuse_a = _b.item("FuseA", FUSE_RED, Vector3(13.0, 0.3, -27.5))
	_b.item("Stethoscope", load("res://game/items/data/stethoscope.tres") as ItemData, Vector3(13.0, 0.3, -18.0))
	_b.decor(_b.root, Vector3(0.1, 0.5, 0.1), Vector3(13.4, 1.2, -18.0), Color(0.3, 0.3, 0.3), "MilkingHook")
	_b.hide_spot("OfficeLocker", Vector3(8.0, 0.0, -29.4), 0.0, Vector3(0.9, 1.9, 0.9), 1, 1.55)
	_b.decor(_b.root, Vector3(2.4, 1.0, 1.0), Vector3(10.0, 0.5, -22.0), Color(0.6, 0.62, 0.65), "MilkTank")


func _build_kitchen() -> void:
	grinder = StaticBody3D.new()
	grinder.name = "Grinder"
	grinder.position = Vector3(12.2, 0.8, -12.5)
	_b.add_parts(grinder, Vector3(1.6, 1.6, 1.6), Color(0.45, 0.47, 0.5))
	_b.make_interactable(grinder, "C4_PROMPT_EXAMINE").interacted.connect(_on_grinder_examined)
	_b.root.add_child(grinder)
	_b.decor(grinder, Vector3(1.2, 0.1, 1.2), Vector3(0.0, 0.82, 0.0), Color(0.45, 0.04, 0.04), "Blood")
	_blade = _b.decor(grinder, Vector3(1.0, 0.1, 0.12), Vector3(0.0, 0.9, 0.0), Color(0.7, 0.7, 0.72), "Blade")
	var belt: StaticBody3D = _b.box(_b.root, Vector3(5.0, 0.7, 1.0), Vector3(9.0, 0.35, -9.2), Color(0.2, 0.2, 0.22), "Conveyor")
	belt.collision_layer = 1
	_b.note("FeedNote", Vector3(6.3, 1.4, -14.0), "C4_D7_TITLE", "C4_D7_TEXT")


func _build_office() -> void:
	var cabinet: StaticBody3D = _b.box(_b.root, Vector3(0.5, 2.8, 2.4), FarmLayout.FUSE_BOX, Color(0.32, 0.36, 0.34), "FuseBox")
	_b.note("FuseNote", Vector3(11.62, 2.4, -2.0), "C4_D1_TITLE", "C4_D1_TEXT", "C4_OBJ_FUSES", "C4_BARK_FUSES")
	_b.note("ClippingNote", Vector3(6.3, 1.5, -1.5), "C4_D11_TITLE", "C4_D11_TEXT")
	for i: int in 3:
		var slot: ColourSocket = ColourSocket.new()
		slot.name = "Slot%d" % i
		slot.needed = 1
		slot.prompt_key = "PROMPT_INSERT_FUSE"
		slot.missing_key = "MSG_NEED_FUSE"
		slot.position = Vector3(11.6, 1.2, -3.0 + i)
		_b.add_parts(slot, Vector3(0.2, 0.45, 0.45), Color(0.15, 0.15, 0.15))
		_b.root.add_child(slot)
		sockets.append(slot)
		var plate: MeshInstance3D = _b.decor(cabinet, Vector3(0.05, 0.3, 0.6), Vector3(-0.28, 0.6, -1.0 + i), Color.WHITE, "Label%d" % i)
		labels.append(plate)
	var shelf: Vector3 = Vector3(13.2, 1.0, -6.5)
	_b.decor(_b.root, Vector3(1.2, 0.1, 0.5), shelf + Vector3(0.0, -0.1, 0.0), Color(0.4, 0.3, 0.2), "OfficeShelf")


func _build_cows() -> void:
	for i: int in 6:
		cows.append(_cow("Cow%d" % i, Vector3(-11.0, 0.0, COW_Z[i]), -PI / 2.0))
	for i: int in AISLE_COW_Z.size():
		cows.append(_cow("Cow%d" % (6 + i), Vector3(4.6, 0.0, AISLE_COW_Z[i]), PI / 2.0))


func _cow(node_name: String, at: Vector3, yaw: float) -> HerdCow:
	var cow: HerdCow = HerdCow.new()
	cow.name = node_name
	cow.position = at
	cow.rotation.y = yaw
	_b.root.add_child(cow)
	return cow


func _build_lamps() -> void:
	for at: Vector3 in [Vector3(0.0, 3.5, -4.0), Vector3(0.0, 3.5, -14.0), Vector3(0.0, 3.5, -24.0), Vector3(10.0, 3.0, -4.0), Vector3(10.0, 3.0, -12.0), Vector3(10.0, 3.0, -23.0)]:
		lamps.append(_b.light(at, Color(1.0, 0.85, 0.6), 1.6, 9.0, false))
	# The lit barn after power-on: everybody inside is seen from far off (the cow's 20 m, not 10 m).
	_b.lit_area("BarnLit", Vector3(0.0, 2.5, -15.0), Vector3(28.0, 5.0, 30.0), lamps)


# ---- the rules ----------------------------------------------------------------------------

## Ear tags, the milk board, the loft fuse and the cabinet labels all follow the seed, which may arrive after the level.
func _refresh_seeded() -> void:
	_seen_seed = SeedService.seed_value
	var tags: Array[int] = Ch4Rules.ear_tags(_seen_seed)
	for i: int in 6:
		cows[i].ear_tag = tags[i]
	var chosen: Array[int] = Ch4Rules.chosen_cows(_seen_seed)
	board.extra_codes = {"a": COW_NAMES[chosen[0]], "b": COW_NAMES[chosen[1]], "c": COW_NAMES[chosen[2]]}
	if fuse_b.state == WorldItem.State.IN_WORLD and not fuse_b.get_meta(&"moved", false):
		fuse_b.global_position = FUSE_B_SPOTS[Ch4Rules.fuse_b_spot(_seen_seed, FUSE_B_SPOTS.size())]
		fuse_b.set_meta(&"moved", true)
	var order: Array[StringName] = Ch4Rules.label_order(_seen_seed)
	for i: int in 3:
		sockets[i].colour = order[i]
		sockets[i].accepts = fuse_for(order[i])
		var wrong: Array[ItemData] = []
		for other: StringName in Ch4Rules.FUSE_COLOURS:
			if other != order[i]:
				wrong.append(fuse_for(other))
		sockets[i].wrong_kinds = wrong
		(labels[i].material_override as StandardMaterial3D).albedo_color = colour_of(order[i])


static func fuse_for(colour: StringName) -> ItemData:
	match colour:
		&"red":
			return FUSE_RED
		&"blue":
			return FUSE_BLUE
	return FUSE_YELLOW


static func colour_of(colour: StringName) -> Color:
	match colour:
		&"red":
			return Color(0.85, 0.15, 0.12)
		&"blue":
			return Color(0.15, 0.3, 0.9)
	return Color(0.95, 0.8, 0.1)


func _on_ladder_changed(count: int) -> void:
	ramp.collision_layer = 1 if count >= 1 else 0
	ramp.visible = count >= 1


func _on_grinder_examined(player: Player) -> void:
	if multiplayer.is_server():
		var director: Node = get_tree().get_first_node_in_group(&"dialogue")
		if director != null:
			director.call(&"bark", "C4_BARK_GORE", player)
