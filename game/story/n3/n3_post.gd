class_name N3Post
extends RefCounted
## The police post by the forest (SPEC 3.1): the one-storey building of the old chapter 2 (room table of
## docs/chapters/ch2_mechanics.md section 1) shifted to (120, -560), with a CRT TV and a VCR, a safe, the parking
## in front, a floodlight pole, the Niva and the two officers' start places. The front door is on the south wall (z -554).

const WALL: Color = Color(0.72, 0.72, 0.68)
const FLOOR: Color = Color(0.3, 0.3, 0.27)
const WOOD: Color = Color(0.35, 0.24, 0.14)
const METAL: Color = Color(0.4, 0.45, 0.45)
const BLUE: Color = Color(0.15, 0.3, 0.6)
const HEIGHT: float = 3.2
const THICK: float = 0.3
const THIN: float = 0.2

## Names of the items the safe gives on BELIEVE (dormant until then).
const REWARD_NAMES: Array[StringName] = [&"RewardPistol", &"RewardFlare0", &"RewardFlare1", &"RewardShell0", &"RewardShell1", &"RewardShell2", &"RewardShell3"]


## Post-local metres (x east, z south of the building centre) to a world point.
static func at(local_x: float, local_z: float, height: float = 0.0) -> Vector3:
	return N3Rules.POST_CENTRE + Vector3(local_x, height, local_z)


static func build(level: Node3D) -> void:
	_shell(level)
	_doors(level)
	_hall(level)
	_other_rooms(level)
	_outside(level)
	_lamps(level)
	_niva(level)
	_zones(level)


static func _shell(level: Node3D) -> void:
	var c: Vector3 = N3Rules.POST_CENTRE
	# Outer walls, with the front door (south) and a back door (east).
	Graybox.wall_x(level, c.x - 10.0, c.x + 10.0, c.z + 6.0, [Vector2(c.x - 5.0, c.x - 4.0)] as Array[Vector2], HEIGHT, THICK, WALL)
	Graybox.wall_x(level, c.x - 10.0, c.x + 10.0, c.z - 6.0, [] as Array[Vector2], HEIGHT, THICK, WALL)
	Graybox.wall_z(level, c.z - 6.0, c.z + 6.0, c.x - 10.0, [] as Array[Vector2], HEIGHT, THICK, WALL)
	Graybox.wall_z(level, c.z - 6.0, c.z + 6.0, c.x + 10.0, [Vector2(c.z - 1.5, c.z - 0.5)] as Array[Vector2], HEIGHT, THICK, WALL)
	# The corridor walls and the room walls.
	Graybox.wall_x(level, c.x - 10.0, c.x + 10.0, c.z, [Vector2(c.x - 1.5, c.x - 0.5), Vector2(c.x + 5.0, c.x + 6.0)] as Array[Vector2], HEIGHT, THIN, WALL)
	Graybox.wall_x(level, c.x - 10.0, c.x + 10.0, c.z - 2.0, [Vector2(c.x - 7.0, c.x - 6.0), Vector2(c.x - 0.5, c.x + 0.5), Vector2(c.x + 5.0, c.x + 6.0)] as Array[Vector2], HEIGHT, THIN, WALL)
	Graybox.wall_z(level, c.z, c.z + 6.0, c.x + 2.0, [] as Array[Vector2], HEIGHT, THIN, WALL)
	Graybox.wall_z(level, c.z - 6.0, c.z - 2.0, c.x - 3.0, [] as Array[Vector2], HEIGHT, THIN, WALL)
	Graybox.wall_z(level, c.z - 6.0, c.z - 2.0, c.x + 3.0, [] as Array[Vector2], HEIGHT, THIN, WALL)
	Graybox.visual(level, Vector3(20.0, 0.04, 12.0), c + Vector3(0.0, 0.03, 0.0), FLOOR)
	Graybox.box(level, Vector3(20.6, 0.2, 12.6), c + Vector3(0.0, HEIGHT + 0.1, 0.0), Color(0.4, 0.4, 0.38))
	Graybox.visual(level, Vector3(21.0, 0.15, 13.0), c + Vector3(0.0, HEIGHT + 0.3, 0.0), Color(0.45, 0.47, 0.5))
	for side: Vector3 in [Vector3(0.0, 1.5, 6.18), Vector3(0.0, 1.5, -6.18)]:
		Graybox.visual(level, Vector3(20.4, 0.5, 0.06), c + side, BLUE)
	Graybox.label(level, TranslationServer.translate("N3_SIGN_POLICE"), c + Vector3(-4.5, 3.0, 6.25), 96)


static func _doors(level: Node3D) -> void:
	Graybox.door(level, "PostFrontDoor", at(-5.0, 6.0), 0.0, false)
	Graybox.door(level, "PostHallDoor", at(-1.5, 0.0), 0.0, false)
	Graybox.door(level, "PostOfficeDoor", at(5.0, 0.0), 0.0, false)
	Graybox.door(level, "PostArchiveDoor", at(-7.0, -2.0), 0.0, false)
	Graybox.door(level, "PostCellDoor", at(-0.5, -2.0), 0.0, false)
	Graybox.door(level, "PostStorageDoor", at(5.0, -2.0), 0.0, false)
	Graybox.door(level, "PostBackDoor", at(10.0, -0.5), 90.0, false)


## The duty room: the desk with the officers, the TV and VCR on their table, and the safe.
static func _hall(level: Node3D) -> void:
	# The duty desk: a top and two side panels.
	Graybox.box(level, Vector3(2.4, 0.1, 0.9), at(-3.0, 3.4, 0.8), WOOD)
	Graybox.box(level, Vector3(0.1, 0.75, 0.9), at(-4.15, 3.4, 0.375), WOOD)
	Graybox.box(level, Vector3(0.1, 0.75, 0.9), at(-1.85, 3.4, 0.375), WOOD)
	# The TV table against the west wall, the CRT on it and the VCR beside it.
	Graybox.box(level, Vector3(0.9, 0.7, 1.6), at(-9.3, 1.6, 0.35), WOOD)
	Graybox.visual(level, Vector3(0.5, 0.12, 0.4), at(-9.3, 2.1, 0.76), Color(0.12, 0.12, 0.13))
	var screen: TapeScreen = TapeScreen.new()
	screen.name = "PoliceTV"
	screen.mode = TapeScreen.Mode.POLICE_TV
	screen.position = at(-9.3, 1.2, 1.05)
	Graybox.add_parts(screen, Vector3(0.7, 0.6, 0.6), Color(0.1, 0.1, 0.11))
	level.add_child(screen)
	Graybox.visual(screen, Vector3(0.02, 0.45, 0.5), Vector3(0.36, 0.0, 0.0), Color(0.3, 0.45, 0.4), true)
	# The safe in the south-west corner: the reward lies inside until the police believe.
	Graybox.box(level, Vector3(0.9, 1.1, 0.9), at(-9.3, 5.0, 0.55), METAL)
	var pistol: ItemData = load("res://game/items/data/flare_pistol.tres") as ItemData
	var flare: ItemData = load("res://game/items/data/flare_round.tres") as ItemData
	var top: Vector3 = at(-3.0, 3.4, 0.95)
	_reward(level, &"RewardPistol", pistol, top + Vector3(-0.8, 0.0, 0.0))
	for index: int in 2:
		_reward(level, StringName("RewardFlare%d" % index), flare, top + Vector3(-0.3 + index * 0.25, 0.0, 0.0))
	for index: int in 4:
		_reward(level, StringName("RewardShell%d" % index), N3Items.data("shell"), top + Vector3(0.3 + index * 0.18, 0.0, 0.0))
	# Chairs and a bench for the visitors.
	for chair_at: Vector2 in [Vector2(-3.0, 4.6), Vector2(-5.5, 4.4)]:
		Graybox.box(level, Vector3(0.5, 0.45, 0.5), at(chair_at.x, chair_at.y, 0.22), WOOD)


static func _reward(level: Node3D, item_name: StringName, data: ItemData, where: Vector3) -> void:
	if data == null:
		return
	var made: WorldItem = Graybox.item(level, String(item_name), data, where)
	made.set_dormant.call_deferred(true)


static func _other_rooms(level: Node3D) -> void:
	# The chief's office, the archive, the holding cell and the storage: bare furniture (raw graybox).
	Graybox.box(level, Vector3(2.0, 0.8, 1.0), at(6.0, 3.0, 0.4), WOOD)
	Graybox.box(level, Vector3(1.6, 0.8, 0.8), at(-5.0, -4.0, 0.4), WOOD)
	for z: float in [-5.4, -3.0]:
		Graybox.box(level, Vector3(2.4, 2.2, 0.5), at(-7.0, z, 1.1), Color(0.35, 0.35, 0.33))
	Graybox.box(level, Vector3(0.9, 0.12, 1.8), at(-2.2, -4.4, 0.55), Color(0.4, 0.4, 0.42))
	Graybox.box(level, Vector3(1.0, 0.5, 0.7), at(4.2, -5.3, 0.25), Color(0.5, 0.4, 0.25))


## The yard: the parking slab, the floodlight pole with its lit pool, the way to the forest.
static func _outside(level: Node3D) -> void:
	Graybox.visual(level, Vector3(20.0, 0.04, 16.0), Vector3(120.0, 0.05, -544.0), Color(0.2, 0.2, 0.19))
	var pole: Vector3 = N3Rules.FLOODLIGHT_AT
	Graybox.box(level, Vector3(0.3, 8.0, 0.3), pole + Vector3(0.0, 4.0, 0.0), WOOD)
	var lamp: SpotLight3D = SpotLight3D.new()
	lamp.name = "Floodlight"
	lamp.spot_range = 32.0
	lamp.spot_angle = 62.0
	lamp.light_energy = 8.0
	lamp.light_color = Color(1.0, 0.95, 0.8)
	level.add_child(lamp)
	lamp.look_at_from_position(pole + Vector3(-0.8, 7.8, 0.0), pole + Vector3(-9.0, 0.0, -1.0), Vector3.UP)
	Graybox.visual(level, Vector3(0.9, 0.3, 0.5), pole + Vector3(-0.6, 7.9, 0.0), Color(1.0, 0.95, 0.75), true)
	var glow: OmniLight3D = OmniLight3D.new()
	glow.name = "FloodlightGlow"
	glow.position = pole + Vector3(-0.8, 7.5, 0.0)
	glow.omni_range = 14.0
	glow.light_energy = 2.0
	glow.light_color = Color(1.0, 0.95, 0.8)
	level.add_child(glow)
	var lit: LitArea = LitArea.new()
	lit.name = "FloodlightPool"
	lit.size = Vector3(16.0, 4.0, 16.0)
	lit.position = pole + Vector3(-5.0, 2.0, 0.0)
	level.add_child(lit)


static func _lamps(level: Node3D) -> void:
	var index: int = 0
	for local: Vector2 in [Vector2(-4.0, 3.0), Vector2(6.0, 3.0), Vector2(-6.5, -4.0), Vector2(0.0, -4.0), Vector2(6.5, -4.0), Vector2(0.0, -1.0)]:
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.name = "PostLamp%d" % index
		lamp.position = at(local.x, local.y, 3.0)
		lamp.omni_range = 7.0
		lamp.light_energy = 0.9
		lamp.light_color = Color(1.0, 0.92, 0.75)
		level.add_child(lamp)
		index += 1


## The patrol car: a Niva that the players cannot use (E says it is locked).
static func _niva(level: Node3D) -> void:
	var niva: Vehicle = Vehicle.create(Vehicle.Kind.CAR)
	niva.name = "Niva"
	niva.position = N3Rules.NIVA_AT + Vector3(0.0, 0.1, 0.0)
	level.add_child(niva)
	var interactable: Interactable = niva.get_node(^"Interactable") as Interactable
	for connection: Dictionary in interactable.interacted.get_connections():
		interactable.interacted.disconnect(connection["callable"] as Callable)
	interactable.interacted.connect(func(player: Player) -> void:
		if niva.multiplayer.is_server():
			player.show_message("MSG_LOCKED"))
	Graybox.visual(niva, Vector3(1.95, 0.25, 4.05), Vector3(0.0, 0.8, 0.0), Color(0.85, 0.88, 0.92))
	Graybox.visual(niva, Vector3(1.97, 0.12, 4.05), Vector3(0.0, 0.55, 0.0), BLUE)


static func _zones(level: Node3D) -> void:
	Graybox.zone(level, "PostZone", Vector3(18.0, 3.0, 10.0), at(0.0, 0.0, 1.5))
	Graybox.zone(level, "TrailheadZone", Vector3(24.0, 4.0, 20.0), N3Rules.TRAILHEAD_AT + Vector3(0.0, 2.0, 0.0))
	Graybox.marker(level, N3Rules.ATTACK_COW_FROM, &"attack_cow_from").name = "AttackCowFrom"
