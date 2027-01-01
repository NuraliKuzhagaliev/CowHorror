extends Node3D
## Takes the pictures behind the main menu and the lobby (ui/stage) out of the real levels, at the size of the world's small
## picture, before the last step of the look (psx_post). For each place the picture itself and the same a few moments later;
## `python tools/menu/cut_menu_pictures.py` keeps what moves. Not shipped.
##   godot --path . --fixed-fps 30 --resolution 860x400 res://tools/menu/make_menu_pictures.tscn -- OUT_FOLDER road night lobby tree farm camera riders passes

## As MenuStage.PICTURE: wider than 16:9 and higher.
const SIZE: Vector2i = Vector2i(860, 400)
const MenuSet: GDScript = preload("res://tools/menu/menu_set.gd")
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
const TREE: Vector3 = Vector3(178.5, 5.0, 13.9)
const LEANS: float = 11.0
## It passes so far from the lens, from so far on one side to so far on the other (metres), in so many pictures.
const PASS_FAR: float = 0.85
const PASS_WIDE: float = 1.75
const PASS_FRAMES: int = 16
## The flip screen in the picture (pixels), and the angle the camcorder is drawn with.
const GLASS: Rect2 = Rect2(484.0, 84.0, 248.0, 186.0)
const LENS: float = 14.0

var _out: String
var _eye: Camera3D
var _level: Node3D
var _set: MenuSet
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

## The level without any light of its own, in the air of the set; `hidden`: names of what is not wanted in the picture.
func _dress(top: Color, edge: Color, ambient: float, mist: float, hidden: Array[String] = []) -> void:
	if _set != null:
		_set.free()
	_set = MenuSet.new()
	add_child(_set)
	_eye.environment = MenuSet.air(top, edge, ambient, mist)
	for light: Node in _level.find_children("*", "Light3D", true, false):
		# Whatever a level does to its lamps later: they light nothing.
		(light as Light3D).light_cull_mask = 0
		(light as Light3D).light_volumetric_fog_energy = 0.0
		for halo: Node in light.get_children():
			if halo is Node3D:
				(halo as Node3D).visible = false
	# What glows by itself: halos in the air, pools of light on the ground.
	for node: Node in _level.find_children("*", "MeshInstance3D", true, false):
		var paint: StandardMaterial3D = (node as MeshInstance3D).get_active_material(0) as StandardMaterial3D if (node as MeshInstance3D).mesh != null else null
		if paint != null and paint.blend_mode == BaseMaterial3D.BLEND_MODE_ADD:
			(node as MeshInstance3D).visible = false
	for cloud: Node in _level.find_children("*", "GPUParticles3D", true, false):
		(cloud as Node3D).visible = false
	for called: String in hidden:
		for node: Node in _level.find_children(called, "Node3D", true, false):
			(node as Node3D).visible = false


## The eye lies on the ground: where, which way (degrees from +X to +Z), how far up or down, and how it is tilted.
func _lie(at: Vector3, high: float, way: float, pitch: float, roll: float) -> void:
	_eye.global_position = _set.ground(at) + Vector3.UP * high
	_eye.rotation = Vector3(deg_to_rad(pitch), deg_to_rad(-90.0 - way), 0.0)
	_eye.rotate_object_local(Vector3.BACK, deg_to_rad(roll))


## The place, the same with its light gone out, and everybody who may stand there: with them and without, in a world that
## stands still, so that only they differ.
func _take(called: String, figures: Dictionary[String, Node3D], wanted: Callable = Callable()) -> void:
	for figure: Node3D in figures.values():
		figure.visible = false
	await _wait(30)
	for moment: int in MOMENTS:
		if wanted.is_valid():
			wanted.call(moment)
		await _wait(2)
		await _shot("%s_%d" % [called, moment])
		await _wait(APART)
	if wanted.is_valid():
		wanted.call(0)
	_set.burn(0.0)
	await _wait(20)
	await _shot(called + "_dark")
	_set.burn(1.0)
	await _wait(20)
	Engine.time_scale = 0.0
	get_tree().paused = true
	for figure: String in figures:
		await _wait(16)
		await _shot("%s_%s_without" % [called, figure])
		figures[figure].visible = true
		await _wait(16)
		await _shot("%s_%s_with" % [called, figure])
		figures[figure].visible = false
	get_tree().paused = false
	Engine.time_scale = 1.0


## Before anything is saved: a wet road at the edge of the corn, a bike on its side whose lamp still burns, and what was
## dragged from here into the rows.
func road() -> void:
	_open("res://levels/farmstead/farmstead.tscn")
	_dress(Color(0.006, 0.006, 0.012), Color(0.07, 0.06, 0.09), 0.13, 0.03)
	await _wait(20)
	var low: Vector3 = _set.ground(Vector3(-20.0, 0.0, 20.0))
	_set.road(Vector3(-22.0, low.y + 0.03, 20.0), Vector2(8.6, 30.0))
	_lie(Vector3(-21.0, 0.0, 20.0), 0.74, 27.5, -3.0, 4.0)
	var bike: HeroBike = HeroBike.spawn(HeroBike.Colour.ARMAN)
	bike.set_stand(false)
	_set.add_child(bike)
	bike.global_position = Vector3(-17.15, low.y + 0.2, 20.12)
	bike.rotation = Vector3(0.0, deg_to_rad(228.0), deg_to_rad(64.0))
	_set.spot(Vector3(-16.45, low.y + 0.5, 20.5), Vector3(-6.0, low.y + 0.3, 20.1), Color(1.0, 0.8, 0.56), 13.0, 24.0, 26.0)
	_set.clear_corn(_level, Rect2(-40.0, 5.0, 22.6, 30.0))
	# What of that light falls beside it, on the road and the wheel.
	var spill: OmniLight3D = _set.bulb(Vector3(-17.0, low.y + 0.8, 20.7), Color(1.0, 0.76, 0.48), 1.3, 4.8)
	spill.light_specular = MenuSet.DULL
	spill.shadow_enabled = false
	# What the small screen throws on the ground before it.
	var screen: OmniLight3D = _set.bulb(Vector3(-19.9, low.y + 0.9, 20.9), Color(0.85, 0.8, 0.85), 0.5, 3.4, false)
	screen.light_specular = MenuSet.DULL
	screen.shadow_enabled = false
	_set.trail("trail", [Vector3(-20.4, 0.0, 20.9), Vector3(-18.6, 0.0, 20.75), Vector3(-16.6, 0.0, 20.6), Vector3(-14.0, 0.0, 20.15), Vector3(-10.0, 0.0, 20.0), Vector3(4.0, 0.0, 20.0)], 1.05)
	_set.patch("pool", Vector3(-19.5, 0.0, 20.7), 1.7, 0.4)
	_set.patch("splash", Vector3(-18.0, 0.0, 20.0), 1.8, 1.0)
	_set.patch("pool_small", Vector3(-17.5, 0.0, 19.6), 0.9)
	_set.patch("hand", Vector3(-18.9, 0.0, 19.85), 0.6, 1.9)
	var wheel: Node3D = bike.find_child("WheelR", true, false) as Node3D
	await _take("road", {
		"far": _set.body(MenuSet.Who.HORNED, _set.ground(Vector3(-4.0, 0.0, 20.1)), _eye.global_position),
		"near": _set.body(MenuSet.Who.HORNED, _set.ground(Vector3(-11.5, 0.0, 20.3)), _eye.global_position),
	}, func(moment: int) -> void: wheel.rotation.x = moment * 0.05)


func _under_the_bridge() -> void:
	_open("res://levels/riverside_road/riverside_road.tscn")
	for hidden: String in ["TownAhead", "StrayDog"]:
		var node: Node3D = _level.find_child(hidden, true, false) as Node3D
		if node != null:
			node.visible = false
	var s: Vector3 = RiversideKit.SPAWN
	_eye.global_position = s + EYE
	_eye.look_at(s + LOOKS_AT)


## By the river, before the tree: one lamp is left, the bikes wait at the wall, and it goes over the wall.
func night() -> void:
	_under_the_bridge()
	_level.call(&"set_night", true)
	_river_night(0.07, 2.4)
	var bikes: Array[Node3D] = _bikes_at_the_wall()
	var s: Vector3 = RiversideKit.SPAWN
	_set.trail("trail", [s + Vector3(3.1, 0.0, -2.75), s + Vector3(4.4, 0.0, -2.5), s + Vector3(6.2, 0.0, -1.7)], 0.9)
	_set.patch("pool", s + Vector3(1.2, 0.0, -2.7), 1.5, 0.3)
	_set.patch("splash", s + Vector3(3.2, 0.0, -2.6), 1.9, 2.0)
	_set.patch("pool_small", s + Vector3(4.9, 0.0, -2.2), 0.9, 0.6)
	await _wait(60)
	await _take("night", {
		"far": _set.body(MenuSet.Who.HORNED, _set.ground(s + Vector3(13.5, 0.0, -3.0), 3.0), _eye.global_position),
		"near": _set.body(MenuSet.Who.HORNED, _set.ground(s + Vector3(8.6, 0.0, -2.9), 3.0), _eye.global_position, 0.0),
	})
	for bike: Node3D in bikes:
		bike.free()


## The same night for the friends who meet there, with more light on them: four of them, and one more in the dark.
func lobby() -> void:
	_under_the_bridge()
	_level.call(&"set_night", true)
	_river_night(0.22, 4.2, 1.5)
	var bikes: Array[Node3D] = _bikes_at_the_wall()
	for bike: Node3D in bikes.slice(0, 4):
		bike.visible = false
	var s: Vector3 = RiversideKit.SPAWN
	_set.patch("splash", s + Vector3(2.2, 0.0, -2.6), 1.2, 2.0)
	_set.patch("pool_small", s + Vector3(1.4, 0.0, -2.6), 0.7, 0.6)
	await _wait(60)
	await _take("lobby", {
		"far": _set.body(MenuSet.Who.ARMAN, _set.ground(s + Vector3(13.0, 0.0, -3.2), 3.0), _eye.global_position, MenuSet.DARK, "idle"),
		"near": _set.body(MenuSet.Who.ARMAN, _set.ground(s + Vector3(8.4, 0.0, -1.2), 3.0), _eye.global_position, 0.06, "idle"),
	})
	for bike: Node3D in bikes:
		bike.free()


## `faces`: a light from our side, for whoever is to be known.
func _river_night(ambient: float, burns: float, faces: float = 0.0) -> void:
	_dress(Color(0.005, 0.005, 0.012), Color(0.045, 0.04, 0.07), ambient, 0.02)
	var lamp: Node3D = PsxMaterial.spawn(preload("res://assets/riverside/models/prop_park_lamp.glb"))
	_set.add_child(lamp)
	lamp.global_position = RiversideKit.SPAWN + LAMP
	_set.bulb(lamp.global_position + Vector3.UP * LAMP_HIGH, Color(1.0, 0.68, 0.34), burns, 9.5)
	if faces > 0.0:
		var fill: OmniLight3D = _set.bulb(RiversideKit.SPAWN + Vector3(1.4, 2.3, -3.6), Color(0.95, 0.8, 0.7), faces, 8.0)
		fill.shadow_enabled = false
		fill.light_volumetric_fog_energy = 0.0
	for node: Node in _level.find_children("*", "MeshInstance3D", true, false):
		var water: ShaderMaterial = (node as MeshInstance3D).get_active_material(0) as ShaderMaterial if (node as MeshInstance3D).mesh != null else null
		if water != null and water.shader.resource_path.ends_with("river_water.gdshader"):
			water.set_shader_parameter(&"tint", Color(0.16, 0.16, 0.2))
			water.set_shader_parameter(&"mirror", 0.25)


## By the lone tree where Arman was lost: a torch lies in the grass and shows the trunk. Somebody stands at it.
func tree() -> void:
	_open("res://levels/steppe_road/steppe_road.tscn")
	_dress(Color(0.005, 0.005, 0.012), Color(0.06, 0.05, 0.085), 0.12, 0.022)
	await _wait(30)
	var eye: Vector3 = Vector3(174.0, 4.6, 4.6)
	_lie(eye, 0.62, 91.0, 3.0, -4.0)
	# No tuft before the very lens.
	_set.clear_corn(_level, Rect2(eye.x - 1.6, eye.z - 1.5, 3.2, 3.0))
	# Under its crown no ray comes down: the ground beside it.
	var trunk: Vector3 = Vector3(TREE.x, _set.ground(TREE + Vector3(-3.0, 0.0, -3.0)).y, TREE.z)
	_set.spot(_set.ground(eye + Vector3(1.9, 0.0, 2.6)) + Vector3.UP * 0.16, trunk + Vector3(-0.3, 1.5, 0.0), Color(1.0, 0.86, 0.62), 11.0, 16.0, 21.0)
	var spill: OmniLight3D = _set.bulb(_set.ground(eye + Vector3(1.7, 0.0, 2.2)) + Vector3.UP * 0.5, Color(1.0, 0.8, 0.55), 0.9, 3.6)
	spill.shadow_enabled = false
	var screen: OmniLight3D = _set.bulb(_set.ground(eye + Vector3(-0.4, 0.0, 1.0)) + Vector3.UP * 0.8, Color(0.85, 0.8, 0.85), 0.4, 3.0, false)
	screen.light_specular = MenuSet.DULL
	screen.shadow_enabled = false
	_set.trail("trail", [eye + Vector3(-0.5, 0.0, 0.5), eye + Vector3(0.7, 0.0, 2.0), eye + Vector3(2.2, 0.0, 5.0), trunk + Vector3(-0.9, 0.0, -0.9), trunk + Vector3(-1.3, 0.0, 1.5)], 1.0)
	_set.patch("pool", eye + Vector3(-0.1, 0.0, 1.0), 1.5, 0.4)
	_set.patch("splash", eye + Vector3(1.2, 0.0, 2.6), 1.7, 1.0)
	await _take("tree", {
		"far": _set.body(MenuSet.Who.ARMAN, trunk + Vector3(-1.1, 0.0, -0.5), trunk + Vector3(4.0, 0.0, 4.0), 0.26),
		"near": _set.body(MenuSet.Who.HORNED, trunk + Vector3(-1.6, 0.0, -1.4), _eye.global_position),
	})


## In the slaughterhouse of the farm: meat on its hooks, one bulb, and the door to the yard that was shut a moment ago.
func farm() -> void:
	_open("res://levels/farmstead/farmstead.tscn")
	_dress(Color(0.01, 0.01, 0.02), Color(0.04, 0.04, 0.07), 0.04, 0.022)
	await _wait(30)
	var eye: Vector3 = Vector3(89.0, 0.1, -95.5)
	_lie(eye, 0.5, 148.0, 3.0, 4.0)
	# Under the shade of the lamp that swings there.
	_set.bulb(Vector3(85.6, 2.3, -93.0), Color(0.9, 0.88, 0.58), 1.1, 8.0).light_specular = MenuSet.DULL
	# The yard is a little less dark than the room.
	var yard: SpotLight3D = _set.spot(Vector3(83.5, 5.0, -80.0), Vector3(86.4, 0.3, -87.6), Color(0.5, 0.6, 0.9), 5.0, 14.0, 38.0)
	yard.light_volumetric_fog_energy = 1.1
	_set.trail("trail", [eye + Vector3(0.2, 0.0, 0.5), eye + Vector3(-0.9, 0.0, 1.6), Vector3(87.0, 0.1, -91.5), Vector3(86.3, 0.1, -88.6), Vector3(86.0, 0.1, -84.0)], 1.0)
	_set.patch("pool", eye + Vector3(-0.4, 0.0, 0.9), 1.7, 0.4)
	_set.patch("splash", eye + Vector3(-1.6, 0.0, 2.2), 1.9, 1.0)
	_set.patch("pool_small", Vector3(85.4, 0.1, -92.2), 1.2)
	await _take("farm", {
		"far": _set.body(MenuSet.Who.FARMER, _set.ground(Vector3(84.1, 0.1, -85.4)), _eye.global_position, 0.03),
		"near": _set.body(MenuSet.Who.FARMER, _set.ground(Vector3(86.5, 0.1, -90.2)), _eye.global_position),
	})


# ---- the friends -------------------------------------------------------------------------------------------------------

## Each of the four rolls up to a place of their own, stands there, and waves: for every picture the colours, the same in one
## bare colour (what of it is them), and the place without them (their shadow).
func riders() -> void:
	_under_the_bridge()
	_level.call(&"set_night", true)
	_river_night(0.22, 4.2, 1.5)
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
	var air: Environment = _eye.environment
	_eye.cull_mask = ALONE
	_eye.environment = _nothing
	await _wait(1)
	await _shot(called + "_mask")
	_eye.cull_mask = 0xFFFFF
	_eye.environment = air
	for mesh: VisualInstance3D in were:
		mesh.layers = were[mesh]
	bike.visible = false
	player.visible = false
	await _wait(1)
	await _shot(called + "_without")
	bike.visible = true
	player.visible = true
	get_tree().paused = false


# ---- what crawls past ------------------------------------------------------------------------------------------------------

## Something low goes by right before the lens, from left to right, in a world of its own: an outline with a little light on its back.
func passes() -> void:
	if _level != null:
		_level.visible = false
	if _set != null:
		_set.free()
	_set = MenuSet.new()
	add_child(_set)
	# Far above every level.
	var here: Vector3 = Vector3(0.0, 900.0, 0.0)
	_eye.environment = _nothing
	_eye.global_position = here + Vector3(0.0, 0.34, 0.0)
	_eye.rotation = Vector3(deg_to_rad(4.0), 0.0, deg_to_rad(-3.0))
	_eye.make_current()
	_set.bulb(here + Vector3(-0.6, 1.5, -2.6), Color(1.0, 0.8, 0.6), 1.6, 4.0).shadow_enabled = false
	var low: Node3D = _set.body(MenuSet.Who.CRAWLS, here + Vector3(0.0, 0.0, -PASS_FAR), here + Vector3(10.0, 0.0, -PASS_FAR), 0.35)
	for frame: int in PASS_FRAMES:
		var share: float = float(frame) / (PASS_FRAMES - 1)
		low.global_position = here + Vector3(lerpf(-PASS_WIDE, PASS_WIDE, share), 0.0, -PASS_FAR + 0.25 * share)
		MenuSet.pose(low, "asel_scuttle", fmod(frame * 0.1 * 1.3, 1.0))
		await _wait(3)
		await _shot("pass_%02d" % frame)
	_set.free()
	_set = null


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
		["road", true, Color(0.3, 0.3, 0.38), 0.42, Color(1.0, 0.74, 0.46), 0.55, Vector3(-0.35, -1.15, 0.0)],
		["night", true, Color(0.26, 0.26, 0.36), 0.42, Color(1.0, 0.7, 0.36), 0.6, Vector3(-0.8, -0.95, 0.0)],
		["tree", true, Color(0.26, 0.28, 0.38), 0.42, Color(1.0, 0.8, 0.52), 0.45, Vector3(-0.2, -1.2, 0.0)],
		["farm", true, Color(0.3, 0.27, 0.28), 0.4, Color(1.0, 0.68, 0.36), 0.6, Vector3(-1.0, -0.7, 0.0)],
		["whole", false, Color(0.26, 0.28, 0.38), 0.42, Color(1.0, 0.8, 0.52), 0.45, Vector3(-0.2, -1.2, 0.0)],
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
