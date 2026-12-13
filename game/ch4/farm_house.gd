class_name FarmHouse
extends Node
## Part 4B: the farmhouse above the ground (docs/chapters/ch4_mechanics.md section 0.1): kitchen with
## the cellar door, living room with the CRT TV, bedroom, back hall with the window and the back door,
## and Kremen's office with the date-locked desk closet. The cellar below is FarmCellar.

const CRATE: ItemData = preload("res://game/ch4/data/crate.tres")
const SHED_KEY: ItemData = preload("res://game/items/data/shed_key.tres")
const FUSE_YELLOW: ItemData = preload("res://game/ch4/data/fuse_yellow.tres")
const HEIGHT: float = 4.0
const SILL_HEIGHT: float = 1.9
const WINDOW_X: float = 34.0
const STAIR_HOLE: Rect2 = Rect2(27.4, -42.0, 1.2, 6.0)

var window_sill: Climbable
var crate_spot: ItemSocket
var crate_step: StaticBody3D
var back_door: Door
var back_bolt: Ch4KeyLock
var cellar_door: Door
var desk_lock: DateLock
var closet_door: Door
var shed_key: WorldItem
var fuse_c: WorldItem
var tv: MeshInstance3D
var tv_light: OmniLight3D
var calendar: NoteSheet
var photo: NoteSheet
var ruling_note: NoteSheet
var lamps: Array[OmniLight3D] = []
var living_zone: Area3D

var _b: GrayBuilder
var _seen_seed: int = -1


func build(builder: GrayBuilder, progress: Ch4Progress) -> void:
	_b = builder
	_b.wall_height = HEIGHT
	_build_shell()
	_build_rooms()
	_build_window()
	_build_desk()
	_build_contents()
	progress.watch(shed_key, &"reveal")
	_refresh_seeded()


func _process(_delta: float) -> void:
	if SeedService.seed_value != _seen_seed:
		_refresh_seeded()


## The lights of the house come on with the power.
func apply_flag(flag: StringName, value: bool) -> void:
	if flag == &"power":
		for lamp: OmniLight3D in lamps:
			lamp.visible = value


func _build_shell() -> void:
	var none: Array[Vector2] = []
	# The floor slab is also the cellar ceiling; it has a hole for the stairs.
	_b.floor_with_holes(Rect2(24.0, -54.0, 20.0, 24.0), [STAIR_HOLE] as Array[Rect2], 0.0, 0.4, Color(0.35, 0.3, 0.25))
	# The front door (south) is nailed shut: planks over a solid wall.
	_b.wall_x(24.0, 44.0, -30.0, none)
	_b.decor(_b.root, Vector3(1.2, 2.2, 0.1), Vector3(34.0, 1.1, -29.75), Color(0.35, 0.25, 0.15), "NailedDoor")
	# The back wall has the window and the back door.
	_b.wall_x(24.0, 44.0, -54.0, [Vector2(33.0, 35.0), Vector2(36.5, 37.5)] as Array[Vector2])
	_b.wall_z(-54.0, -30.0, 24.0, none)
	_b.wall_z(-54.0, -30.0, 44.0, none)
	back_door = _b.door("BackDoor", Vector3(36.5, 0.0, -54.0), true, 0.0)
	back_bolt = Ch4KeyLock.new()
	back_bolt.name = "BackBolt"
	back_bolt.door = back_door
	back_bolt.prompt_key = "C4_PROMPT_BOLT"
	back_bolt.position = Vector3(36.0, 1.2, -53.6)
	_b.add_parts(back_bolt, Vector3(0.3, 0.1, 0.1), Color(0.3, 0.3, 0.3))
	_b.make_interactable(back_bolt)
	_b.root.add_child(back_bolt)


func _build_rooms() -> void:
	var none: Array[Vector2] = []
	_b.wall_x(24.0, 44.0, -42.0, [Vector2(31.0, 32.0), Vector2(35.0, 36.0)] as Array[Vector2])
	_b.door("KitchenHallDoor", Vector3(31.0, 0.0, -42.0), false, 0.0, true)
	_b.door("LivingHallDoor", Vector3(35.0, 0.0, -42.0), false, 0.0, true)
	_b.wall_z(-54.0, -42.0, 30.0, [Vector2(-50.0, -49.0)] as Array[Vector2])
	_b.door("BedroomDoor", Vector3(30.0, 0.0, -49.0), false, 90.0, true)
	_b.wall_z(-54.0, -42.0, 38.0, [Vector2(-50.0, -49.0)] as Array[Vector2])
	_b.door("StudyDoor", Vector3(38.0, 0.0, -49.0), false, 90.0, true)
	_b.wall_z(-42.0, -30.0, 34.0, [Vector2(-37.0, -36.0)] as Array[Vector2])
	_b.door("KitchenLivingDoor", Vector3(34.0, 0.0, -36.0), false, 90.0, true)
	# The stair shaft in the kitchen, closed at the front by the cellar door.
	_b.wall_z(-42.0, -36.0, 27.2, none)
	_b.wall_z(-42.0, -36.0, 28.8, none)
	_b.wall_x(27.0, 29.0, -36.0, [Vector2(27.5, 28.5)] as Array[Vector2])
	cellar_door = _b.door("CellarDoor", Vector3(27.5, 0.0, -36.0), true, 0.0)
	_b.decor(_b.root, Vector3(0.9, 0.12, 0.05), Vector3(28.0, 1.1, -35.75), Color(0.45, 0.45, 0.45), "Chain")
	for at: Vector3 in [Vector3(28.0, 3.2, -32.0), Vector3(39.0, 3.2, -36.0), Vector3(27.0, 3.2, -48.0), Vector3(34.0, 3.2, -48.0), Vector3(41.0, 3.2, -48.0)]:
		lamps.append(_b.light(at, Color(1.0, 0.85, 0.6), 1.2, 8.0, false))
	_b.lit_area("HouseLit", Vector3(34.0, 2.0, -42.0), Vector3(20.0, 4.0, 24.0), lamps)


## The window: a sill 1.9 m up, too high alone. A boost (two players) or the crate on its spot reaches it.
## Inside, a table is the step out again.
func _build_window() -> void:
	window_sill = Climbable.new()
	window_sill.name = "WindowSill"
	window_sill.collision_layer = 1
	window_sill.position = Vector3(WINDOW_X, SILL_HEIGHT / 2.0, -54.0)
	_b.add_parts(window_sill, Vector3(2.0, SILL_HEIGHT, 0.8), Color(0.4, 0.36, 0.3))
	_b.make_interactable(window_sill, "PROMPT_CLIMB")
	_b.statics.add_child(window_sill)
	_b.box(_b.statics, Vector3(2.0, 0.2, 0.4), Vector3(WINDOW_X, HEIGHT - 0.1, -54.0), Color(0.4, 0.36, 0.3))
	var boost: BoostSpot = BoostSpot.new()
	boost.name = "WindowBoost"
	boost.collision_layer = 1
	boost.position = Vector3(WINDOW_X - 2.0, 0.3, -55.0)
	_b.add_parts(boost, Vector3(0.6, 0.6, 0.6), Color(0.3, 0.55, 0.3))
	_b.make_interactable(boost, "PROMPT_GIVE_BOOST")
	_b.statics.add_child(boost)
	window_sill.boost = boost
	crate_spot = ItemSocket.new()
	crate_spot.name = "CrateSpot"
	crate_spot.accepts = CRATE
	crate_spot.needed = 1
	crate_spot.prompt_key = "C4_PROMPT_PLACE_CRATE"
	crate_spot.missing_key = "C4_MSG_NEED_CRATE"
	crate_spot.position = Vector3(WINDOW_X + 2.0, 0.5, -55.0)
	_b.add_parts(crate_spot, Vector3(0.3, 1.0, 0.3), Color(0.6, 0.45, 0.2))
	_b.root.add_child(crate_spot)
	crate_spot.placed_changed.connect(_on_crate_placed)
	# The crate as a step under the sill: appears when placed (after the navigation meshes are baked).
	var step: Climbable = Climbable.new()
	step.name = "CrateStep"
	step.collision_layer = 0
	step.visible = false
	step.position = Vector3(WINDOW_X, 0.5, -55.0)
	_b.add_parts(step, Vector3(1.4, 1.0, 1.0), Color(0.5, 0.36, 0.2))
	_b.make_interactable(step, "PROMPT_CLIMB")
	_b.root.add_child(step)
	crate_step = step
	var table: Climbable = Climbable.new()
	table.name = "HallTable"
	table.collision_layer = 1
	table.position = Vector3(WINDOW_X, 0.45, -53.2)
	_b.add_parts(table, Vector3(1.6, 0.9, 0.8), Color(0.45, 0.33, 0.2))
	_b.make_interactable(table, "PROMPT_CLIMB")
	_b.statics.add_child(table)
	_b.item("Crate", CRATE, Vector3(20.0, 0.3, -40.0))


func _build_desk() -> void:
	# The closet in the north-east corner of the office: a wall to the west and one to the south with a door.
	var none: Array[Vector2] = []
	_b.wall_z(-54.0, -52.0, 42.0, none)
	_b.wall_x(42.0, 44.0, -52.0, [Vector2(42.5, 43.5)] as Array[Vector2])
	closet_door = _b.door("ClosetDoor", Vector3(42.5, 0.0, -52.0), true, 0.0)
	desk_lock = DateLock.new()
	desk_lock.name = "DeskLock"
	desk_lock.puzzle_id = &"farm_desk"
	desk_lock.digits = 4
	desk_lock.door = closet_door
	desk_lock.position = Vector3(43.0, 1.3, -51.75)
	_b.add_parts(desk_lock, Vector3(0.4, 0.6, 0.2), Color(0.5, 0.35, 0.2))
	_b.make_interactable(desk_lock)
	_b.root.add_child(desk_lock)
	desk_lock.remove_from_group(&"puzzles")
	# [SHOULD] the alarm clock (GDD 10): placed, it rings after 10 s for 15 s and lures a monster 20 m around.
	_b.item("AlarmClock", load("res://game/items/data/alarm_clock.tres") as ItemData, Vector3(26.0, 0.9, -45.0))
	shed_key = _b.item("ShedKey", SHED_KEY, Vector3(42.7, 0.3, -53.4))
	fuse_c = _b.item("FuseC", FUSE_YELLOW, Vector3(43.3, 0.3, -53.4))
	_b.note("DiaryOne", Vector3(43.0, 0.5, -53.7), "C4_D6_TITLE", "C4_D6_TEXT")
	_b.box(_b.root, Vector3(2.2, 0.8, 1.0), Vector3(40.0, 0.4, -45.0), Color(0.4, 0.3, 0.2), "Desk")


func _build_contents() -> void:
	photo = _b.note("ChampionPhoto", Vector3(39.0, 1.6, -30.4), "C4_D3_TITLE", "C4_D3_TEXT")
	calendar = _b.note("CalendarNote", Vector3(24.4, 1.6, -34.0), "C4_D4_TITLE", "C4_D4_TEXT")
	ruling_note = _b.note("KremenNote", Vector3(24.4, 1.4, -52.0), "C4_D5_TITLE", "C4_D5_RIBBON")
	_b.box(_b.root, Vector3(1.0, 0.8, 0.8), Vector3(43.3, 0.4, -36.0), Color(0.3, 0.3, 0.32), "TvStand")
	tv = _b.decor(_b.root, Vector3(0.9, 0.7, 0.8), Vector3(43.2, 1.15, -36.0), Color(0.05, 0.05, 0.06), "Tv")
	tv_light = _b.light(Vector3(42.4, 1.2, -36.0), Color(0.6, 0.75, 1.0), 1.6, 6.0, false)
	_b.box(_b.root, Vector3(1.0, 1.0, 1.0), Vector3(39.5, 0.5, -36.0), Color(0.3, 0.22, 0.2), "Armchair")
	living_zone = Area3D.new()
	living_zone.name = "LivingZone"
	living_zone.collision_layer = 0
	living_zone.collision_mask = 2
	living_zone.position = Vector3(39.0, 1.0, -36.0)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var zone_box: BoxShape3D = BoxShape3D.new()
	zone_box.size = Vector3(8.0, 2.0, 10.0)
	shape.shape = zone_box
	living_zone.add_child(shape)
	_b.root.add_child(living_zone)
	_b.item("Earring", load("res://game/items/data/earring.tres") as ItemData, Vector3(25.0, 0.95, -52.0))
	_b.box(_b.root, Vector3(1.0, 0.9, 0.6), Vector3(25.0, 0.45, -52.0), Color(0.4, 0.3, 0.25), "JewelShelf")
	_b.hide_spot("BedHide", Vector3(27.0, 0.0, -47.0), 0.0, Vector3(1.4, 0.45, 2.0), 1, 0.3)
	_b.hide_spot("Wardrobe", Vector3(25.0, 0.0, -43.5), -PI / 2.0, Vector3(0.9, 1.9, 0.9), 1, 1.55)


## The calendar, the photo and Kremen's note all follow the seed, which may arrive after the level.
func _refresh_seeded() -> void:
	_seen_seed = SeedService.seed_value
	var setup: Dictionary = Ch4Rules.date_setup(_seen_seed)
	photo.extra_codes = {"date": setup["photo"]}
	var day: String = String(setup["calendar"]).left(2)
	calendar.extra_codes = {"day": day}
	ruling_note.text_key = "C4_D5_RIBBON" if setup["rule"] == Ch4Rules.RULE_RIBBON else "C4_D5_ATE"


func _on_crate_placed(count: int) -> void:
	crate_step.collision_layer = 1 if count >= 1 else 0
	crate_step.visible = count >= 1
