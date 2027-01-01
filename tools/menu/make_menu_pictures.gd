extends Node3D
## Takes the pictures behind the main menu and the lobby (ui/stage) out of the real levels, at the size of the world's small
## picture, before the last step of the look (psx_post). For each place the picture itself and the same a few moments later;
## `python tools/menu/cut_menu_pictures.py` keeps what moves. Not shipped.
##   godot --path . --fixed-fps 30 --resolution 860x400 res://tools/menu/make_menu_pictures.tscn -- OUT_FOLDER sunset night tree farm camera riders

## As MenuStage.PICTURE: wider than 16:9 and higher.
const SIZE: Vector2i = Vector2i(860, 400)
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const CAMCORDER: PackedScene = preload("res://game/evidence/camcorder_model.tscn")
## Moments of a place, so many frames apart.
const MOMENTS: int = 6
const APART: int = 6
## Under the bridge: the eye and what it looks at, from where the chapter begins.
const EYE: Vector3 = Vector3(-0.8, 1.9, -4.2)
const LOOKS_AT: Vector3 = Vector3(10.2, 0.3, 4.4)
const ANGLE: float = 60.0
## The low wall along the river, from there: how far to the right it is at z = 0, and how much further with each metre of z.
const WALL_AT: float = 7.0
const WALL_RUNS: float = 0.333
## The bikes lean on it: the first one's z, one step to the next, how far before the middle of the wall they stand.
const FIRST_BIKE: float = -4.1
const NEXT_BIKE: float = 0.85
const BEFORE_WALL: float = 1.3
## The one lamp of the night, and how high it burns.
const LAMP: Vector3 = Vector3(5.2, 0.05, -1.6)
const LAMP_HIGH: float = 3.2
## Where each of the four stops: from the eye, the angle off the way to the river (radians) and how far (metres). From how far they
## come, how fast, how hard they brake, and one picture in so many frames; right of this pixel the camcorder is before them.
const PLACES: Array[Vector2] = [Vector2(0.03, 4.9), Vector2(0.152, 5.6), Vector2(0.286, 4.9), Vector2(0.433, 5.6)]
const ROLLS_FROM: float = 8.0
const ROLLS_AT: float = 4.2
const BRAKES: float = 2.2
const EVERY: int = 3
const IN_SIGHT: float = 440.0
## The layer a friend is alone on for a moment.
const ALONE: int = 1 << 12
const TREE_EYE: Vector3 = Vector3(170.6, 5.45, -7.4)
const TREE_LOOKS_AT: Vector3 = Vector3(170.4, 5.9, 8.0)
const TREE_BIKES: Array[Vector3] = [Vector3(174.0, 4.7, -2.8), Vector3(173.7, 4.7, -1.7), Vector3(172.5, 4.7, -2.4), Vector3(172.15, 4.7, -1.2)]
const FARM_EYE: Vector3 = Vector3(-20.0, 2.6, 20.0)
const FARM_LOOKS_AT: Vector3 = Vector3(40.0, 3.4, 26.0)
const LEANS: float = 11.0
## The flip screen in the picture (pixels), and the angle the camcorder is drawn with.
const GLASS: Rect2 = Rect2(484.0, 84.0, 248.0, 186.0)
const LENS: float = 14.0

var _out: String
var _eye: Camera3D
var _level: Node3D
var _look: float = 0.0
var _nothing: Environment = Environment.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().unfocusable = true
	_nothing.background_mode = Environment.BG_COLOR
	_nothing.background_color = Color(0.0, 1.0, 0.0)
	_eye = Camera3D.new()
	_eye.fov = ANGLE
	add_child(_eye)
	for place: String in args.slice(1):
		await call(StringName(place))
	get_tree().quit()


func _wait(frames: int) -> void:
	for frame: int in frames:
		await get_tree().process_frame


func _shot(called: String, view: Viewport = null) -> void:
	await RenderingServer.frame_post_draw
	(view if view != null else get_viewport()).get_texture().get_image().save_png("%s/%s.png" % [_out, called])


func _moments(called: String) -> void:
	for moment: int in MOMENTS:
		await _shot("%s_%d" % [called, moment])
		await _wait(APART)


func _open(path: String) -> void:
	if _level != null:
		remove_child(_level)
		_level.free()
	_level = (load(path) as PackedScene).instantiate() as Node3D
	_level.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_level)
	PsxMaterial.apply_to(_level)
	(_level.get(&"story") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	for layer: Node in _level.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	for body: Node in _level.find_children("*", "Vehicle", true, false):
		(body as Node3D).visible = false
		body.process_mode = Node.PROCESS_MODE_DISABLED
	for friend: Node in get_tree().get_nodes_in_group(RoadFriend.GROUP):
		(friend as Node3D).visible = false
		friend.process_mode = Node.PROCESS_MODE_DISABLED
		var parked: Node3D = friend.get_parent().get_node_or_null(RoadFriend.PARKED_NODE) as Node3D
		if parked != null:
			parked.visible = false
	_eye.make_current()


## Where a point of the world is in the picture.
func _pixel(at: Vector3) -> Vector2:
	return _eye.unproject_position(at) * Vector2(SIZE) / get_viewport().get_visible_rect().size


func _bike(colour: HeroBike.Colour, at: Vector3, yaw: float, lean: float) -> Node3D:
	var bike: HeroBike = HeroBike.spawn(colour)
	bike.set_stand(false)
	add_child(bike)
	bike.global_position = at
	bike.rotation = Vector3(0.0, yaw, deg_to_rad(lean))
	return bike


## The four of the team and Arman's, one behind the other along the wall.
func _bikes_at_the_wall() -> Array[Node3D]:
	var made: Array[Node3D] = []
	for index: int in 5:
		var z: float = FIRST_BIKE + NEXT_BIKE * index
		var at: Vector3 = RiversideKit.SPAWN + Vector3(WALL_AT + WALL_RUNS * z - BEFORE_WALL, 0.0, z)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 2.0, 1))
		at.y = (hit["position"] as Vector3).y if not hit.is_empty() else at.y
		made.append(_bike([HeroBike.Colour.RED, HeroBike.Colour.BLUE, HeroBike.Colour.GREEN, HeroBike.Colour.YELLOW, HeroBike.Colour.ARMAN][index],
			at, atan(WALL_RUNS) + [0.0, 0.05, -0.04, 0.03, 0.0][index], -LEANS))
	return made


# ---- the places --------------------------------------------------------------------------------------------------------

func _under_the_bridge() -> void:
	_open("res://levels/riverside_road/riverside_road.tscn")
	for hidden: String in ["TownAhead", "StrayDog"]:
		var node: Node3D = _level.find_child(hidden, true, false) as Node3D
		if node != null:
			node.visible = false
	var s: Vector3 = RiversideKit.SPAWN
	_eye.global_position = s + EYE
	_eye.look_at(s + LOOKS_AT)


func sunset() -> void:
	_under_the_bridge()
	await _wait(60)
	await _moments("empty")
	var bikes: Array[Node3D] = _bikes_at_the_wall()
	await _wait(5)
	await _moments("sunset")
	for bike: Node3D in bikes.slice(0, 4):
		bike.visible = false
	await _wait(3)
	await _moments("lobby")
	for bike: Node3D in bikes:
		bike.free()


func night() -> void:
	_under_the_bridge()
	_level.call(&"set_night", true)
	# One lamp is left, over the bikes.
	for node: Node in _level.find_children("*", "Light3D", true, false):
		if (node as Light3D).global_position.distance_to(_eye.global_position) < 60.0 and not node is DirectionalLight3D:
			(node as Light3D).visible = false
	var lamp: Node3D = PsxMaterial.spawn(preload("res://assets/riverside/models/prop_park_lamp.glb"))
	add_child(lamp)
	lamp.global_position = RiversideKit.SPAWN + LAMP
	var glow: OmniLight3D = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.7, 0.36)
	glow.light_energy = 3.2
	glow.omni_range = 9.0
	glow.position = Vector3(0.0, LAMP_HIGH, 0.0)
	glow.shadow_enabled = true
	lamp.add_child(glow)
	var bikes: Array[Node3D] = _bikes_at_the_wall()
	await _wait(200)
	await _moments("night")
	for bike: Node3D in bikes:
		bike.free()


## More of the night is seen than one sees there while playing: the sky without the fog of that road, and a little more light.
func _clear_night(energy: float) -> void:
	var rig: SkyRig = get_tree().get_first_node_in_group(SkyRig.GROUP) as SkyRig
	for node: Node in get_tree().get_nodes_in_group(SkyRig.GROUP):
		if _level.is_ancestor_of(node):
			rig = node as SkyRig
	rig.apply(SkyRig.Kind.NIGHT_STARS)
	_eye.environment = rig.environment.duplicate() as Environment
	_eye.environment.fog_density *= 0.35
	_eye.environment.ambient_light_energy *= energy


## By the road at the lone tree: his bike is not among them.
func tree() -> void:
	_open("res://levels/steppe_road/steppe_road.tscn")
	_eye.global_position = TREE_EYE
	_eye.look_at(TREE_LOOKS_AT)
	var bikes: Array[Node3D] = []
	for index: int in 4:
		bikes.append(_bike([HeroBike.Colour.BLUE, HeroBike.Colour.YELLOW, HeroBike.Colour.RED, HeroBike.Colour.GREEN][index], TREE_BIKES[index], [2.0, 1.75, 2.2, 0.9][index], 0.0))
		(bikes[index] as HeroBike).set_stand(true)
	await _wait(40)
	_clear_night(2.6)
	# The lamp of the road, over the bikes that are left.
	var glow: OmniLight3D = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.72, 0.4)
	glow.light_energy = 1.4
	glow.omni_range = 7.0
	glow.shadow_enabled = true
	glow.position = TREE_BIKES[1] + Vector3(1.4, 3.4, -1.0)
	add_child(glow)
	for index: int in 4:
		bikes[index].global_position = _ground_at(TREE_BIKES[index])
	await _wait(20)
	await _moments("tree")
	_eye.environment = null
	glow.free()
	for bike: Node3D in bikes:
		bike.free()


## The end of the field: rows of corn, and far off a light somebody has left on.
func farm() -> void:
	_open("res://levels/farmstead/farmstead.tscn")
	await _wait(40)
	_clear_night(3.0)
	_eye.global_position = FARM_EYE
	_eye.look_at(FARM_LOOKS_AT)
	await _wait(20)
	await _moments("farm")
	_eye.environment = null


func _ground_at(at: Vector3) -> Vector3:
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 4.0, 1))
	return hit["position"] as Vector3 if not hit.is_empty() else at


# ---- the friends -------------------------------------------------------------------------------------------------------

## Each of the four rolls up to a place of their own, stands there, and waves: for every picture the colours, the same in one
## bare colour (what of it is them), and the place without them (their shadow).
func riders() -> void:
	_under_the_bridge()
	await _wait(60)
	for hero: int in 4:
		await _rider(hero)


func _rider(hero: int) -> void:
	var goal: Vector3 = _eye.global_position + Vector3(cos(PLACES[hero].x), 0.0, sin(PLACES[hero].x)) * PLACES[hero].y
	var bike: Vehicle = Vehicle.create(Vehicle.Kind.BIKE)
	bike.name = "Ride%d" % hero
	_level.add_child(bike)
	bike.set_physics_process(false)
	var player: Player = PLAYER.instantiate() as Player
	# Somebody else's body: all of it is drawn.
	player.name = str(7 + hero)
	player.character = hero
	_level.add_child(player)
	PsxMaterial.apply_to(player)
	bike.occupants[0] = 7 + hero
	player.board(bike, 0)
	player.show_name(false)
	# No word comes from any owner: this script says where the body is and what it does.
	(player.get_node(^"Sync") as PlayerSync).set_physics_process(false)
	player.animator.ride = bike
	player.animator.ride_peer = 7 + hero
	player.animator.character = hero
	player.animator.seated = true
	_look = 0.0
	var way: Vector3 = Vector3(WALL_RUNS, 0.0, 1.0).normalized()
	var left: float = ROLLS_FROM
	var frame: int = 0
	bike.speed = ROLLS_AT
	_put(bike, player, goal + way * left)
	await _wait(20)
	while left > 0.0:
		for tick: int in EVERY:
			# Evenly slower over the last metres, as with a hand on the brake.
			bike.speed = minf(ROLLS_AT, sqrt(2.0 * BRAKES * maxf(left, 0.0)) + 0.05)
			left -= bike.speed / 30.0
			_put(bike, player, goal + way * maxf(left, 0.0))
			await _wait(1)
		if not _eye.is_position_behind(bike.global_position) and _pixel(bike.global_position).x < IN_SIGHT:
			await _picture_of(bike, player, "rider_%d_roll_%02d" % [hero, frame])
			frame += 1
	# Off the saddle, astride the bike, both feet on the ground.
	bike.speed = 0.0
	player.animator.seated = false
	player.animator.ride = null
	for tick: int in 60:
		_put(bike, player, goal)
		await _wait(1)
	for still: int in 3:
		for tick: int in 15:
			_put(bike, player, goal)
			await _wait(1)
		await _picture_of(bike, player, "rider_%d_stand_%02d" % [hero, still])
	(player.animator.get(&"_driver") as InteractionDriver).start_gesture(HandSignals.GESTURE, Vector3.INF, -bike.global_basis.z)
	for moment: int in 14:
		for tick: int in EVERY:
			_put(bike, player, goal)
			await _wait(1)
		await _picture_of(bike, player, "rider_%d_wave_%02d" % [hero, moment])
	print("PIC rider %d rolls %d head at %s" % [hero, frame, _pixel(bike.global_position + Vector3.UP * 1.85)])
	player.free()
	bike.free()


func _put(bike: Vehicle, player: Player, at: Vector3) -> void:
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.5 + Vector3.DOWN * 1.0, at + Vector3.DOWN * 2.0, 1, [bike.get_rid(), player.get_rid()]))
	bike.global_position = Vector3(at.x, (hit["position"] as Vector3).y if not hit.is_empty() else 0.05, at.z)
	bike.rotation.y = atan(WALL_RUNS)
	player.global_transform = bike.seat_transform(0)
	# On the last metres they turn to whoever holds the camera.
	var to_us: Vector3 = _eye.global_position - at
	_look = move_toward(_look, clampf(wrapf(atan2(-to_us.x, -to_us.z) - bike.rotation.y, -PI, PI), -0.7, 0.7) if bike.speed < 2.4 else 0.0, 1.6 / 30.0)
	player.animator.update(-bike.global_basis.z * bike.speed, false, bike.rotation.y + _look, -0.04, 1.0 / 30.0)
	bike.reset_physics_interpolation()
	player.reset_physics_interpolation()


func _picture_of(bike: Vehicle, player: Player, called: String) -> void:
	get_tree().paused = true
	await _shot(called)
	# The same without anything else in the world, before one colour nobody wears.
	var were: Dictionary[VisualInstance3D, int] = {}
	for root: Node in [bike, player] as Array[Node]:
		for node: Node in root.find_children("*", "GeometryInstance3D", true, false):
			were[node as VisualInstance3D] = (node as VisualInstance3D).layers
			(node as VisualInstance3D).layers = ALONE
	_eye.cull_mask = ALONE
	_eye.environment = _nothing
	await _wait(1)
	await _shot(called + "_mask")
	_eye.cull_mask = 0xFFFFF
	_eye.environment = null
	for mesh: VisualInstance3D in were:
		mesh.layers = were[mesh]
	bike.visible = false
	player.visible = false
	await _wait(1)
	await _shot(called + "_without")
	bike.visible = true
	player.visible = true
	get_tree().paused = false


# ---- the camcorder -------------------------------------------------------------------------------------------------------

## The camcorder alone, its flip screen square to the eye at GLASS.
func camera() -> void:
	var view: SubViewport = SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.size = SIZE
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.0, 0.0, 0.0, 0.0)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = air
	view.add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	view.add_child(sun)
	var look: CamcorderLook = CAMCORDER.instantiate() as CamcorderLook
	view.add_child(look)
	look.set_open(1.0)
	var eye: Camera3D = Camera3D.new()
	eye.fov = LENS
	eye.near = 0.01
	view.add_child(eye)
	var metre: float = CamcorderLook.SCREEN_SIZE.y / GLASS.size.y
	var far: float = SIZE.y * metre * 0.5 / tan(deg_to_rad(LENS) * 0.5)
	var off: Vector2 = (GLASS.get_center() - Vector2(SIZE) * 0.5) * metre
	eye.position = CamcorderLook.SCREEN_AT + Vector3(-off.x, off.y, far)
	eye.make_current()
	for lit: Array in [
		["sunset", false, Color(0.62, 0.42, 0.55), 0.7, Color(1.0, 0.72, 0.6), 1.1, Vector3(-0.5, -0.9, 0.0)],
		["night", false, Color(0.22, 0.24, 0.42), 0.6, Color(1.0, 0.72, 0.36), 0.9, Vector3(-0.7, -0.9, 0.0)],
		["tree", true, Color(0.2, 0.22, 0.38), 0.6, Color(1.0, 0.66, 0.34), 0.7, Vector3(-0.5, -1.2, 0.0)],
		["farm", true, Color(0.18, 0.2, 0.34), 0.7, Color(0.5, 0.56, 0.9), 0.5, Vector3(-0.9, 0.4, 0.0)],
	]:
		look.cracked = lit[1]
		PsxMaterial.apply_to(look)
		air.ambient_light_color = lit[2]
		air.ambient_light_energy = lit[3]
		sun.light_color = lit[4]
		sun.light_energy = lit[5]
		sun.rotation = lit[6]
		await _wait(6)
		await _shot("camera_%s" % lit[0], view)
	view.queue_free()
	_eye.make_current()
