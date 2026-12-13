class_name FarmCellar
extends Node
## Part 4D: the cellar under the farmhouse (docs/chapters/ch4_mechanics.md section 0.1): the stairs,
## the stair hall, the den, the slaughter room, the cold room with the hoist, the pantry (boxes only)
## and the coal chute, a low trench the farmer cannot use.

const BASE_Y: float = -4.0
const HEIGHT: float = 4.0
const CAR_KEYS: ItemData = preload("res://game/items/data/car_keys.tres")
const BADGE: ItemData = preload("res://game/items/data/police_badge.tres")

var hoist: Hoist
var cold_door: Door
var body: Node3D
var keys: WorldItem
var badge: WorldItem
var lamps: Array[OmniLight3D] = []
var jacket: NoteSheet
var stairs_zone: Area3D

var _b: GrayBuilder


func build(builder: GrayBuilder, progress: Ch4Progress) -> void:
	_b = builder
	_b.wall_height = HEIGHT
	_build_shell()
	_build_stairs()
	_build_chute()
	_build_rooms()
	_build_cold_room()
	_build_pantry()
	progress.watch(keys, &"keys")
	progress.watch(badge, &"badge")


func apply_flag(flag: StringName, value: bool) -> void:
	if flag == &"power":
		for lamp: OmniLight3D in lamps:
			lamp.visible = value
		hoist.set_powered(value)


func _build_shell() -> void:
	var s: Node3D = _b.statics
	_b.box(s, Vector3(20.0, 1.0, 24.0), Vector3(34.0, BASE_Y - 0.5, -42.0), Color(0.3, 0.3, 0.32), "CellarFloor")
	var none: Array[Vector2] = []
	_b.wall_x(24.0, 44.0, -54.0, none, BASE_Y)
	_b.wall_x(24.0, 44.0, -30.0, none, BASE_Y)
	_b.wall_z(-54.0, -30.0, 44.0, none, BASE_Y)
	# The den's west wall has the mouth of the coal chute.
	_b.wall_z(-54.0, -30.0, 24.0, [Vector2(-51.0, -49.0)] as Array[Vector2], BASE_Y)


func _build_stairs() -> void:
	var s: Node3D = _b.statics
	var ramp: StaticBody3D = StaticBody3D.new()
	ramp.name = "CellarStairs"
	ramp.collision_layer = 1
	ramp.position = Vector3(28.0, -2.1, -39.0)
	ramp.rotation.x = -atan2(4.0, 6.0)
	_b.add_parts(ramp, Vector3(1.2, 0.2, 7.3), Color(0.45, 0.43, 0.4))
	s.add_child(ramp)
	for x: float in [27.3, 28.7]:
		_b.box(s, Vector3(0.2, 3.6, 6.0), Vector3(x, -2.2, -39.0), Color(0.3, 0.3, 0.32))
	stairs_zone = Area3D.new()
	stairs_zone.name = "StairsBottomZone"
	stairs_zone.collision_layer = 0
	stairs_zone.collision_mask = 2
	stairs_zone.position = FarmLayout.CELLAR_STAIRS_BOTTOM + Vector3(0.0, 1.0, 1.5)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var zone_box: BoxShape3D = BoxShape3D.new()
	zone_box.size = Vector3(6.0, 2.0, 4.0)
	shape.shape = zone_box
	stairs_zone.add_child(shape)
	_b.root.add_child(stairs_zone)


## The coal chute: an open trench from the den up to the yard, with a low roof over its first 3 m
## that the farmer (and Zorka) cannot pass.
func _build_chute() -> void:
	var s: Node3D = _b.statics
	var slope: float = atan2(4.0, 8.0)
	var floor_ramp: StaticBody3D = StaticBody3D.new()
	floor_ramp.name = "ChuteFloor"
	floor_ramp.collision_layer = 1
	floor_ramp.position = Vector3(20.0, -2.1, -50.0)
	floor_ramp.rotation.z = -slope
	_b.add_parts(floor_ramp, Vector3(9.0, 0.2, 2.0), Color(0.25, 0.25, 0.27))
	s.add_child(floor_ramp)
	for z: float in [-51.1, -48.9]:
		_b.box(s, Vector3(8.0, 4.0, 0.2), Vector3(20.0, -2.0, z), Color(0.3, 0.3, 0.32))
	var roof: StaticBody3D = StaticBody3D.new()
	roof.name = "ChuteRoof"
	roof.collision_layer = 1
	roof.position = Vector3(22.5, -3.25 + 1.6, -50.0)
	roof.rotation.z = -slope
	_b.add_parts(roof, Vector3(3.4, 0.2, 2.0), Color(0.25, 0.25, 0.27))
	s.add_child(roof)


func _build_rooms() -> void:
	var none: Array[Vector2] = []
	_b.wall_z(-54.0, -30.0, 32.0, [Vector2(-38.0, -36.5)] as Array[Vector2], BASE_Y)
	_b.wall_x(24.0, 32.0, -46.0, [Vector2(27.0, 29.0)] as Array[Vector2], BASE_Y)
	_b.wall_x(32.0, 44.0, -44.0, [Vector2(37.0, 38.0)] as Array[Vector2], BASE_Y)
	cold_door = _b.door("ColdDoor", Vector3(37.0, BASE_Y, -44.0), false, 0.0, true)
	_b.wall_z(-54.0, -44.0, 40.0, [Vector2(-51.0, -50.0)] as Array[Vector2], BASE_Y)
	for at: Vector3 in [Vector3(28.0, BASE_Y + 3.0, -34.0), Vector3(28.0, BASE_Y + 3.0, -50.0), Vector3(38.0, BASE_Y + 3.0, -36.0), Vector3(36.0, BASE_Y + 3.0, -49.0), Vector3(42.0, BASE_Y + 3.0, -49.0)]:
		lamps.append(_b.light(at, Color(1.0, 0.8, 0.5), 1.4, 8.0, false))
	_b.lit_area("CellarLit", Vector3(34.0, BASE_Y + 2.0, -42.0), Vector3(20.0, 4.0, 24.0), lamps)
	# The den: a filthy mattress, the second diary and the herd ledger.
	_b.box(_b.root, Vector3(1.0, 0.3, 2.0), Vector3(26.0, BASE_Y + 0.15, -52.0), Color(0.3, 0.27, 0.22), "Mattress")
	_b.note("DiaryTwo", Vector3(25.0, BASE_Y + 0.9, -48.5), "C4_D9_TITLE", "C4_D9_TEXT")
	_b.note("HerdLedger", Vector3(30.0, BASE_Y + 1.0, -53.6), "C4_D10_TITLE", "C4_D10_TEXT")
	_b.hide_spot("DenCrawl", Vector3(30.0, BASE_Y, -50.0), PI, Vector3(1.0, 0.5, 1.6), 1, 0.3)
	# The slaughter room: hooks on a rail, a chopping block, a drain.
	_b.box(_b.root, Vector3(0.8, 0.9, 0.8), Vector3(40.0, BASE_Y + 0.45, -34.0), Color(0.35, 0.22, 0.15), "ChoppingBlock")
	_b.decor(_b.root, Vector3(10.0, 0.1, 0.1), Vector3(38.0, BASE_Y + 3.0, -40.0), Color(0.5, 0.5, 0.52), "HookRail")
	_b.decor(_b.root, Vector3(1.5, 0.02, 1.5), Vector3(38.0, BASE_Y + 0.02, -37.0), Color(0.1, 0.02, 0.02), "Drain")


func _build_cold_room() -> void:
	body = Node3D.new()
	body.name = "BekovBody"
	body.position = Vector3(36.0, BASE_Y + 2.7, -50.0)
	_b.decor(body, Vector3(0.5, 1.7, 0.35), Vector3.ZERO, Color(0.34, 0.36, 0.42), "Torso")
	_b.decor(body, Vector3(0.04, 1.2, 0.04), Vector3(0.0, 1.4, 0.0), Color(0.5, 0.5, 0.52), "Chain")
	_b.root.add_child(body)
	hoist = Hoist.new()
	hoist.name = "HoistLever"
	hoist.position = Vector3(34.0, BASE_Y + 1.3, -53.6)
	_b.add_parts(hoist, Vector3(0.3, 0.6, 0.2), Color(0.7, 0.2, 0.15))
	_b.make_interactable(hoist, "C4_PROMPT_HOIST_DEAD")
	hoist.body = body
	hoist.high_y = body.position.y
	hoist.low_y = BASE_Y + 1.0
	keys = _b.hidden_item("CarKeys", CAR_KEYS, Vector3(36.2, BASE_Y + 0.3, -49.2))
	badge = _b.hidden_item("PoliceBadge", BADGE, Vector3(35.8, BASE_Y + 0.3, -49.2))
	hoist.car_keys = keys
	hoist.badge = badge
	_b.root.add_child(hoist)


func _build_pantry() -> void:
	for z: float in [-53.0, -51.5, -48.0, -46.5]:
		_b.box(_b.root, Vector3(0.6, 1.8, 1.0), Vector3(43.5, BASE_Y + 0.9, z), Color(0.3, 0.26, 0.2))
	jacket = _b.note("ArmanJacket", Vector3(42.0, BASE_Y + 1.0, -49.0), "C4_PANTRY_TITLE", "C4_PANTRY_TEXT", "", "C4_PANTRY")
	jacket.get_node(^"Interactable").connect(&"interacted", _on_jacket)


## "That's Arman's jacket": the line is loud, a voice-sized noise for the monsters.
func _on_jacket(player: Player) -> void:
	if multiplayer.is_server():
		NoiseSystem.report(jacket.global_position, 12.0, NoiseSystem.Kind.VOICE, player.get_multiplayer_authority())
