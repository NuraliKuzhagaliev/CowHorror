extends Node3D
## Chapter 2 "The Police Station" as a raw graybox (docs/chapters/ch2_mechanics.md): a one-storey police
## post in a dark village. Hall with the duty desk, chief's office, archive, holding cell, storage room
## with the evidence fridge, a yard with a dead payphone. This script builds the world; Ch2Story runs the
## beats and HideEvent the visitor. Z grows to the south: the front door is on the south wall.

const DESK_KEY: ItemData = preload("res://game/items/data/desk_key.tres")
const RADIO_FUSE: ItemData = preload("res://game/items/data/radio_fuse.tres")
const FARMER_MODEL: PackedScene = preload("res://assets/models/creatures/farmer.glb")
const WALL: Color = Color(0.72, 0.72, 0.68)
const FLOOR: Color = Color(0.3, 0.3, 0.27)
const WOOD: Color = Color(0.35, 0.24, 0.14)
const METAL: Color = Color(0.4, 0.45, 0.45)
const PAPER: Color = Color(0.9, 0.88, 0.75)
const HEIGHT: float = 3.2
const THICK: float = 0.3
const THIN: float = 0.2

var spawn_point: Vector3 = Ch2Rules.SPAWN
var story: Ch2Story
var narrator: StoryNarrator

var _lamps: Array[FlickeringLamp] = []
var _doors: Dictionary[String, Door] = {}


func _ready() -> void:
	CutscenePlayer.ensure(self)
	_build_ground_and_village()
	_build_walls()
	_build_doors()
	_build_lamps()
	_build_hall()
	_build_office()
	_build_archive()
	_build_cell()
	_build_storage()
	_build_yard()
	_build_hiding_places()
	_build_zones()
	_build_checkpoint()
	_build_bikes()
	_build_atmosphere()
	StartKit.place(self, spawn_point + Vector3(2.0, 0.0, 0.0), 2)
	_build_story()
	MapBounds.add_to(self, preload("res://levels/ch2_police/bounds.tres"))


# ---- shell --------------------------------------------------------------------------------

func _build_ground_and_village() -> void:
	Graybox.box(self, Vector3(300.0, 1.0, 300.0), Vector3(0.0, -0.5, 0.0), Color(0.16, 0.17, 0.13))
	Graybox.strip(self, Vector2(-120.0, 16.0), Vector2(120.0, 16.0), 8.0, Color(0.24, 0.22, 0.19))
	Graybox.strip(self, Vector2(-4.5, 16.0), Vector2(-4.5, 6.5), 3.0, Color(0.24, 0.22, 0.19))
	for at: Vector2 in [Vector2(-48.0, 10.0), Vector2(-30.0, 12.0), Vector2(34.0, 11.0), Vector2(50.0, 9.0), Vector2(-42.0, 26.0), Vector2(28.0, 28.0), Vector2(46.0, 30.0)]:
		Graybox.box(self, Vector3(9.0, 4.0, 7.0), Vector3(at.x, 2.0, at.y), Color(0.2, 0.19, 0.17))
	# The sign over the door, and the blue stripe of a police building.
	for side: Vector3 in [Vector3(0.0, 1.5, 6.18), Vector3(0.0, 1.5, -6.18)]:
		Graybox.visual(self, Vector3(20.4, 0.5, 0.06), side, Color(0.15, 0.3, 0.6))
	for side: Vector3 in [Vector3(10.18, 1.5, 0.0), Vector3(-10.18, 1.5, 0.0)]:
		Graybox.visual(self, Vector3(0.06, 0.5, 12.4), side, Color(0.15, 0.3, 0.6))
	Graybox.label(self, tr("C2_SIGN_POLICE"), Vector3(-4.5, 3.0, 6.25), 96)


func _build_walls() -> void:
	# Outer walls, with the front door and the back door.
	Graybox.wall_x(self, -10.0, 10.0, 6.0, [Vector2(-5.0, -4.0)] as Array[Vector2], HEIGHT, THICK, WALL)
	Graybox.wall_x(self, -10.0, 10.0, -6.0, [] as Array[Vector2], HEIGHT, THICK, WALL)
	Graybox.wall_z(self, -6.0, 6.0, -10.0, [] as Array[Vector2], HEIGHT, THICK, WALL)
	Graybox.wall_z(self, -6.0, 6.0, 10.0, [Vector2(-1.5, -0.5)] as Array[Vector2], HEIGHT, THICK, WALL)
	# The corridor walls and the room doors.
	Graybox.wall_x(self, -10.0, 10.0, 0.0, [Vector2(-1.5, -0.5), Vector2(5.0, 6.0)] as Array[Vector2], HEIGHT, THIN, WALL)
	Graybox.wall_x(self, -10.0, 10.0, -2.0, [Vector2(-7.0, -6.0), Vector2(-0.5, 0.5), Vector2(5.0, 6.0)] as Array[Vector2], HEIGHT, THIN, WALL)
	Graybox.wall_z(self, 0.0, 6.0, 2.0, [] as Array[Vector2], HEIGHT, THIN, WALL)
	Graybox.wall_z(self, -6.0, -2.0, -3.0, [] as Array[Vector2], HEIGHT, THIN, WALL)
	Graybox.wall_z(self, -6.0, -2.0, 3.0, [] as Array[Vector2], HEIGHT, THIN, WALL)
	# Floor, ceiling, and a tin roof.
	Graybox.visual(self, Vector3(20.0, 0.04, 12.0), Vector3(0.0, 0.03, 0.0), FLOOR)
	Graybox.box(self, Vector3(20.6, 0.2, 12.6), Vector3(0.0, HEIGHT + 0.1, 0.0), Color(0.4, 0.4, 0.38))
	Graybox.visual(self, Vector3(21.0, 0.15, 13.0), Vector3(0.0, HEIGHT + 0.3, 0.0), Color(0.45, 0.47, 0.5))


func _build_doors() -> void:
	_door("FrontDoor", Vector3(-5.0, 0.0, 6.0), 0.0, false)
	_door("HallDoor", Vector3(-1.5, 0.0, 0.0), 0.0, false)
	_door("OfficeDoor", Vector3(5.0, 0.0, 0.0), 0.0, false)
	_door("ArchiveDoor", Vector3(-7.0, 0.0, -2.0), 0.0, false)
	_door("CellDoor", Vector3(-0.5, 0.0, -2.0), 0.0, false)
	_door("StorageDoor", Vector3(5.0, 0.0, -2.0), 0.0, true)
	_door("BackDoor", Vector3(10.0, 0.0, -0.5), 90.0, false)


func _door(node_name: String, at: Vector3, yaw: float, locked: bool) -> Door:
	var made: Door = Graybox.door(self, node_name, at, yaw, locked)
	_doors[node_name] = made
	return made


func _build_lamps() -> void:
	var index: int = 0
	for at: Vector3 in [Vector3(-4.0, 3.1, 3.0), Vector3(6.0, 3.1, 3.0), Vector3(-6.5, 3.1, -4.0), Vector3(0.0, 3.1, -4.0), Vector3(6.5, 3.1, -4.0), Vector3(0.0, 3.1, -1.0)]:
		var lamp: FlickeringLamp = FlickeringLamp.new()
		lamp.name = "Lamp%d" % index
		lamp.seed_offset = index * 7
		lamp.position = at
		add_child(lamp)
		_lamps.append(lamp)
		index += 1


# ---- the rooms ----------------------------------------------------------------------------

func _build_hall() -> void:
	var seed_value: int = SeedService.seed_value
	# The duty desk: a top and two side panels, so that someone can hide under it.
	Graybox.box(self, Vector3(2.4, 0.1, 0.9), Vector3(-3.0, 0.8, 3.4), WOOD)
	Graybox.box(self, Vector3(0.1, 0.75, 0.9), Vector3(-4.15, 0.375, 3.4), WOOD)
	Graybox.box(self, Vector3(0.1, 0.75, 0.9), Vector3(-1.85, 0.375, 3.4), WOOD)
	Graybox.visual(self, Vector3(0.6, 0.4, 0.5), Vector3(-1.2, 0.2, 4.6), WOOD).rotation = Vector3(0.0, 0.5, deg_to_rad(80.0))
	Graybox.visual(self, Vector3(0.12, 0.1, 0.12), Vector3(-1.9, 0.9, 3.7), Color(0.55, 0.5, 0.4))
	_desk_lock()
	var landline: StoryProp = _prop("Landline", Vector3(0.3, 0.12, 0.25), Vector3(-3.4, 0.91, 3.75), Color(0.1, 0.1, 0.1), "C2_PROMPT_USE_PHONE", 3.0)
	landline.bark_id = "C2_BARK_PHONE_DEAD"
	var logger: StoryProp = _prop("Logger", Vector3(0.4, 0.12, 0.25), Vector3(-2.4, 0.91, 3.25), Color(0.2, 0.2, 0.22), "C2_PROMPT_PLAY_TAPE", 1.0)
	logger.visible = false
	logger.collision_layer = 0
	var log_sheet: NoteSheet = _note("DutyLog", "C2_DOC_LOG_TITLE", "C2_DOC_LOG_TEXT", Vector3(-3.2, 0.87, 3.55))
	log_sheet.visible = false
	log_sheet.collision_layer = 0
	# Where the desk key can lie, and the one place the seed picks. The other two places are dressed.
	Graybox.visual(self, Vector3(0.5, 1.0, 0.12), Vector3(-9.55, 1.3, 5.1), Color(0.2, 0.25, 0.18))
	Graybox.box(self, Vector3(0.4, 0.08, 1.2), Vector3(-9.7, 1.05, 1.0), WOOD)
	Graybox.visual(self, Vector3(0.18, 0.25, 0.18), Vector3(-9.65, 1.22, 1.0), METAL)
	Graybox.visual(self, Vector3(0.4, 0.03, 0.3), Vector3(-3.5, 0.87, 3.0), Color(0.3, 0.3, 0.32))
	Graybox.item(self, "DeskKey", DESK_KEY, Ch2Rules.KEY_SPOTS[Ch2Rules.key_spot(seed_value)])
	# The base radio on its table.
	Graybox.box(self, Vector3(1.2, 0.9, 0.7), Vector3(-6.5, 0.45, 0.9), WOOD)
	var radio: RadioSet = RadioSet.new()
	radio.name = "Radio"
	radio.fuse_data = RADIO_FUSE
	radio.position = Ch2Rules.RADIO_AT + Vector3(0.0, 0.2, 0.0)
	radio.collision_layer = 1
	Graybox.add_parts(radio, Vector3(0.6, 0.35, 0.4), Color(0.25, 0.3, 0.25))
	Graybox.add_interactable(radio)
	add_child(radio)
	var roster: NoteSheet = _note("Roster", "C2_DOC_ROSTER_TITLE", "C2_DOC_ROSTER_TEXT", Vector3(1.82, 1.5, 1.6))
	roster.rotation_degrees.z = 90.0
	_build_duty_locker()


func _desk_lock() -> void:
	var lock: KeyLock = KeyLock.new()
	lock.name = "DeskLock"
	lock.key_data = DESK_KEY
	lock.prompt_key = "C2_PROMPT_UNLOCK_DESK"
	lock.puzzle_id = &"c2_key"
	lock.hint_keys = PackedStringArray(["C2_HINT_KEY_1", "C2_HINT_KEY_2", "C2_HINT_KEY_3"])
	lock.position = Vector3(-3.9, 0.9, 3.2)
	lock.collision_layer = 1
	Graybox.add_parts(lock, Vector3(0.2, 0.1, 0.15), METAL)
	Graybox.add_interactable(lock)
	add_child(lock)


func _build_duty_locker() -> void:
	# A steel locker in the east wall of the hall: shell, a door, and a keypad beside it.
	Graybox.box(self, Vector3(0.1, 2.0, 1.0), Vector3(1.85, 1.0, 4.5), METAL)
	Graybox.box(self, Vector3(0.6, 0.05, 1.0), Vector3(1.55, 2.0, 4.5), METAL)
	Graybox.box(self, Vector3(0.6, 0.05, 1.0), Vector3(1.55, 0.03, 4.5), METAL)
	Graybox.box(self, Vector3(0.6, 2.0, 0.05), Vector3(1.55, 1.0, 3.98), METAL)
	Graybox.box(self, Vector3(0.6, 2.0, 0.05), Vector3(1.55, 1.0, 5.02), METAL)
	var door: Door = _door("LockerDoor", Vector3(1.25, 0.0, 5.0), 90.0, true)
	var locker: DutyLocker = DutyLocker.new()
	locker.name = "Locker"
	locker.puzzle_id = &"c2_locker"
	locker.digits = 4
	locker.door = door
	locker.hint_keys = PackedStringArray(["C2_HINT_LOCKER_1", "C2_HINT_LOCKER_2", "C2_HINT_LOCKER_3"])
	locker.position = Vector3(1.75, 1.3, 3.5)
	locker.collision_layer = 1
	Graybox.add_parts(locker, Vector3(0.1, 0.3, 0.2), Color(0.2, 0.2, 0.25))
	Graybox.add_interactable(locker)
	add_child(locker)
	Graybox.item(self, "FlarePistol", load("res://game/items/data/flare_pistol.tres") as ItemData, Vector3(1.55, 0.2, 4.2))
	for index: int in ResourcePlanner.flares(2, 1):
		Graybox.item(self, "Flare%d" % (index + 1), load("res://game/items/data/flare_round.tres") as ItemData, Vector3(1.55, 0.2, 4.45 + index * 0.18))


func _build_office() -> void:
	Graybox.box(self, Vector3(2.0, 0.8, 1.0), Vector3(6.0, 0.4, 3.0), WOOD)
	_note("LockerNote", "C2_DOC_LOCKNOTE_TITLE", "C2_DOC_LOCKNOTE_TEXT", Vector3(5.5, 0.84, 3.1))
	_note("BekovNotebook", "C2_DOC_NOTEBOOK_TITLE", "C2_DOC_NOTEBOOK_TEXT", Vector3(6.2, 0.84, 2.9))
	_note("Complaints", "C2_DOC_COMPLAINTS_TITLE", "C2_DOC_COMPLAINTS_TEXT", Vector3(6.7, 0.84, 3.2))
	var district_map: NoteSheet = _note("DistrictMap", "C2_DOC_MAP_TITLE", "C2_DOC_MAP_TEXT", Vector3(9.8, 1.6, 3.0))
	district_map.rotation_degrees.z = 90.0
	# The charging dock of the walkie-talkies and the spare batteries.
	Graybox.box(self, Vector3(0.5, 0.08, 1.4), Vector3(9.6, 1.2, 5.0), METAL)
	for index: int in 2:
		Graybox.item(self, "Walkie%d" % index, load("res://game/items/data/walkie_talkie.tres") as ItemData, Vector3(9.6, 1.35, 4.6 + index * 0.6))
	for index: int in ResourcePlanner.batteries(2, maxi(Net.registry.entries.size(), 1)):
		Graybox.item(self, "Battery%d" % index, load("res://game/items/data/battery.tres") as ItemData, Vector3(7.0 + index * 0.3, 0.9, 2.8))


func _build_archive() -> void:
	Graybox.box(self, Vector3(1.6, 0.8, 0.8), Vector3(-5.0, 0.4, -4.0), WOOD)
	_note("MissingFolder", "C2_DOC_MISSING_TITLE", "C2_DOC_MISSING_TEXT", Vector3(-5.3, 0.84, -4.0))
	_note("VetReport", "C2_DOC_VET_TITLE", "C2_DOC_VET_TEXT", Vector3(-4.7, 0.84, -4.0))
	for z: float in [-5.4, -3.0]:
		Graybox.box(self, Vector3(2.4, 2.2, 0.5), Vector3(-7.0, 1.1, z), Color(0.35, 0.35, 0.33))


func _build_cell() -> void:
	# Bloody straw, a small bell lying in it, and a bunk.
	Graybox.visual(self, Vector3(2.2, 0.06, 1.6), Vector3(1.0, 0.05, -4.5), Color(0.55, 0.45, 0.2))
	Graybox.visual(self, Vector3(1.0, 0.07, 0.8), Vector3(1.2, 0.08, -4.3), Color(0.35, 0.03, 0.03))
	_prop("CellBell", Vector3(0.15, 0.15, 0.15), Vector3(1.3, 0.15, -4.4), Color(0.7, 0.55, 0.2), "C2_PROMPT_RING_BELL", 3.0)
	Graybox.box(self, Vector3(0.9, 0.12, 1.8), Vector3(-2.2, 0.55, -4.4), Color(0.4, 0.4, 0.42))
	for corner: Vector2 in [Vector2(-2.55, -5.2), Vector2(-1.85, -5.2), Vector2(-2.55, -3.6), Vector2(-1.85, -3.6)]:
		Graybox.visual(self, Vector3(0.06, 0.5, 0.06), Vector3(corner.x, 0.25, corner.y), Color(0.4, 0.4, 0.42))


func _build_storage() -> void:
	# The padlock of the storage door, a shelf with the radio fuse, the evidence box and the fridge.
	var padlock: KeyLock = KeyLock.new()
	padlock.name = "Padlock"
	padlock.key_data = DESK_KEY
	padlock.door = _doors["StorageDoor"]
	padlock.prompt_key = "C2_PROMPT_UNLOCK_PADLOCK"
	padlock.puzzle_id = &"c2_padlock"
	padlock.position = Vector3(4.6, 1.1, -1.85)
	padlock.collision_layer = 1
	Graybox.add_parts(padlock, Vector3(0.15, 0.2, 0.1), Color(0.6, 0.5, 0.2))
	Graybox.add_interactable(padlock)
	add_child(padlock)
	Graybox.box(self, Vector3(2.0, 0.1, 0.5), Vector3(6.2, 1.0, -5.7), WOOD)
	Graybox.item(self, "RadioFuse", RADIO_FUSE, Vector3(6.2, 1.1, -5.7))
	Graybox.box(self, Vector3(1.0, 0.5, 0.7), Vector3(4.2, 0.25, -5.3), Color(0.5, 0.4, 0.25))
	Graybox.item(self, "StudentCard", load("res://game/items/data/student_card.tres") as ItemData, Vector3(4.2, 0.6, -5.3))
	var fridge: StoryProp = _prop("Fridge", Vector3(1.2, 1.9, 0.8), Vector3(7.9, 0.95, -5.5), Color(0.8, 0.82, 0.8), "C2_PROMPT_OPEN_FRIDGE", 0.0)
	fridge.bark_id = "C2_BARK_GORE_MILD"
	var hum: AudioStreamPlayer3D = Sfx.make_loop("generator", fridge, -22.0, 16.0)
	if hum != null:
		hum.add_to_group(&"powered_loops")
		hum.play()
	var meat: Node3D = Node3D.new()
	meat.name = "Meat"
	meat.visible = false
	add_child(meat)
	for index: int in 6:
		var at: Vector3 = Vector3(7.5 + (index % 3) * 0.4, 0.5 + (index / 3) * 0.7, -5.05)
		Graybox.visual(meat, Vector3(0.3, 0.15, 0.2), at, Color(0.45, 0.1, 0.1))
		Graybox.label(meat, "03-%03d" % (114 + index * 7), at + Vector3(0.0, 0.14, 0.12), 24)
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "FridgeLight"
	light.position = Vector3(7.9, 1.4, -4.9)
	light.omni_range = 4.0
	light.light_color = Color(0.9, 1.0, 1.0)
	light.visible = false
	add_child(light)
	var arm: MeshInstance3D = Graybox.visual(self, Vector3(0.2, 0.2, 1.0), Vector3(7.9, 1.2, -4.5), Color(0.5, 0.52, 0.5))
	arm.name = "FridgeArm"
	arm.visible = false


func _build_yard() -> void:
	Graybox.visual(self, Vector3(16.0, 0.04, 16.0), Vector3(18.0, 0.03, 0.0), Color(0.22, 0.22, 0.2))
	var payphone: StoryProp = _prop("Payphone", Vector3(0.3, 0.4, 0.2), Ch2Rules.PAYPHONE, Color(0.15, 0.2, 0.15), "C2_PROMPT_ANSWER", 2.0)
	Graybox.visual(payphone, Vector3(0.12, 1.3, 0.12), Vector3(0.0, -0.65, 0.0), Color(0.3, 0.3, 0.3))
	var ring: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	ring.name = "Ring"
	ring.stream = SynthSounds.get_sound("ring")
	ring.max_distance = 40.0
	ring.unit_size = 6.0
	ring.bus = Settings.BUS_SFX
	payphone.add_child(ring)
	var yard_lamp: OmniLight3D = OmniLight3D.new()
	yard_lamp.name = "YardLamp"
	yard_lamp.position = Vector3(15.0, 4.0, 4.0)
	yard_lamp.omni_range = 12.0
	yard_lamp.light_energy = 0.8
	yard_lamp.light_color = Color(1.0, 0.85, 0.55)
	add_child(yard_lamp)
	# The pole with the cut wire hanging from it.
	Graybox.box(self, Vector3(0.3, 6.0, 0.3), Vector3(22.0, 3.0, -3.0), WOOD)
	Graybox.visual(self, Vector3(0.04, 3.4, 0.04), Vector3(21.7, 4.3, -3.0), Color(0.05, 0.05, 0.05))


func _build_hiding_places() -> void:
	var east: float = -PI / 2.0
	Graybox.hide_spot(self, "LockerA", Vector3(-9.45, 0.0, 2.6), east, Vector3(0.9, 1.9, 0.9), 1, 1.55)
	Graybox.hide_spot(self, "LockerB", Vector3(-9.45, 0.0, 3.9), east, Vector3(0.9, 1.9, 0.9), 1, 1.55)
	Graybox.hide_spot(self, "DeskSpot", Vector3(-3.0, 0.0, 3.4), PI, Vector3(1.0, 0.6, 0.7), 1, 0.45)
	Graybox.hide_spot(self, "BunkSpot", Vector3(-2.2, 0.0, -4.4), east, Vector3(1.6, 0.5, 0.9), 1, 0.35)
	Graybox.hide_spot(self, "ArchiveLocker", Vector3(-9.45, 0.0, -4.0), east, Vector3(0.9, 1.9, 0.9), 1, 1.55)


func _build_zones() -> void:
	Graybox.zone(self, "HallZone", Vector3(12.0, 3.0, 6.0), Vector3(-4.0, 1.5, 3.0))
	Graybox.zone(self, "LeaveZone", Vector3(80.0, 4.0, 16.0), Vector3(0.0, 2.0, 54.0))


func _build_checkpoint() -> void:
	var checkpoint: Checkpoint = Checkpoint.new()
	checkpoint.name = "Checkpoint0"
	checkpoint.checkpoint_id = "cp2_0"
	checkpoint.level_index = Chapters.level_index(2)
	checkpoint.size = Vector3(8.0, 2.0, 6.0)
	checkpoint.position = Vector3(spawn_point.x, 0.0, spawn_point.z)
	add_child(checkpoint)


func _build_bikes() -> void:
	for index: int in 4:
		var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
		bike.name = "Bike%d" % index
		bike.position = Vector3(-8.0 + index * 1.3, 0.1, 21.0)
		add_child(bike)


# ---- the visitor and the story ------------------------------------------------------------

func _build_story() -> void:
	var visitor: ScriptedMover = ScriptedMover.new()
	visitor.name = "Visitor"
	visitor.visible = false
	visitor.position = Ch2Rules.YARD_START
	add_child(visitor)
	var shape: Node3D = PsxMaterial.spawn(FARMER_MODEL, 0.97)
	var dark: StandardMaterial3D = StandardMaterial3D.new()
	dark.albedo_color = Color(0.03, 0.03, 0.035)
	dark.roughness = 1.0
	for node: Node in shape.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = dark
	visitor.add_child(shape)
	LimbAnimator.attach(shape, visitor, LimbAnimator.Kind.BIPED)
	narrator = StoryNarrator.new()
	narrator.name = "Narrator"
	add_child(narrator)
	var hide_event: HideEvent = HideEvent.new()
	hide_event.name = "Event"
	add_child(hide_event)
	hide_event.setup(self, narrator, _lamps)
	story = Ch2Story.new()
	story.name = "Story"
	add_child(story)
	story.setup(self, narrator, hide_event)


func _build_atmosphere() -> void:
	TimeOfDay.build_night(self, TimeOfDay.Preset.POLICE_NIGHT)


# ---- helpers ------------------------------------------------------------------------------

func _prop(node_name: String, size: Vector3, at: Vector3, colour: Color, prompt: String, cooldown: float) -> StoryProp:
	var prop: StoryProp = StoryProp.new()
	prop.name = node_name
	prop.prompt_key = prompt
	prop.cooldown = cooldown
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
	sheet.collision_layer = 1
	Graybox.add_parts(sheet, Vector3(0.3, 0.03, 0.4), PAPER)
	Graybox.add_interactable(sheet, "PROMPT_READ")
	add_child(sheet)
	return sheet
