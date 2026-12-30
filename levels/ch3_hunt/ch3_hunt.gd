extends Node3D
## Chapter 3, "The Hunt" (docs/GDD.md section 8, docs/chapters/ch3_mechanics.md): the night road on
## bikes, Arman's phone, Zorka and the bike chase, the broken bridge, the sunflower field, the
## machinery yard, the farm fence (P5) and the barn doors (P6). A graybox of boxes, built in code.

const WORLD_ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const ITEM_DIR: String = "res://game/items/data/%s.tres"
const CHAPTER: int = 3
const WATCH_AT: Vector3 = Vector3(-89.5, 0.15, -1405.0)
const PATROL_POINTS: Array[Vector2] = [
	Vector2(-100.0, -1180.0), Vector2(-30.0, -1210.0), Vector2(-120.0, -1250.0), Vector2(-50.0, -1290.0),
	Vector2(-110.0, -1330.0), Vector2(-30.0, -1345.0), Vector2(-90.0, -1385.0), Vector2(-45.0, -1420.0),
	Vector2(-100.0, -1445.0), Vector2(-70.0, -1400.0),
]
const BACKSTAGE_POINTS: Array[Vector2] = [Vector2(-160.0, -1190.0), Vector2(35.0, -1190.0), Vector2(-160.0, -1350.0), Vector2(35.0, -1350.0)]
const BOTTLE_SPOTS: Array[Vector3] = [
	Vector3(-3.0, 0.2, -66.0), Vector3(6.0, 0.2, -70.0), Vector3(-2.0, 0.2, -120.0), Vector3(2.0, 0.2, -300.0),
	Vector3(-80.0, 0.2, -1370.0), Vector3(-60.0, 0.2, -1415.0), Vector3(-108.0, 0.2, -1425.0), Vector3(-30.0, 0.2, -1440.0),
]
const STONE_SPOTS: Array[Vector3] = [
	Vector3(3.0, 0.2, -64.0), Vector3(-5.0, 0.2, -90.0), Vector3(4.0, 0.2, -200.0), Vector3(-2.0, 0.2, -330.0),
	Vector3(-100.0, 0.2, -1180.0), Vector3(-60.0, 0.2, -1180.0), Vector3(-75.0, 0.2, -1368.0), Vector3(-52.0, 0.2, -1452.0),
]
const RUSTLE_DELAY: float = 8.0
const RUSTLE_SECONDS: float = 4.0
const RUSTLE_DISTANCE: float = 12.0
const TRAMPLED_RANGE: float = 2.0

signal chapter_ending

var spawn_point: Vector3 = Ch3Layout.SPAWN

var world: Ch3World
var zorka: Ch3Zorka
var chase: Ch3Chase
var fence: Ch3Fence
var finale: Ch3Finale
var phone: WorldItem
var cutters: WorldItem
var leaves: Array[BarnDoorLeaf] = []
var guard: KeyItemGuard
var team: int = 1

var _seen_seed: int = -1
var _buzz_clock: float = 0.0
var _phone_light: OmniLight3D
var _field_clock: float = -1.0
var _rustled: bool = false
var _trampled_told: bool = false


func _ready() -> void:
	# The chase, the sunflowers and the finale are scripted: the Director must not move her about.
	if MonsterDirector.current != null:
		MonsterDirector.current.scripted = true
	team = Ch3Rules.team_size(maxi(get_tree().get_nodes_in_group(&"players").size(), Net.registry.entries.size()))
	world = Ch3World.new(self)
	world.build()
	_build_plants()
	_build_atmosphere()
	_build_markers()
	_build_items()
	_build_hide_spots()
	_build_yard()
	_build_barn()
	world.bake_navigation()
	_build_checkpoints()
	_build_monster_and_story()
	StartKit.place(self, spawn_point + Vector3(2.0, 0.0, 0.0), CHAPTER)
	_refresh_seeded()
	MapBounds.add_to(self, preload("res://levels/ch3_hunt/bounds.tres"))


func _exit_tree() -> void:
	if MonsterDirector.current != null:
		MonsterDirector.current.scripted = false
	if world != null and is_instance_valid(world.region) and world.region.is_inside_tree():
		world.restore_navigation_map()


func _process(delta: float) -> void:
	if SeedService.seed_value != _seen_seed:
		_refresh_seeded()
	_buzz_phone(delta)
	if multiplayer.is_server():
		_host_tick(delta)


# ---- building -----------------------------------------------------------------------------

func _build_plants() -> void:
	var field: ConcealVolume = ConcealVolume.new()
	field.name = "SunflowerField"
	field.size = Vector3(160.0, 2.2, 190.0)
	field.position = Vector3(-70.0, 1.1, (Ch3Layout.FIELD_NORTH_Z + Ch3Layout.FIELD_SOUTH_END_Z) / 2.0)
	add_child(field)
	world.build_sunflowers(field)
	var reeds: ConcealVolume = ConcealVolume.new()
	reeds.name = "Reeds"
	reeds.size = Vector3(40.0, 1.6, 4.0)
	reeds.position = Vector3(Ch3Layout.BRIDGE_X - 28.0, Ch3Layout.CANAL_FLOOR_Y + 0.8, Ch3Layout.CANAL_SOUTH_Z - 2.5)
	add_child(reeds)


func _build_atmosphere() -> void:
	TimeOfDay.build_night(self, TimeOfDay.Preset.ROAD_NIGHT)


func _build_markers() -> void:
	for at: Vector2 in PATROL_POINTS:
		_marker(&"patrol_points", Vector3(at.x, 0.0, at.y))
	for at: Vector2 in BACKSTAGE_POINTS:
		_marker(&"backstage_points", Vector3(at.x, 0.0, at.y))


func _marker(group: StringName, at: Vector3) -> void:
	var marker: Marker3D = Marker3D.new()
	marker.position = at
	marker.add_to_group(group)
	add_child(marker)


func _data(file: String) -> ItemData:
	return load(ITEM_DIR % file) as ItemData


func _item(node_name: String, file: String, at: Vector3) -> WorldItem:
	var item: WorldItem = WORLD_ITEM.instantiate() as WorldItem
	item.name = node_name
	item.data = _data(file)
	item.position = at
	add_child(item)
	return item


func _build_items() -> void:
	guard = KeyItemGuard.new()
	guard.name = "KeyItemGuard"
	add_child(guard)
	# Arman's phone on the road, buzzing, with a blood trail into the sunflowers.
	phone = _item("ArmanPhone", "arman_phone", Ch3Layout.PHONE_AT)
	guard.watch(phone, Ch3Layout.PHONE_AT)
	_phone_light = OmniLight3D.new()
	_phone_light.position = Ch3Layout.PHONE_AT + Vector3(0.0, 0.4, 0.0)
	_phone_light.light_color = Color(0.5, 0.7, 1.0)
	_phone_light.omni_range = 6.0
	add_child(_phone_light)
	_blood_trail()
	# The roadside stop: one battery and one firecracker set per player.
	for index: int in Ch3Rules.spare_batteries(team):
		_item("Battery%d" % index, "battery", Ch3Layout.STOP_AT + Vector3(-0.4 + 0.3 * float(index), 0.7, 0.0))
	for index: int in Ch3Rules.firecrackers(team):
		_item("Firecrackers%d" % index, "firecrackers", Ch3Layout.STOP_AT + Vector3(-0.4 + 0.3 * float(index), 0.7, 0.25))
	for index: int in BOTTLE_SPOTS.size():
		_item("Bottle%d" % index, "bottle", BOTTLE_SPOTS[index])
		_item("Stone%d" % index, "stone", STONE_SPOTS[index])
	# The yard: the watch on the cab step, flares found, the cutters in a toolbox.
	var watch: WorldItem = _item("Wristwatch", "wristwatch", WATCH_AT)
	guard.watch(watch, WATCH_AT)
	for index: int in Ch3Rules.found_flares(team):
		_item("FoundFlare%d" % index, "flare_round", Ch3Layout.FLARE_CRATE + Vector3(-0.4 + 0.4 * float(index), 0.7, 0.0))
	# [SHOULD] hand flares (GDD 10): lit and thrown, 60 s of light that keeps the cow away.
	for index: int in 2:
		_item("HandFlare%d" % index, "hand_flare", Ch3Layout.FLARE_CRATE + Vector3(0.6 + 0.3 * float(index), 0.7, 0.4))
	cutters = _item("WireCutters", "wire_cutters", Ch3Layout.TOOLBOX_SPOTS[0] + Vector3(0.0, 0.6, 0.0))


func _blood_trail() -> void:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = Color(0.3, 0.02, 0.02)
	var from: Vector3 = Vector3(Ch3Layout.PHONE_AT.x + 1.0, 0.0, Ch3Layout.PHONE_AT.z - 0.5)
	for index: int in 12:
		var drop: MeshInstance3D = MeshInstance3D.new()
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3(0.5, 0.02, 0.5)
		mesh.material = paint
		drop.mesh = mesh
		var along: float = float(index) / 11.0
		drop.position = from.lerp(Ch3Layout.BLOOD_END, along) + Vector3(0.0, 0.03, 0.0)
		add_child(drop)


func _build_hide_spots() -> void:
	# Under the broken bridge (2), facing the canal; and the combine's cab (2).
	_hide_spot("BridgeSpot", Vector3(Ch3Layout.BRIDGE_X - 3.0, Ch3Layout.CANAL_FLOOR_Y, Ch3Layout.CANAL_NORTH_Z + 1.2), PI, Vector3(2.4, 1.5, 1.6), 1.2)
	_hide_spot("CombineCab", Vector3(-91.5, 0.0, -1405.0), -PI / 2.0, Vector3(1.6, 1.7, 2.4), 1.5)


func _hide_spot(node_name: String, at: Vector3, yaw: float, size: Vector3, eye: float) -> void:
	var spot: HideSpot = HideSpot.new()
	spot.name = node_name
	spot.position = at
	spot.rotation.y = yaw
	spot.size = size
	spot.capacity = 2
	spot.eye_height = eye
	var interactable: Interactable = Interactable.new()
	interactable.name = "Interactable"
	spot.add_child(interactable)
	add_child(spot)


func _build_yard() -> void:
	var horn: TractorHorn = TractorHorn.new()
	horn.name = "TractorHorn"
	horn.collision_layer = 1
	horn.position = Ch3Layout.HORN_AT + Vector3(0.0, 1.4, 1.9)
	Ch3World.add_box_shape(horn, Vector3(0.5, 0.4, 0.4))
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.5, 0.4, 0.4)
	box.material = world.paint(Color(0.8, 0.7, 0.1))
	mesh.mesh = box
	horn.add_child(mesh)
	add_child(horn)
	fence = Ch3Fence.new()
	fence.name = "Fence"
	add_child(fence)
	# The boost wall is no way through for her: a copy of it in what the navigation mesh sees, a bit lower
	# than the wall so that the climb ray still hits the wall first.
	world.solid(world.statics, Vector3(3.0, 1.9, 0.5), Vector3(Ch3Layout.BOOST_X, 0.95, Ch3Layout.FENCE_Z), Color.BLACK, false)


func _build_barn() -> void:
	for side: float in [1.0, -1.0]:
		var leaf: BarnDoorLeaf = BarnDoorLeaf.new()
		leaf.name = "LeafL" if side > 0.0 else "LeafR"
		leaf.side = side
		leaf.position = Vector3(Ch3Layout.BARN_X - side * Ch3Layout.DOOR_HALF_GAP, 0.0, Ch3Layout.BARN_FRONT_Z)
		add_child(leaf)
		leaves.append(leaf)
	for index: int in 3:
		var cow: HerdCow = HerdCow.new()
		cow.name = "BarnCow%d" % index
		cow.position = Vector3(Ch3Layout.BARN_X + 11.0, 0.0, -1528.0 - 8.0 * float(index))
		cow.rotation.y = PI / 2.0
		add_child(cow)


func _build_checkpoints() -> void:
	var index: int = Chapters.level_index(CHAPTER)
	_checkpoint("Checkpoint0", "cp3_0", index, Vector3(1.5, 0.0, 0.0), Vector3(10.0, 3.0, 6.0))
	_checkpoint("Checkpoint1", "cp3_1", index, Vector3(Ch3Layout.BRIDGE_X, Ch3Layout.CANAL_FLOOR_Y + 0.1, Ch3Layout.CANAL_SOUTH_Z - 3.0), Vector3(10.0, 3.0, 6.0))
	_checkpoint("Checkpoint2", "cp3_2", index, Ch3Layout.YARD_ENTRANCE, Vector3(14.0, 3.0, 3.0))


func _checkpoint(node_name: String, id: String, level_index: int, at: Vector3, size: Vector3) -> void:
	var checkpoint: Checkpoint = Checkpoint.new()
	checkpoint.name = node_name
	checkpoint.checkpoint_id = id
	checkpoint.level_index = level_index
	checkpoint.size = size
	checkpoint.position = at
	add_child(checkpoint)


func _build_monster_and_story() -> void:
	zorka = Ch3Zorka.new()
	zorka.name = "Zorka"
	add_child(zorka)
	zorka.hold_at(Ch3Layout.ZORKA_START, PI)
	chase = Ch3Chase.new()
	chase.name = "Chase"
	chase.zorka = zorka
	add_child(chase)
	chase.setup(self, team)
	chase.stage_changed.connect(_on_stage_changed)
	finale = Ch3Finale.new()
	finale.name = "Finale"
	add_child(finale)
	finale.setup(zorka, chase, leaves)
	finale.completed.connect(func() -> void: chapter_ending.emit())
	if ChapterDirector.current != null:
		ChapterDirector.current.evidence_changed.connect(_on_evidence_changed)
	if CheckpointService.current != null:
		CheckpointService.current.reached.connect(_on_checkpoint_reached)


# ---- the rules that follow the seed ----------------------------------------------------------

## The wire cutters are in one of the two toolboxes, by the seed (it may arrive after the level).
func _refresh_seeded() -> void:
	_seen_seed = SeedService.seed_value
	var spot: Vector3 = Ch3Layout.TOOLBOX_SPOTS[Ch3Rules.toolbox_spot(_seen_seed)] + Vector3(0.0, 0.6, 0.0)
	if cutters.state == WorldItem.State.IN_WORLD and not cutters.get_meta(&"touched", false):
		cutters.global_position = spot
	guard.watch(cutters, spot)


# ---- story, host ---------------------------------------------------------------------------------

func _on_stage_changed(stage: Ch3Rules.Stage) -> void:
	if not multiplayer.is_server() or Notebook.current == null:
		return
	if stage == Ch3Rules.Stage.FIELD:
		Notebook.current.set_objective("C3_OBJ_FIELD")
		if _field_clock < 0.0:
			_field_clock = 0.0


func _on_checkpoint_reached(id: String) -> void:
	if multiplayer.is_server() and id == "cp3_2" and Notebook.current != null:
		Notebook.current.set_objective("C3_OBJ_YARD")


func _on_evidence_changed() -> void:
	if not multiplayer.is_server() or not chase.has_phone():
		return
	var near: Player = _nearest_player(Ch3Layout.PHONE_AT)
	if near != null and DialogueDirector.current != null:
		DialogueDirector.current.bark("C3_BARK_ARMAN_PHONE", near)
	if Notebook.current != null and chase.stage == Ch3Rules.Stage.ROAD:
		Notebook.current.set_objective("C3_OBJ_RIDE")


func _nearest_player(at: Vector3) -> Player:
	var best: Player
	var best_gap: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var gap: float = (node as Node3D).global_position.distance_to(at)
		if gap < best_gap:
			best_gap = gap
			best = node as Player
	return best


func _host_tick(delta: float) -> void:
	if cutters.state != WorldItem.State.IN_WORLD:
		cutters.set_meta(&"touched", true)
	if not _trampled_told:
		var near: Player = _nearest_player(Ch3Layout.BLOOD_END)
		if near != null and near.global_position.distance_to(Ch3Layout.BLOOD_END) <= TRAMPLED_RANGE:
			_trampled_told = true
			near.show_message("C3_MSG_TRAMPLED")
	if _field_clock >= 0.0 and not _rustled:
		_field_clock += delta
		if _field_clock >= RUSTLE_DELAY:
			_rustled = true
			_start_rustle()


## The scare of the sunflower field: stalks rustle in a line towards the nearest player, then stop.
func _start_rustle() -> void:
	var target: Player = _nearest_player(Ch3Layout.YARD_ENTRANCE)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player.global_position.z < Ch3Layout.FIELD_NORTH_Z and player.global_position.z > Ch3Layout.FIELD_SOUTH_END_Z:
			target = player
			break
	if target == null:
		return
	var direction: Vector3 = Vector3(0.7, 0.0, -0.7).normalized()
	var start: Vector3 = target.global_position - direction * RUSTLE_DISTANCE
	_rustle.rpc(start, target.global_position - direction * 3.0)
	target.show_message("C3_MSG_RUSTLE")


## STUB: the rustle is a row of soft clicks (no foliage recording yet).
@rpc("authority", "call_local", "reliable")
func _rustle(from: Vector3, to: Vector3) -> void:
	var steps: int = 12
	for step: int in steps:
		var at: Vector3 = from.lerp(to, float(step) / float(steps - 1))
		get_tree().create_timer(RUSTLE_SECONDS * float(step) / float(steps), false).timeout.connect(
			func() -> void: Sfx.play_at(self, "click", at + Vector3.UP * 0.5, -8.0, 0.6, 25.0)
		)


## The phone buzzes until somebody picks it up: a click and a pulse of blue light.
func _buzz_phone(delta: float) -> void:
	var lying: bool = phone.state == WorldItem.State.IN_WORLD
	_phone_light.visible = lying
	if not lying:
		return
	_buzz_clock -= delta
	_phone_light.light_energy = 0.6 + 0.6 * sin(GameClock.msec() / 90.0)
	if _buzz_clock <= 0.0:
		_buzz_clock = 1.4
		Sfx.play_at(self, "click", phone.global_position, -2.0, 0.5, 40.0)
