extends Node
## The measuring tool of the light: fixed places in the maps, seen through a player's own eyes and through the whole chain of
## the game (the world at 640x360, the last step of the PS1 look, twice as large on screen). For each a picture and numbers:
## how bright the ground and the sky are, how much is burnt out, what it costs. The same places before and after a change
## (`light_compare.py` lays the two side by side).
## godot --path . --resolution 1280x720 res://tools/maps/light_views.tscn -- OUT_FOLDER road|steppe|farm|wall [only=05,06] [quality=0..3] [clean=1] [dark=SECONDS] [fast=1]
##   clean=1: the "Clean" preset as well (no PS1 effect, dither, vignette, shake or head bob), as some people play.
##   cost=1: what the shadow of the own torch, those of the lamps and the ground spots cost, each switched off in turn.
##   spots=1: names every spot on the ground; spots=0: without them; torch_shadow=0: the own torch without its shadows.
##   wall: no map, a plaster wall lit by each make of flashlight from 1, 3 and 8 m, and a run past a table (`run=1`).
##   his=1 (farm): what is seen of the farmer: his light under a door, dust from the ceiling, the bulb, his shadow.
##   lamps=1: names every lamp of the map; walls=NAME|x,y,z;NAME|x,y,z: how far the walls, floor and ceiling are from a point.
##   dark: so long the torch has been off when a view without a light is taken (the eyes get used to the dark).

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const POST: Shader = preload("res://assets/shaders/psx_post.gdshader")
const LEVELS: Dictionary[String, String] = {
	"road": "res://levels/riverside_road/riverside_road.tscn", "steppe": "res://levels/steppe_road/steppe_road.tscn",
	"farm": "res://levels/farmstead/farmstead.tscn",
}
const WARM_UP: int = 40
const FRAMES: int = 120
const PICTURE: Vector2i = Vector2i(640, 360)
## Bands of the picture (shares of its size): the ground before the feet and the sky.
const GROUND: Rect2 = Rect2(0.25, 0.62, 0.5, 0.33)
const SKY: Rect2 = Rect2(0.0, 0.0, 1.0, 0.25)
const DARK: int = 32
const BURNT: int = 250
## Name -> eye, look, torch lit. The farm in world metres, the road in the model's own (RiversideKit.to_world).
const ROAD: Dictionary[String, Array] = {
	"04_canopy": [Vector3(1560.0, 10.9, -80.0), Vector3(1576.0, 10.4, -90.0), false],
	"05_shop": [Vector3(1576.7, 10.8, -98.5), Vector3(1575.0, 10.6, -106.0), false],
	"06_toilet": [Vector3(1572.5, 10.8, -104.9), Vector3(1572.0, 10.6, -107.4), false],
}
const FARM: Dictionary[String, Array] = {
	"13_yard_from_gap": [Vector3(76.0, 1.65, -3.0), Vector3(84.0, 2.0, -40.0), false],
	"14_yard_to_house": [Vector3(84.0, 1.65, -44.0), Vector3(66.0, 3.0, -46.0), false],
	"15_kitchen_dark": [Vector3(60.0, 2.2, -42.6), Vector3(63.6, 1.5, -46.4), false],
	"16_kitchen_torch": [Vector3(60.0, 2.2, -42.6), Vector3(63.6, 1.5, -46.4), true],
	"17_upstairs": [Vector3(66.6, 5.1, -33.6), Vector3(63.2, 4.6, -42.0), true],
	"18_cowshed": [Vector3(38.0, 1.6, -9.0), Vector3(38.0, 1.4, -34.0), true],
	"19_basement": [Vector3(85.0, -1.4, -88.0), Vector3(82.0, -2.0, -96.0), true],
	"20_tunnel_dark": [Vector3(30.0, -1.6, -57.0), Vector3(26.8, -1.8, -58.4), false],
	"17_upstairs_dark": [Vector3(66.6, 5.1, -33.6), Vector3(63.2, 4.6, -42.0), false],
	"21_yard_torch": [Vector3(76.0, 1.65, -20.0), Vector3(62.0, 1.2, -38.0), true],
	"22_nursery": [Vector3(65.3, 5.2, -37.6), Vector3(61.6, 4.0, -33.0), true],
	"22_nursery_dark": [Vector3(65.3, 5.2, -37.6), Vector3(61.6, 4.0, -33.0), false],
	"23_nursery_door": [Vector3(61.0, 5.2, -33.4), Vector3(65.4, 4.2, -37.6), true],
	"24_wife_room": [Vector3(67.1, 5.2, -37.8), Vector3(70.6, 4.2, -33.0), true],
	"25_wife_mirrors": [Vector3(68.4, 5.0, -34.6), Vector3(71.6, 4.4, -36.9), true],
	"26_basement_hang": [Vector3(87.2, -1.4, -91.2), Vector3(82.5, -1.7, -91.75), true],
	"26_basement_hang_dark": [Vector3(87.2, -1.4, -91.2), Vector3(82.5, -1.7, -91.75), false],
	"27_basement_tools": [Vector3(87.8, -1.4, -94.6), Vector3(88.1, -1.9, -97.4), true],
	"28_bedroom": [Vector3(66.5, 5.2, -45.5), Vector3(70.8, 4.2, -43.0), true],
	"29_hall": [Vector3(66.0, 2.2, -39.5), Vector3(57.5, 1.4, -35.0), true],
	"30_grandpa": [Vector3(60.5, 5.2, -52.0), Vector3(62.8, 4.2, -56.5), true],
	"31_stairs": [Vector3(55.5, 2.2, -45.5), Vector3(52.5, 3.4, -40.5), true],
	"37_photos_wife": [Vector3(67.4, 5.15, -36.2), Vector3(66.08, 5.15, -35.8), true],
	"38_photos_stairs": [Vector3(53.9, 4.0, -33.7), Vector3(54.1, 3.0, -32.16), true],
	"39_photos_desk": [Vector3(70.2, 5.0, -44.6), Vector3(70.9, 4.35, -45.3), true],
	"40_photos_scratched": [Vector3(63.4, 5.2, -44.6), Vector3(62.1, 5.2, -44.73), true],
	"41_under_table": [Vector3(60.4, 1.06, -42.4), Vector3(60.4, 1.0, -46.0), true],
	"42_tools_near": [Vector3(88.1, -1.4, -96.0), Vector3(88.2, -1.6, -97.4), true],
	"43_nursery_toys": [Vector3(63.4, 5.0, -36.2), Vector3(64.6, 3.7, -34.6), true],
}

var _out: String
var _only: PackedStringArray = []
var _dark: float = 0.0
var _is_fast: bool = false
var _has_torch_shadow: bool = true
var _names_spots: bool = false
var _counts_cost: bool = false
var _level: Node3D
var _player: Player
var _world: SubViewport
var _eyes: Camera3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	get_window().size = PICTURE * 2
	# Somebody else may be working on this computer: the window takes neither the keys nor the mouse.
	get_window().unfocusable = true
	Settings.quality = Settings.Quality.HIGH
	for arg: String in args.slice(2):
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=").split(",")
		elif arg.begins_with("quality="):
			Settings.quality = int(arg.trim_prefix("quality="))
		elif arg.begins_with("dark="):
			_dark = float(arg.trim_prefix("dark="))
		elif arg == "fast=1":
			_is_fast = true
		elif arg == "cost=1":
			_counts_cost = true
		elif arg == "torch_shadow=0":
			_has_torch_shadow = false
	# The game as it comes, whatever the owner of this computer has chosen for themselves (nothing is saved).
	Settings.psx_effect = PsxMaterial.Effect.DEFAULT
	Settings.psx_dither = true
	Settings.psx_vignette = true
	Settings.brightness = 1.0
	Settings.field_of_view = 75.0
	Settings.head_bob = true
	Settings.camera_shake = 1.0
	if args.has("clean=1"):
		# What Settings.apply_clean_preset does, but it would write the file of whoever owns this computer.
		Settings.psx_effect = PsxMaterial.Effect.OFF
		Settings.psx_dither = false
		Settings.psx_vignette = false
		Settings.head_bob = false
		Settings.camera_shake = 0.0
	Settings.apply()
	_build_screen()
	if args[1] == "wall":
		await _wall(args.has("run=1"))
		get_tree().quit()
		return
	await _build_level(args[1])
	for arg: String in args.slice(2):
		if arg == "lamps=1":
			_name_lamps()
		elif arg == "spots=1":
			_names_spots = true
		elif arg == "spots=0":
			_level.get_node(^"GroundSpots").free()
		elif arg.begins_with("walls="):
			_name_walls(arg.trim_prefix("walls="), args[1] == "road")
	match args[1]:
		"road":
			await _road()
		"steppe":
			await _steppe()
		"farm" when args.has("his=1"):
			await _his_light()
		"farm":
			for view: String in FARM:
				await _see(view, FARM[view][0], FARM[view][1], FARM[view][2])
	get_tree().quit()


## The chain of core/main.gd.
func _build_screen() -> void:
	var screen: SubViewportContainer = SubViewportContainer.new()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.stretch = true
	screen.stretch_shrink = Settings.render_shrink()
	var post: ShaderMaterial = ShaderMaterial.new()
	post.shader = POST
	screen.material = post
	_world = SubViewport.new()
	_world.audio_listener_enable_3d = true
	_world.positional_shadow_atlas_size = Settings.shadow_atlas()
	screen.add_child(_world)
	add_child(screen)
	RenderingServer.viewport_set_measure_render_time(_world.get_viewport_rid(), true)


func _build_level(which: String) -> void:
	_world.add_child(NoiseSystem.new())
	add_child(Notebook.new())
	_level = (load(LEVELS[which]) as PackedScene).instantiate() as Node3D
	_world.add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.get(&"spawn_point")
	_world.add_child(_player)
	await get_tree().create_timer(1.0).timeout
	(_level.get(&"story") as Node).set_physics_process(false)
	_player.set_physics_process(false)
	# The eyes may stand in a table: nobody is to be helped out of it.
	for bounds: Node in _level.find_children("*", "MapBounds", true, false):
		bounds.process_mode = Node.PROCESS_MODE_DISABLED
	# A broken lamp burns: two runs must show the same thing.
	for node: Node in _level.find_children("*", "Light3D", true, false):
		if node is LampFlicker:
			node.set_process(false)
			(node as LampFlicker).show_lit(true)
	_player.set_process_input(false)
	_player.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_eyes = _player.get_node(^"%Camera") as Camera3D
	_eyes.make_current()


## Each flashlight alone with a wall.
func _wall(runs: bool) -> void:
	_world.add_child(NoiseSystem.new())
	add_child(Notebook.new())
	_level = Node3D.new()
	_world.add_child(_level)
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.2, 0.22, 0.35)
	sky.environment.ambient_light_energy = 0.12
	_level.add_child(sky)
	Graybox.box(_level, Vector3(20.0, 0.2, 40.0), Vector3(0.0, -0.1, 0.0), Color(0.3, 0.25, 0.2))
	Graybox.box(_level, Vector3(20.0, 4.0, 0.2), Vector3(0.0, 2.0, -12.0), Color(0.6, 0.58, 0.52))
	Graybox.box(_level, Vector3(1.2, 0.08, 0.7), Vector3(-0.6, 0.8, -9.6), Color(0.4, 0.28, 0.18))
	for leg: Vector3 in [Vector3(-1.1, 0.4, -9.3), Vector3(-0.1, 0.4, -9.3), Vector3(-1.1, 0.4, -9.9), Vector3(-0.1, 0.4, -9.9)]:
		Graybox.box(_level, Vector3(0.07, 0.8, 0.07), leg, Color(0.4, 0.28, 0.18))
	PsxMaterial.apply_to(_level)
	var dust: AirDust = AirDust.create(_level)
	dust.open_air = 0.6
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_world.add_child(_player)
	await get_tree().create_timer(0.3).timeout
	_eyes = _player.get_node(^"%Camera") as Camera3D
	_eyes.make_current()
	_player.set_process_unhandled_input(false)
	_player.set_physics_process(runs)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var light: Flashlight = _player.get_node(^"%Flashlight") as Flashlight
	if runs:
		await _run(light)
		return
	for kind: StringName in Flashlight.MAKES:
		var torch: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
		torch.data = ItemCatalog.data(kind)
		_world.add_child(torch)
		torch.global_position = _player.global_position
		await get_tree().physics_frame
		_player.inventory.pick_up(torch)
		await get_tree().create_timer(0.3).timeout
		light.use(torch)
		for far: float in [1.0, 3.0, 8.0]:
			await _see("w_%s_%d" % [kind, int(far)], Vector3(3.0, 1.62, -11.9 + far), Vector3(3.0, 1.62, -12.0), true)


## Eight frames of the shadows while somebody runs by.
func _run(light: Flashlight) -> void:
	_player.global_position = Vector3(1.0, 0.1, -3.0)
	light.set_on(true)
	await get_tree().create_timer(0.8).timeout
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	for index: int in 8:
		await get_tree().create_timer(0.1).timeout
		await RenderingServer.frame_post_draw
		var image: Image = get_viewport().get_texture().get_image()
		image.resize(PICTURE.x, PICTURE.y, Image.INTERPOLATE_NEAREST)
		image.save_png("%s/run_%d.png" % [_out, index])
		print("RUN %d lamp %s" % [index, light.position.snapped(Vector3.ONE * 0.001)])


func _his_light() -> void:
	var farmer: FarmsteadFarmer = _level.hunters.farmer
	_level.hunters.wake_farmer(Vector3(84.0, 0.1, -44.0))
	farmer.set_physics_process(false)
	var door: Door = _level.farm.get_node(^"BedroomDoor") as Door
	var into: Vector3 = door.global_basis.z.normalized()
	var middle: Vector3 = door.to_global(HisLight.leaf_of(door).get_center())
	print("DOOR %s z %s leaf %s" % [door.global_position, into, HisLight.leaf_of(door)])
	for side: float in [1.0, -1.0]:
		var eye: Vector3 = middle + into * side * 2.6 + Vector3.UP * 0.5
		for place: Array in [["far", 3.4, 0.6], ["legs", 1.1, 0.12], ["passing", 1.4, -0.9]]:
			farmer.global_position = middle - into * side * float(place[1]) + door.global_basis.x * float(place[2]) + Vector3.DOWN * HisLight.leaf_of(door).size.y * 0.5
			farmer.look_at(farmer.global_position + into * side)
			farmer.reset_physics_interpolation()
			await _see("his_%s_%s" % ["a" if side > 0.0 else "b", place[0]], eye, middle + Vector3.DOWN * 0.7, false)
	# In the cellar: he goes over the head.
	var cellar: Vector3 = Vector3(62.6, -0.2, -43.2)
	farmer.global_position = Vector3(61.4, 0.6, -45.4)
	farmer.reset_physics_interpolation()
	await _see("cellar_before", cellar, Vector3(61.6, -0.3, -47.0), true)
	for step: int in 3:
		farmer.rig().stepped.emit(Vector3(62.6 - 0.7 * step, 0.6, -45.2 - 0.3 * step), 0.3)
		for frame: int in 4:
			await get_tree().create_timer(0.14).timeout
			await _shoot("cellar_%d_%d" % [step, frame])
	# A bulb that swings: the shadows of the meat go round the walls.
	await _see("bulb_still", Vector3(85.0, -1.4, -87.6), Vector3(84.0, -1.9, -96.0), false)
	_level.farm.find_child("farm_basement_bulb", true, false).get_node(^"Swing").kick(0.28, Vector3.RIGHT)
	for frame: int in 6:
		await get_tree().create_timer(0.2).timeout
		await _shoot("bulb_%d" % frame)
	# His shadow comes first: he walks past the end of the cowshed.
	for at: float in [-8.0, -12.0]:
		farmer.global_position = Vector3(38.0, 0.05, at)
		farmer.rotation.y = 0.0
		farmer.reset_physics_interpolation()
		await _see("cowshed_%d" % int(-at), Vector3(38.0, 1.6, -24.0), Vector3(38.0, 1.3, -10.0), false)


func _shoot(called: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.resize(PICTURE.x, PICTURE.y, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/%s.png" % [_out, called])


func _name_lamps() -> void:
	for node: Node in _level.find_children("Light", "Light3D", true, false):
		var lamp: Light3D = node as Light3D
		var body: VisualInstance3D = lamp.get_parent().get_parent() as VisualInstance3D
		print("LAMP %s %s %s energy=%.2f under=%s layers=%x mask=%x shadow=%s" % [lamp.get_parent().name, lamp.global_position.snapped(Vector3.ONE * 0.01), lamp.get_class(), lamp.light_energy, lamp.get_parent().get_parent().name, body.layers if body != null else 0, lamp.shadow_caster_mask, lamp.shadow_enabled])


## For the boxes of RoomLight: rays from a point to every side.
func _name_walls(points: String, is_model: bool) -> void:
	var space: PhysicsDirectSpaceState3D = _level.get_world_3d().direct_space_state
	for one: String in points.split(";"):
		var at: PackedFloat64Array = one.get_slice("|", 1).split_floats(",")
		var from: Vector3 = Vector3(at[0], at[1], at[2])
		var line: String = "WALLS %s" % one
		for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.DOWN, Vector3.UP]:
			var start: Vector3 = RiversideKit.to_world(from) if is_model else from
			var end: Vector3 = RiversideKit.to_world(from + way * 60.0) if is_model else from + way * 60.0
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(start, end, 1))
			var far: float = start.distance_to(hit["position"]) if not hit.is_empty() else INF
			line += "  %s%.2f" % [["-x ", "+x ", "-z ", "+z ", "-y ", "+y "][[Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.DOWN, Vector3.UP].find(way)], (from + way * far).dot(way.abs()) if is_finite(far) else INF]
		print(line)


func _road() -> void:
	_level.cover(false, 0.0)
	await _see("01_town", _level.spawn_point + Vector3(0.0, 1.35, 0.0), _level.spawn_point + Vector3(0.0, 1.0, -20.0), false)
	var bench: Vector3 = _level.couple.global_position
	await _see("02_bench", bench + Vector3(-3.0, 1.5, 2.0), bench + Vector3(0.0, 0.6, 0.0), false)
	var bikes: Vector3 = (get_tree().get_nodes_in_group(&"vehicles")[0] as Node3D).global_position
	await _see("02_bikes", bikes + Vector3(-1.6, 1.3, 1.8), bikes + Vector3(0.2, 0.2, -0.6), false)
	_level.set_night(true)
	var road: Vector3 = _level.far_spot(0)
	await _see("03_road", road + Vector3(0.0, 1.35, 0.0), RiversideKit.to_world(Vector3(1576.0, 11.0, -90.0)), false)
	for view: String in ROAD:
		if view == "06_toilet":
			_level.story.claws.set_physics_process(false)
			_level.story.claws._apply_state(ToiletScare.State.REACHING, 3.0, 0.0)
		await _see(view, RiversideKit.to_world(ROAD[view][0]), RiversideKit.to_world(ROAD[view][1]), ROAD[view][2])
	await _see("12_forecourt", RiversideKit.to_world(Vector3(1571.0, 10.9, -86.0)), RiversideKit.to_world(Vector3(1578.0, 9.8, -98.0)), false)
	var bridge: Vector3 = (_level.find_child("marker_bridge_entry", true, false) as Node3D).global_position
	await _see("07_bridge", bridge + Vector3(0.0, 1.6, 0.0), RiversideKit.to_world(BridgeCollapse.HILL_FOOT) + Vector3.UP, false)


	for lamp: String in ["light_u_00", "light_u_02"]:
		await _see_lamp("32_" + lamp, lamp, Vector3(2.0, -1.3, 7.0))
	await _see_lamp("33_canopy", "light_u_azs_01_canopy", Vector3(6.0, -2.3, 5.0))
	await _see_lamp("34_sign", "light_d_sign_directions_1", Vector3(5.0, -2.2, 1.0))


## A lamp of the map, from so far beside it.
func _see_lamp(view: String, lamp: String, from: Vector3) -> void:
	var at: Vector3 = (_level.find_child(lamp, true, false) as Node3D).global_position
	await _see(view, at + from, at + Vector3.DOWN * 0.4, false)


func _steppe() -> void:
	var story: SteppeStory = _level.story
	var start: Vector3 = _mark("spawn_loc03") + Vector3(0.0, 1.6, 0.0)
	await _see("08_lamps", start, start + Vector3(30.0, -0.4, 0.0), false)
	await _see("09_row", start + Vector3(-2.0, 6.0, 5.0), start + Vector3(120.0, -4.0, 0.0), false)
	await _see_lamp("35_bus_stop", "light_d_busstop_flicker", Vector3(1.5, -1.0, -7.0))
	await _see_lamp("36_farm_sign", "light_d_sign_farm_flicker", Vector3(-7.0, -2.2, -4.0))
	var way: Vector3 = _on_the_road(44.0) + Vector3(0.0, 1.6, 0.0)
	await _see("09_mid_road", way, way + Vector3(30.0, -0.4, 0.0), false)
	var bikes: Vector3 = _mark("marker_bikes_parked")
	story.fog.clear_to(RoadFog.CLEAR_TREE, 0.0)
	await _see("10_tree", bikes + Vector3(0.0, 1.6, 0.0), _mark("marker_tree_evidence") + Vector3.UP, false)
	await _see("10_tree_torch", bikes + Vector3(0.0, 1.6, 0.0), _mark("marker_tree_evidence") + Vector3.UP, true)
	story.enter_walk_for_test()
	story.reveal.show_done()
	await get_tree().create_timer(1.0).timeout
	var cow: Vector3 = _mark("marker_cow_stage4")
	if _wants("11_grows"):
		await _grow(cow, bikes)
	await _see("11_reveal", bikes + Vector3(4.0, 1.6, 0.0), cow + Vector3.UP * 2.0, false)
	await _see("11_reveal_near", cow + (bikes - cow).normalized() * 12.0 + Vector3.UP * 1.6, cow + Vector3.UP * 2.0, false)


## The middle of the road so far along it (world x).
func _on_the_road(x: float) -> Vector3:
	var way: PackedVector3Array = SteppeKit.markers(_level.steppe, "path_road_")
	for index: int in way.size() - 1:
		if way[index].x <= x and way[index + 1].x > x:
			return way[index].lerp(way[index + 1], inverse_lerp(way[index].x, way[index + 1].x, x))
	return way[0]


## The moment she changes, a picture every few tenths of a second.
func _grow(cow: Vector3, bikes: Vector3) -> void:
	await _see("11_grows_before", cow + (bikes - cow).normalized() * 14.0 + Vector3.UP * 1.6, cow + Vector3.UP * 2.0, false)
	_level.story.reveal._apply_shake()
	for shot: int in 8:
		await get_tree().create_timer(0.12).timeout
		await _shoot("11_grows_%d" % shot)
		print("LAMP %.2f" % _level.story.reveal._lamp.light_energy)


func _mark(called: String) -> Vector3:
	return SteppeKit.marker(_level.steppe, called)


func _wants(view: String) -> bool:
	return _only.is_empty() or _only.has(view.get_slice("_", 0)) or _only.has(view)


## The player stands so that the eyes are at `eye`, the torch lit or put away.
func _see(view: String, eye: Vector3, look: Vector3, torch: bool) -> void:
	if not _wants(view):
		return
	var light: Flashlight = _player.get_node(^"%Flashlight") as Flashlight
	if light.is_on != torch:
		if torch:
			light.set_on(true)
		else:
			light.stow()
	var way: Vector3 = look - eye
	_player.rotation = Vector3(0.0, atan2(-way.x, -way.z), 0.0)
	_player.set_pitch(atan2(way.y, Vector2(way.x, way.z).length()))
	for turn: int in 2:
		_player.global_position += eye - _eyes.global_position
		_player.reset_physics_interpolation()
		for frame: int in WARM_UP:
			await get_tree().process_frame
	if torch:
		light.shadow_enabled = light.shadow_enabled and _has_torch_shadow
		await get_tree().create_timer(0.7).timeout
	elif _dark > 0.0:
		await get_tree().create_timer(_dark).timeout
	print(await _measure(view))
	if _counts_cost:
		await _cost(view, light)
	if _names_spots:
		for spot: Node in _level.get_node(^"GroundSpots").get_children():
			var lies: Decal = spot as Decal
			print("SPOT %s %s %s alpha %.2f" % [view, lies.global_position.snapped(Vector3.ONE * 0.01), lies.size, lies.modulate.a])
	if _eyes.global_position.distance_to(eye) > 0.1 or (-_eyes.global_basis.z).angle_to(way) > 0.05:
		push_warning("%s: the eyes are at %s and look %s, not %s and %s" % [view, _eyes.global_position, -_eyes.global_basis.z, eye, way.normalized()])


## Everything, then without one part, turn by turn in the same second: the clock of the graphics card is the same for all.
func _cost(view: String, light: Flashlight) -> void:
	var lamps: LampShadows = _level.get_node(^"LampShadows") as LampShadows
	var spots: Node3D = _level.get_node(^"GroundSpots") as Node3D
	var names: Array[String] = ["all", "no torch shadow", "no lamp shadow", "no spots"]
	var gpu: Array[PackedFloat32Array] = [[], [], [], []]
	var cpu: Array[PackedFloat32Array] = [[], [], [], []]
	var casts: bool = light.shadow_enabled
	lamps.set_process(false)
	for turn: int in 6:
		for part: int in names.size():
			light.shadow_enabled = casts and part != 1
			lamps.choose(_eyes.global_position, 0 if part == 2 else Settings.lamp_shadows())
			spots.visible = part != 3
			for frame: int in 30:
				await get_tree().process_frame
				if frame >= 10:
					gpu[part].append(RenderingServer.viewport_get_measured_render_time_gpu(_world.get_viewport_rid()))
					cpu[part].append(RenderingServer.viewport_get_measured_render_time_cpu(_world.get_viewport_rid()))
	light.shadow_enabled = casts
	spots.visible = true
	lamps.set_process(true)
	var said: String = "COST %s" % view
	for part: int in names.size():
		gpu[part].sort()
		cpu[part].sort()
		said += "  %s %.2f+%.2f" % [names[part], gpu[part][gpu[part].size() / 2], cpu[part][cpu[part].size() / 2]]
	print(said)


func _measure(view: String) -> String:
	var gpu: Array[float] = []
	var cpu: Array[float] = []
	for frame: int in (4 if _is_fast else FRAMES):
		await get_tree().process_frame
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_world.get_viewport_rid()))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(_world.get_viewport_rid()))
	gpu.sort()
	cpu.sort()
	var draws: int = RenderingServer.viewport_get_render_info(_world.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	var shadows: int = RenderingServer.viewport_get_render_info(_world.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.resize(PICTURE.x, PICTURE.y, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/%s.png" % [_out, view])
	var ground: PackedInt32Array = _lumas(image, GROUND)
	var sky: PackedInt32Array = _lumas(image, SKY)
	var whole: PackedInt32Array = _lumas(image, Rect2(0.0, 0.0, 1.0, 1.0))
	return "VIEW %s ground=%d under32=%.0f%% sky=%d all=%d burnt=%.1f%% gpu=%.2f/%.2fms cpu=%.2fms draws=%d shadow=%d" % [
		view, ground[ground.size() / 2], 100.0 * _share(ground, func(luma: int) -> bool: return luma < DARK), sky[sky.size() / 2],
		whole[whole.size() / 2], 100.0 * _share(whole, func(luma: int) -> bool: return luma > BURNT),
		gpu[gpu.size() / 10], gpu[gpu.size() / 2], cpu[cpu.size() / 2], draws, shadows,
	]


static func _lumas(image: Image, part: Rect2) -> PackedInt32Array:
	var data: PackedByteArray = image.get_data()
	var size: Vector2i = image.get_size()
	var values: PackedInt32Array = []
	for y: int in range(int(part.position.y * size.y), int(part.end.y * size.y), 2):
		for x: int in range(int(part.position.x * size.x), int(part.end.x * size.x), 2):
			var at: int = (y * size.x + x) * 3
			values.append(int(data[at] * 0.299 + data[at + 1] * 0.587 + data[at + 2] * 0.114))
	values.sort()
	return values


static func _share(values: PackedInt32Array, holds: Callable) -> float:
	var count: int = 0
	for value: int in values:
		if holds.call(value):
			count += 1
	return float(count) / maxf(values.size(), 1.0)
