extends Node3D
## The vertical slice "The Barn - East Wing" (docs/GDD.md section 17.3), built in code as a
## graybox: yard, barn with six stalls, milking room (ear-tag puzzle P7), hayloft (ladder puzzle
## P8), office with the fuse box (simplified P11) and the barn gate. Two fuses in the box = power
## on = the gate opens; walking out through it wins. Z grows to the south; the players start in the
## south yard, the open far-end doorway of the barn faces them.

const WORLD_ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const DOOR: PackedScene = preload("res://game/interaction/door.tscn")
const FUSE: ItemData = preload("res://game/items/data/fuse.tres")
const LADDER: ItemData = preload("res://game/items/data/ladder.tres")
const THICK: float = 0.4
const HEIGHT: float = 5.0
const LOFT_TOP: float = 2.6
## The name this level is known by in the profile.
const LEVEL_ID: String = "barn_east"
const COW_NAMES: Array[String] = ["Malinka", "Zvezda", "Romashka", "Buryonka", "Dymka", "Pestraya"]
const COW_Z: Array[float] = [-2.0, -6.0, -10.0, -14.0, -18.0, -22.0]
const FUSE_B_SPOTS: Array[Vector3] = [Vector3(-12.0, 2.8, -28.0), Vector3(-9.0, 2.8, -25.0), Vector3(-12.0, 2.8, -22.5)]
const GATE_RISE: float = 4.6
const TANK_PUZZLE: StringName = &"barn_tank"
const FUSE_SPOT_PUZZLE: StringName = &"barn_fuse_b"
const WIN_DELAY: float = 0.5

signal power_changed(is_on: bool)
signal won

## The music director plays the echoing hall ambience only in levels that say so.
var ambience_hall: bool = true
var is_powered: bool = false
var has_won: bool = false

var _cows: Array[HerdCow] = []
var _board: NoteSheet
var _lock: CodeLock
var _fuse_box: ItemSocket
var _ladder_spot: ItemSocket
var _ramp: StaticBody3D
var _gate: StaticBody3D
var _fuse_b: WorldItem
var _lamps: Array[OmniLight3D] = []
var _seen_seed: int = -1
var _overlay: Label
var _start_clock: float = 0.0
var _wall_material: StandardMaterial3D = StandardMaterial3D.new()
var _region: NavigationRegion3D
var _statics: Node3D


## The cows whose ear tags make the milk-tank code, in order: three different cows by the seed.
static func chosen_cows(seed_value: int) -> Array[int]:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = seed_value * 7919 + "barn_cows".hash()
	var pool: Array[int] = [0, 1, 2, 3, 4, 5]
	var picked: Array[int] = []
	for i: int in 3:
		picked.append(pool.pop_at(random.randi_range(0, pool.size() - 1)))
	return picked


## The ear tag of each of the six cows: the chosen ones carry the code's digits in order.
static func ear_tags(seed_value: int) -> Array[int]:
	var code: String = SeedService.code_for(TANK_PUZZLE, 3, seed_value)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = seed_value * 104729 + "barn_tags".hash()
	var tags: Array[int] = []
	for i: int in 6:
		tags.append(random.randi_range(0, 9))
	var chosen: Array[int] = chosen_cows(seed_value)
	for i: int in 3:
		tags[chosen[i]] = int(code[i])
	return tags


## Which of the three hayloft spots holds the second fuse.
static func fuse_spot(seed_value: int) -> int:
	return int(SeedService.code_for(FUSE_SPOT_PUZZLE, 1, seed_value)) % FUSE_B_SPOTS.size()


func _ready() -> void:
	_wall_material.albedo_color = Color(0.42, 0.38, 0.33)
	_statics = Node3D.new()
	_region = NavigationRegion3D.new()
	add_child(_region)
	_region.add_child(_statics)
	_build_world()
	_bake_navigation()
	_build_ramp()
	_build_interactives()
	_build_monsters()
	_build_atmosphere()
	add_child(RoomReverb.new())
	_refresh_seeded()
	_build_overlay()
	_start_clock = Time.get_ticks_msec() / 1000.0
	MapBounds.add_to(self, preload("res://levels/barn_east/bounds.tres"))
	if multiplayer.is_server():
		_announce_objective.call_deferred()


func _process(_delta: float) -> void:
	if SeedService.seed_value != _seen_seed:
		_refresh_seeded()


func _announce_objective() -> void:
	if Notebook.current != null and Notebook.current.objective_key == "":
		Notebook.current.set_objective("OBJ_BARN_FUSES")


# ---- the world ----------------------------------------------------------------------------

func _build_world() -> void:
	_box(_statics, Vector3(80.0, 1.0, 75.0), Vector3(0.0, -0.5, -7.5), Color(0.3, 0.32, 0.26))
	# The yard fence.
	_wall_x(-40.0, 40.0, 30.0, [])
	_wall_x(-40.0, 40.0, -45.0, [])
	_wall_z(-45.0, 30.0, -40.0, [])
	_wall_z(-45.0, 30.0, 40.0, [])
	# The barn: the south end is the open far-end doorway, 2.4 m wide for her; the north end is the gate.
	_wall_x(-14.0, 14.0, 0.0, [Vector2(-1.2, 1.2)])
	_wall_x(-14.0, 14.0, -30.0, [Vector2(-2.0, 2.0)])
	_wall_z(-30.0, 0.0, -14.0, [])
	_wall_z(-30.0, 0.0, 14.0, [])
	# The milking room (east, south half) and the office (east, north half), 1 m doors.
	_wall_z(-30.0, 0.0, 6.0, [Vector2(-9.0, -8.0), Vector2(-22.0, -21.0)])
	_wall_x(6.0, 14.0, -16.0, [])
	# The fuse niche in the milking room: a 1 m recess closed by a locked door.
	_wall_x(12.5, 14.0, -3.0, [])
	_wall_x(12.5, 14.0, -4.0, [])
	# The stalls: low partitions, and the hayloft above the northern two.
	for z: float in [-4.0, -8.0, -12.0, -16.0, -20.0]:
		_box(_statics, Vector3(6.0, 1.2, 0.2), Vector3(-11.0, 0.6, z), Color(0.4, 0.3, 0.2))
	_box(_statics, Vector3(8.0, 0.3, 9.5), Vector3(-10.0, LOFT_TOP - 0.15, -25.25), Color(0.5, 0.4, 0.25))
	_box(_statics, Vector3(8.0, 0.9, 0.2), Vector3(-10.0, LOFT_TOP + 0.45, -30.1 + 0.4), Color(0.5, 0.4, 0.25))
	# Hayloft posts.
	for z: float in [-30.0, -20.5]:
		_box(_statics, Vector3(0.3, LOFT_TOP, 0.3), Vector3(-6.2, LOFT_TOP / 2.0, z + 0.2), Color(0.35, 0.27, 0.18))


func _bake_navigation() -> void:
	var mesh: NavigationMesh = NavigationMesh.new()
	mesh.agent_radius = 0.7
	mesh.agent_height = 1.9
	mesh.cell_height = 0.25
	mesh.cell_size = 0.35
	mesh.agent_max_climb = 0.3
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	_region.navigation_mesh = mesh
	_region.bake_navigation_mesh(false)


## The ladder against the loft is a ramp that appears when it is placed, after the
## navigation mesh is baked: she cannot climb it (docs/GDD.md section 9.2).
func _build_ramp() -> void:
	_ramp = StaticBody3D.new()
	_ramp.name = "LadderRamp"
	_ramp.collision_layer = 0
	_ramp.visible = false
	var length: float = Vector2(3.5, LOFT_TOP).length()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(length, 0.15, 1.2)
	shape.shape = box
	_ramp.add_child(shape)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = box.size
	mesh.mesh = box_mesh
	mesh.material_override = _material(Color(0.45, 0.32, 0.18))
	_ramp.add_child(mesh)
	_ramp.position = Vector3(-4.25, LOFT_TOP / 2.0, -25.0)
	# The foot is in the aisle to the east and the top meets the loft to the west.
	_ramp.rotation.z = -atan2(LOFT_TOP, 3.5)
	add_child(_ramp)


# ---- things to use ------------------------------------------------------------------------

func _build_interactives() -> void:
	# Doors of the milking room, the office and the fuse niche.
	var milking_door: Door = _door("MilkingDoor", Vector3(6.0, 0.0, -8.0), false)
	var office_door: Door = _door("OfficeDoor", Vector3(6.0, 0.0, -21.0), false)
	var niche_door: Door = _door("NicheDoor", Vector3(12.5, 0.0, -3.0), true)
	# P7: the milk tank's valve lock; its code is the ear tags of the cows on the board.
	_lock = CodeLock.new()
	_lock.name = "TankLock"
	_lock.puzzle_id = TANK_PUZZLE
	_lock.digits = 3
	_lock.door = niche_door
	_lock.hint_keys = PackedStringArray(["HINT_BARN_1", "HINT_BARN_2", "HINT_BARN_3"])
	_lock.position = Vector3(12.3, 1.3, -1.6)
	_add_body_parts(_lock, Vector3(0.4, 0.6, 0.2), Color(0.2, 0.5, 0.6))
	_add_interactable(_lock)
	add_child(_lock)
	_board = NoteSheet.new()
	_board.name = "MilkBoard"
	_board.title_key = "DOC_MILK_TITLE"
	_board.text_key = "DOC_MILK_TEXT"
	_board.objective_key = "OBJ_BARN_TAGS"
	_board.position = Vector3(6.3, 1.4, -4.0)
	_add_body_parts(_board, Vector3(0.1, 0.7, 1.0), Color(0.85, 0.85, 0.75))
	_add_interactable(_board)
	add_child(_board)
	# Fuse A sits in the niche.
	_item("FuseA", FUSE, Vector3(13.0, 0.3, -3.5))
	# P8: the ladder lies in the west corridor; its place is at the foot of the loft.
	_item("Ladder", LADDER, Vector3(-4.0, 0.3, -12.0))
	_ladder_spot = ItemSocket.new()
	_ladder_spot.name = "LadderSpot"
	_ladder_spot.accepts = LADDER
	_ladder_spot.needed = 1
	_ladder_spot.prompt_key = "PROMPT_PLACE_LADDER"
	_ladder_spot.missing_key = "MSG_NEED_LADDER"
	_ladder_spot.position = Vector3(-2.4, 0.5, -26.2)
	_add_body_parts(_ladder_spot, Vector3(0.3, 1.0, 0.3), Color(0.6, 0.45, 0.2))
	add_child(_ladder_spot)
	_ladder_spot.placed_changed.connect(_on_ladder_changed)
	_fuse_b = _item("FuseB", FUSE, FUSE_B_SPOTS[0])
	# The fuse box in the office and the gate.
	_fuse_box = ItemSocket.new()
	_fuse_box.name = "FuseBox"
	_fuse_box.accepts = FUSE
	_fuse_box.needed = 2
	_fuse_box.prompt_key = "PROMPT_INSERT_FUSE"
	_fuse_box.missing_key = "MSG_NEED_FUSE"
	_fuse_box.position = Vector3(13.7, 1.4, -24.0)
	_add_body_parts(_fuse_box, Vector3(0.3, 0.8, 0.6), Color(0.35, 0.4, 0.35))
	add_child(_fuse_box)
	_fuse_box.placed_changed.connect(_on_fuses_changed)
	_gate = StaticBody3D.new()
	_gate.name = "BarnGate"
	_gate.collision_layer = 1
	_gate.position = Vector3(0.0, HEIGHT / 2.0 - 0.4, -30.0)
	_add_body_parts(_gate, Vector3(4.0, 4.2, 0.4), Color(0.4, 0.28, 0.16))
	add_child(_gate)
	# Things to throw and the flare pistol.
	for i: int in 2:
		_item("Bottle%d" % (i + 1), load("res://game/items/data/bottle.tres") as ItemData, Vector3(-3.0 + i * 0.5, 0.2, 4.0))
	_item("Firecrackers", load("res://game/items/data/firecrackers.tres") as ItemData, Vector3(3.0, 0.2, 4.0))
	_item("FlarePistol", load("res://game/items/data/flare_pistol.tres") as ItemData, Vector3(9.0, 0.3, -27.0))
	_item("Flare1", load("res://game/items/data/flare_round.tres") as ItemData, Vector3(9.5, 0.3, -27.0))
	_item("Flare2", load("res://game/items/data/flare_round.tres") as ItemData, Vector3(10.0, 0.3, -27.0))
	# Hiding places: a locker in the office, a hay pile in the loft, a bed of straw in a stall.
	_hide_spot("OfficeLocker", Vector3(8.0, 0.0, -29.4), 0.0, Vector3(0.9, 1.9, 0.9), 1, 1.55)
	_hide_spot("LoftHay", Vector3(-11.0, LOFT_TOP, -29.0), 0.0, Vector3(1.6, 0.9, 1.4), 2, 0.7)
	_hide_spot("StrawBed", Vector3(-12.5, 0.0, -17.0), -PI / 2.0, Vector3(1.0, 0.55, 1.8), 1, 0.35)
	# The first checkpoint, in the aisle (CP4.1).
	var checkpoint: Checkpoint = Checkpoint.new()
	checkpoint.name = "Checkpoint1"
	checkpoint.checkpoint_id = "cp4_1"
	checkpoint.level_index = 3
	checkpoint.size = Vector3(4.0, 2.0, 2.0)
	checkpoint.position = Vector3(0.0, 0.0, -10.0)
	add_child(checkpoint)
	# The exit beyond the gate.
	var exit_zone: Area3D = Area3D.new()
	exit_zone.name = "Exit"
	exit_zone.collision_layer = 0
	exit_zone.collision_mask = 2
	exit_zone.position = Vector3(0.0, 1.0, -35.0)
	var exit_shape: CollisionShape3D = CollisionShape3D.new()
	var exit_box: BoxShape3D = BoxShape3D.new()
	exit_box.size = Vector3(8.0, 3.0, 6.0)
	exit_shape.shape = exit_box
	exit_zone.add_child(exit_shape)
	add_child(exit_zone)
	exit_zone.body_entered.connect(_on_exit_entered)


func _build_monsters() -> void:
	for i: int in 6:
		var cow: HerdCow = HerdCow.new()
		cow.name = "Cow%d" % i
		cow.position = Vector3(-11.0, 0.0, COW_Z[i])
		cow.rotation.y = -PI / 2.0
		add_child(cow)
		_cows.append(cow)
	for at: Vector2 in [Vector2(-25.0, 15.0), Vector2(25.0, 15.0), Vector2(0.0, 18.0), Vector2(-28.0, -20.0), Vector2(28.0, -20.0), Vector2(0.0, -8.0), Vector2(0.0, -24.0)]:
		_marker(&"patrol_points", at)
	for at: Vector2 in [Vector2(-36.0, 26.0), Vector2(36.0, 26.0), Vector2(0.0, -42.0)]:
		_marker(&"backstage_points", at)
	var zorka: Zorka = Zorka.new()
	zorka.name = "Zorka"
	zorka.position = Vector3(26.0, 0.0, 16.0)
	add_child(zorka)


func _build_atmosphere() -> void:
	# Dust hangs in the aisle, which the flashlight beam picks out.
	var dust: CPUParticles3D = Vfx.dust(self, Vector3(10.0, 1.5, 18.0), 90)
	dust.position = Vector3(0.0, 1.8, -25.0)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.03, 0.04, 0.07)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.25, 0.28, 0.4)
	environment.ambient_light_energy = 0.3
	# Thin cold mist that swallows the far end of the yard and the barn, as in old games.
	environment.fog_enabled = Settings.fog_enabled()
	environment.fog_light_color = Color(0.05, 0.065, 0.1)
	environment.fog_density = 0.03
	environment.fog_aerial_perspective = 0.0
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-50.0, 20.0, 0.0)
	moon.light_energy = 0.08
	moon.light_color = Color(0.6, 0.7, 1.0)
	add_child(moon)
	# Barn lamps: dead until the power is on.
	for at: Vector3 in [Vector3(0.0, 3.5, -4.0), Vector3(0.0, 3.5, -14.0), Vector3(0.0, 3.5, -24.0), Vector3(10.0, 3.0, -8.0), Vector3(10.0, 3.0, -23.0)]:
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.position = at
		lamp.omni_range = 9.0
		lamp.light_energy = 1.6
		lamp.light_color = Color(1.0, 0.85, 0.6)
		lamp.visible = false
		add_child(lamp)
		_lamps.append(lamp)


# ---- the rules ----------------------------------------------------------------------------

## The ear tags, the milk board, the hayloft fuse: all follow the seed, which may arrive after the level.
func _refresh_seeded() -> void:
	_seen_seed = SeedService.seed_value
	var tags: Array[int] = ear_tags(_seen_seed)
	for i: int in 6:
		_cows[i].ear_tag = tags[i]
	var chosen: Array[int] = chosen_cows(_seen_seed)
	_board.extra_codes = {
		"a": COW_NAMES[chosen[0]], "b": COW_NAMES[chosen[1]], "c": COW_NAMES[chosen[2]],
	}
	# Everybody puts the second fuse at the seed's spot; nobody has touched it yet.
	if _fuse_b.state == WorldItem.State.IN_WORLD and not _fuse_b.get_meta(&"moved", false):
		_fuse_b.global_position = FUSE_B_SPOTS[fuse_spot(_seen_seed)]
		_fuse_b.set_meta(&"moved", true)


func _on_ladder_changed(count: int) -> void:
	_ramp.collision_layer = 1 if count >= 1 else 0
	_ramp.visible = count >= 1


func _on_fuses_changed(count: int) -> void:
	var on: bool = count >= 2
	if on == is_powered:
		return
	is_powered = on
	for lamp: OmniLight3D in _lamps:
		lamp.visible = on
	create_tween().tween_property(_gate, "position:y", HEIGHT / 2.0 - 0.4 + (GATE_RISE if on else 0.0), 2.5)
	_gate.collision_layer = 1
	power_changed.emit(on)
	if on and multiplayer.is_server():
		for node: Node in get_tree().get_nodes_in_group(&"players"):
			(node as Player).show_message("MSG_POWER_ON")


func _on_exit_entered(body: Node3D) -> void:
	if multiplayer.is_server() and body is Player and is_powered and not has_won:
		var seconds: int = int(CheckpointService.current.play_seconds) if CheckpointService.current != null else 0
		_apply_win.rpc(seconds)


@rpc("authority", "call_local", "reliable")
func _apply_win(play_seconds: int) -> void:
	has_won = true
	_remember_escape(play_seconds)
	_overlay.text = tr("SLICE_WIN") % [play_seconds / 60, play_seconds % 60]
	_overlay.modulate.a = 0.0
	_overlay.visible = true
	create_tween().tween_property(_overlay, "modulate:a", 1.0, 1.5)
	won.emit()


## Each player keeps their own profile and their own achievements.
func _remember_escape(play_seconds: int) -> void:
	var first: bool = Profile.new().record_win(LEVEL_ID, play_seconds)
	for achievement: String in Achievements.for_escape(LEVEL_ID, first):
		Achievements.unlock(Net.steam, achievement)


# ---- start card ---------------------------------------------------------------------------

func _build_overlay() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_overlay = Label.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_overlay.add_theme_font_size_override(&"font_size", 26)
	_overlay.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.text = tr("SLICE_TITLE")
	layer.add_child(_overlay)
	var fade: Tween = create_tween()
	fade.tween_interval(3.5)
	fade.tween_property(_overlay, "modulate:a", 0.0, 1.5)
	fade.tween_callback(func() -> void: if not has_won: _overlay.visible = false)


# ---- building helpers ---------------------------------------------------------------------

func _material(colour: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	return material


func _box(parent: Node, size: Vector3, at: Vector3, colour: Color) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.position = at
	_add_body_parts(body, size, colour)
	parent.add_child(body)
	return body


func _add_body_parts(body: Node3D, size: Vector3, colour: Color) -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.name = "Shape"
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = "Mesh"
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.material_override = _material(colour)
	body.add_child(mesh)


## A wall along X at this z, with full-height gaps given as [from, to] in x.
func _wall_x(x0: float, x1: float, z: float, gaps: Array[Vector2]) -> void:
	for piece: Vector2 in _pieces(x0, x1, gaps):
		_box(_statics, Vector3(piece.y - piece.x, HEIGHT, THICK), Vector3((piece.x + piece.y) / 2.0, HEIGHT / 2.0, z), _wall_material.albedo_color)


## A wall along Z at this x, with gaps given as [from, to] in z.
func _wall_z(z0: float, z1: float, x: float, gaps: Array[Vector2]) -> void:
	for piece: Vector2 in _pieces(z0, z1, gaps):
		_box(_statics, Vector3(THICK, HEIGHT, piece.y - piece.x), Vector3(x, HEIGHT / 2.0, (piece.x + piece.y) / 2.0), _wall_material.albedo_color)


static func _pieces(from: float, to: float, gaps: Array[Vector2]) -> Array[Vector2]:
	var pieces: Array[Vector2] = []
	var cursor: float = from
	var sorted: Array[Vector2] = gaps.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for gap: Vector2 in sorted:
		if gap.x > cursor:
			pieces.append(Vector2(cursor, gap.x))
		cursor = gap.y
	if cursor < to:
		pieces.append(Vector2(cursor, to))
	return pieces


func _door(node_name: String, at: Vector3, locked: bool) -> Door:
	var door: Door = DOOR.instantiate() as Door
	door.name = node_name
	door.is_locked = locked
	# The locked door here is the fuse niche puzzle: the farmer must not bypass it.
	door.breakable_by_monsters = false
	door.position = at
	# Turned before it enters the tree: a door takes its closed angle from where it stands then.
	door.rotation_degrees.y = 90.0
	add_child(door)
	return door


func _item(node_name: String, data: ItemData, at: Vector3) -> WorldItem:
	var item: WorldItem = WORLD_ITEM.instantiate() as WorldItem
	item.name = node_name
	item.data = data
	item.position = at
	add_child(item)
	return item


func _hide_spot(node_name: String, at: Vector3, yaw: float, size: Vector3, capacity: int, eye: float) -> void:
	var spot: HideSpot = HideSpot.new()
	spot.name = node_name
	spot.position = at
	spot.rotation.y = yaw
	spot.size = size
	spot.capacity = capacity
	spot.eye_height = eye
	var interactable: Interactable = Interactable.new()
	interactable.name = "Interactable"
	spot.add_child(interactable)
	add_child(spot)


func _add_interactable(body: Node) -> void:
	var interactable: Interactable = Interactable.new()
	interactable.name = "Interactable"
	body.add_child(interactable)


func _marker(group: StringName, at: Vector2) -> void:
	var marker: Marker3D = Marker3D.new()
	marker.position = Vector3(at.x, 0.0, at.y)
	marker.add_to_group(group)
	add_child(marker)
