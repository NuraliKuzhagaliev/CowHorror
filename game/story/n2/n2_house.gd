class_name N2House
extends Node
## The farmhouse of chapter 2 (the geometry of `FarmHouse`, without its chapter-4 puzzles): kitchen with the sealed
## stair shaft the farmer comes out of, living room, bedroom, back hall with the back door, and Kremen's office with
## the date-locked desk closet that holds the distributor rotor. No farm power: everything is dark. The cellar
## is not built in this chapter; its pantry of remains stands in the kitchen instead.

const HEIGHT: float = 4.0
## The shaft the farmer comes out of at the reveal: the door chained shut, the shaft behind it.
const SHAFT_DOOR: Vector3 = Vector3(27.5, 0.0, -36.0)
const SHAFT_BOTTOM: Vector3 = Vector3(28.0, 0.05, -40.5)

var closet_door: Door
var desk_lock: DateLock
var rotor: WorldItem
var shaft_door: Door
var photo: NoteSheet
var calendar: NoteSheet
var ruling_note: NoteSheet
var diary: NoteSheet
var pantry: StoryProp
var living_zone: Area3D

var _b: GrayBuilder
var _level: Node3D
var _seen_seed: int = -1


func build(level: Node3D, builder: GrayBuilder) -> void:
	_level = level
	_b = builder
	_b.wall_height = HEIGHT
	_build_shell()
	_build_rooms()
	_build_closet()
	_build_contents()
	_refresh_seeded()


func _process(_delta: float) -> void:
	if SeedService.seed_value != _seen_seed:
		_refresh_seeded()


func _build_shell() -> void:
	var none: Array[Vector2] = []
	_b.floor_with_holes(Rect2(24.0, -54.0, 20.0, 24.0), [] as Array[Rect2], 0.0, 0.4, Color(0.35, 0.3, 0.25))
	# The front wall (south) has a door now, the back wall (north) the back door; the window is boarded.
	_b.wall_x(24.0, 44.0, -30.0, [Vector2(33.0, 35.0)] as Array[Vector2])
	_b.door("FrontDoor", Vector3(33.0, 0.0, -30.0), false, 0.0, true)
	_b.wall_x(24.0, 44.0, -54.0, [Vector2(36.5, 37.5)] as Array[Vector2])
	_b.door("BackDoor", Vector3(36.5, 0.0, -54.0), false, 0.0, true)
	_b.wall_z(-54.0, -30.0, 24.0, none)
	_b.wall_z(-54.0, -30.0, 44.0, none)
	_b.decor(_level, Vector3(2.0, 1.3, 0.1), Vector3(34.0, 1.6, -53.75), Color(0.3, 0.22, 0.14), "BoardedWindow")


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
	# The sealed stair shaft in the kitchen (its stairs are not built: the shaft is a dead end).
	_b.wall_z(-42.0, -36.0, 27.2, none)
	_b.wall_z(-42.0, -36.0, 28.8, none)
	_b.wall_x(27.0, 29.0, -36.0, [Vector2(27.5, 28.5)] as Array[Vector2])
	shaft_door = _b.door("ShaftDoor", SHAFT_DOOR, true, 0.0, true)
	_b.decor(_level, Vector3(0.9, 0.12, 0.05), Vector3(28.0, 1.1, -35.75), Color(0.45, 0.45, 0.45), "Chain")


func _build_closet() -> void:
	var none: Array[Vector2] = []
	_b.wall_z(-54.0, -52.0, 42.0, none)
	_b.wall_x(42.0, 44.0, -52.0, [Vector2(42.5, 43.5)] as Array[Vector2])
	closet_door = _b.door("ClosetDoor", Vector3(42.5, 0.0, -52.0), true, 0.0, false)
	desk_lock = DateLock.new()
	desk_lock.name = "DeskLock"
	desk_lock.puzzle_id = &"farm_desk"
	desk_lock.digits = 4
	desk_lock.door = closet_door
	desk_lock.position = Vector3(43.0, 1.3, -51.75)
	_b.add_parts(desk_lock, Vector3(0.4, 0.6, 0.2), Color(0.5, 0.35, 0.2))
	_b.make_interactable(desk_lock)
	_level.add_child(desk_lock)
	rotor = _b.item("Rotor", N2Items.data("rotor"), Vector3(43.3, 0.5, -53.4))
	_b.box(_level, Vector3(1.0, 0.4, 0.6), Vector3(43.3, 0.2, -53.4), Color(0.3, 0.24, 0.2), "ClosetShelf")
	diary = _b.note("DiaryOne", Vector3(42.9, 0.9, -53.7), "N2_DOC_DIARY_TITLE", "N2_DOC_DIARY_TEXT")
	_b.box(_level, Vector3(2.2, 0.8, 1.0), Vector3(40.0, 0.4, -45.0), Color(0.4, 0.3, 0.2), "Desk")


func _build_contents() -> void:
	photo = _b.note("ChampionPhoto", Vector3(39.0, 1.6, -30.4), "C4_D3_TITLE", "C4_D3_TEXT")
	calendar = _b.note("CalendarNote", Vector3(24.4, 1.6, -34.0), "C4_D4_TITLE", "C4_D4_TEXT")
	ruling_note = _b.note("KremenNote", Vector3(24.4, 1.4, -52.0), "C4_D5_TITLE", "C4_D5_RIBBON")
	_b.box(_level, Vector3(1.0, 0.8, 0.8), Vector3(43.3, 0.4, -36.0), Color(0.3, 0.3, 0.32), "TvStand")
	_b.decor(_level, Vector3(0.9, 0.7, 0.8), Vector3(43.2, 1.15, -36.0), Color(0.05, 0.05, 0.06), "Tv")
	_b.box(_level, Vector3(1.0, 1.0, 1.0), Vector3(39.5, 0.5, -36.0), Color(0.3, 0.22, 0.2), "Armchair")
	living_zone = Graybox.zone(_level, "LivingZone", Vector3(8.0, 2.0, 10.0), Vector3(39.0, 1.0, -36.0))
	# The pantry of remains by the kitchen wall (the cellar's finds): bones in jars, a child's shoe.
	_b.box(_level, Vector3(0.6, 1.4, 2.2), Vector3(24.8, 0.7, -38.0), Color(0.3, 0.26, 0.2), "PantryShelf")
	_b.decor(_level, Vector3(0.4, 0.25, 1.4), Vector3(25.1, 1.5, -38.0), Color(0.72, 0.7, 0.62), "PantryBones")
	pantry = StoryProp.new()
	pantry.name = "PantryProp"
	pantry.position = Vector3(25.6, 0.5, -38.0)
	pantry.prompt_key = "N2_PROMPT_PANTRY"
	Graybox.add_parts(pantry, Vector3(0.5, 0.5, 0.9), Color(0.5, 0.45, 0.4))
	var film: Filmable = Filmable.new()
	film.name = "Filmable"
	film.category = Filmable.Category.REMAINS
	film.height = 0.8
	pantry.add_child(film)
	_level.add_child(pantry)
	var straw: HideSpot = _b.hide_spot("BedHide", Vector3(27.0, 0.0, -47.0), 0.0, Vector3(1.4, 0.45, 2.0), 1, 0.3)
	straw.kind = HideSpot.Kind.UNDER_BED
	var wardrobe: HideSpot = _b.hide_spot("Wardrobe", Vector3(25.0, 0.0, -43.5), -PI / 2.0, Vector3(0.9, 1.9, 0.9), 1, 1.55)
	wardrobe.kind = HideSpot.Kind.LOCKER


## The calendar, the photo and Kremen's note all follow the seed, which may arrive after the level.
func _refresh_seeded() -> void:
	_seen_seed = SeedService.seed_value
	var setup: Dictionary = Ch4Rules.date_setup(_seen_seed)
	photo.extra_codes = {"date": setup["photo"]}
	calendar.extra_codes = {"day": String(setup["calendar"]).left(2)}
	ruling_note.text_key = "C4_D5_RIBBON" if setup["rule"] == Ch4Rules.RULE_RIBBON else "C4_D5_ATE"
