extends Node
## Not shipped. The four heroes clean and dirty, in the light of the places they are seen in, through the whole chain of the
## picture (640x360, the PS1 look). First person: one hero's own hands, clean on the left half, dirty on the right.
##   godot --path . --resolution 1280x720 res://tools/capture_heroes.tscn -- OUT_FOLDER plain|park|steppe|farm|hands|first|own_park|own_farm

const POST: Shader = preload("res://assets/shaders/psx_post.gdshader")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const LEVELS: Dictionary[String, String] = {
	"park": "res://levels/riverside_road/riverside_road.tscn", "steppe": "res://levels/steppe_road/steppe_road.tscn",
	"farm": "res://levels/farmstead/farmstead.tscn",
}
const APART: float = 0.9

var _out: String
var _world: SubViewport
var _camera: Camera3D
var _level: Node3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().unfocusable = true
	Settings.psx_effect = PsxMaterial.Effect.DEFAULT
	Settings.psx_dither = true
	Settings.brightness = 1.0
	Settings.field_of_view = 75.0
	Settings.apply()
	_build_screen()
	_camera = Camera3D.new()
	_world.add_child(_camera)
	match args[1]:
		"plain", "hands", "first":
			_studio()
		_:
			await _build_level(args[1].trim_prefix("own_"))
	if args[1] == "hands":
		await _hands()
	elif args[1] == "first":
		await _first_person()
	elif args[1].begins_with("own_"):
		await _own_eyes(args[1])
	else:
		await _rows(args[1])
	get_tree().quit()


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
	screen.add_child(_world)
	add_child(screen)


func _studio() -> void:
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.3, 0.32, 0.36)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.75, 0.76, 0.8)
	_world.add_child(sky)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, 30.0, 0.0)
	sun.light_energy = 1.1
	_world.add_child(sun)


## A player is there as in the game: the level's lights, grass and voices ask for one.
func _build_level(which: String) -> void:
	_world.add_child(NoiseSystem.new())
	add_child(Notebook.new())
	_level = (load(LEVELS[which]) as PackedScene).instantiate() as Node3D
	_world.add_child(_level)
	PsxMaterial.apply_to(_level)
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = _level.get(&"spawn_point")
	_world.add_child(player)
	await get_tree().create_timer(1.0).timeout
	(_level.get(&"story") as Node).set_physics_process(false)
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for bounds: Node in _level.find_children("*", "MapBounds", true, false):
		bounds.process_mode = Node.PROCESS_MODE_DISABLED
	if _level.has_method(&"cover"):
		_level.call(&"cover", false, 0.0)
	(player.get_node(^"%Body") as Node3D).hide()


## Everybody in one row: for each the clean one, then the dirty one; the front, the back, then each pair near.
func _rows(which: String) -> void:
	var middle: Vector3 = Vector3.ZERO
	var facing: float = 0.0
	match which:
		"park":
			middle = _level.get(&"spawn_point") + Vector3(0.0, 0.0, -7.0)
		"steppe":
			middle = _level.get(&"spawn_point") + Vector3(0.0, 0.0, -7.0)
		"farm":
			middle = Vector3(76.0, 0.0, -24.0)
	var row: Node3D = Node3D.new()
	_world.add_child(row)
	row.position = middle
	for index: int in 8:
		HeroLook.is_dirty = index % 2 == 1
		var body: KillBody = KillBody.create(index / 2)
		_own_materials(body)
		row.add_child(body)
		body.position.x = (index - 3.5) * APART + (0.05 if index % 2 == 0 else -0.05)
		body.rotation.y = PI + facing
		if which != "plain":
			var hit: Dictionary = _world.find_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(body.global_position + Vector3.UP * 4.0, body.global_position + Vector3.DOWN * 8.0, 1))
			if not hit.is_empty():
				body.global_position.y = hit["position"].y
	var ground: float = (row.get_child(3) as Node3D).global_position.y
	for side: String in ["front", "back"]:
		for one: Node in row.get_children():
			(one as Node3D).rotation.y = PI if side == "front" else 0.0
		await _shoot("%s_%s" % [which, side], Vector3(middle.x, ground + 1.35, middle.z + 4.3), Vector3(middle.x, ground + 0.95, middle.z), 62.0)
	for one: Node in row.get_children():
		(one as Node3D).rotation.y = PI
	if which in ["steppe", "farm"]:
		# At night they are seen by a friend's torch.
		var torch: SpotLight3D = SpotLight3D.new()
		torch.light_color = Color(1.0, 0.93, 0.8)
		torch.light_energy = 2.6
		torch.spot_angle = 42.0
		torch.spot_range = 9.0
		torch.position = Vector3(0.25, -0.2, 0.0)
		_camera.add_child(torch)
	for hero: int in 4:
		var x: float = middle.x + (hero * 2 - 3.0) * APART
		await _shoot("%s_near_%d" % [which, hero], Vector3(x, ground + 1.3, middle.z + 1.7), Vector3(x, ground + 0.98, middle.z), 62.0)


## In the game all wear the same set, and the models of one hero may share their materials; here two sets stand side by side.
func _own_materials(body: KillBody) -> void:
	for mesh: MeshInstance3D in body.meshes():
		for surface: int in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(surface, mesh.get_active_material(surface).duplicate() as Material)


## The own body as its owner sees it, looking down at the open hands.
func _hands() -> void:
	for hero: int in 4:
		var halves: Array[Image] = []
		for dirty: bool in [false, true]:
			HeroLook.is_dirty = dirty
			var body: KillBody = KillBody.create(hero)
			_own_materials(body)
			_world.add_child(body)
			for node: MeshInstance3D in body.meshes():
				node.visible = not HumanRig.is_head_mesh(node.name)
			var skeleton: Skeleton3D = body.skeleton
			(body.model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).stop()
			skeleton.reset_bone_poses()
			body.pose.active = false
			# The arm straight out to the side, away from the body.
			var upper: int = skeleton.find_bone("upper_arm.R") if body.human else skeleton.find_bone("upper_arm.r")
			var arm: Transform3D = skeleton.get_bone_global_rest(upper)
			var out: Vector3 = Vector3.LEFT if body.human else Vector3.RIGHT
			skeleton.set_bone_global_pose(upper, Transform3D(Basis(Quaternion(arm.basis.y.normalized(), out)) * arm.basis, arm.origin))
			for _frame: int in 12:
				await get_tree().process_frame
			# The back of the right hand, then its palm, from as near as the own hands are.
			for palm_side: float in [-1.0, 1.0]:
				var palm: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("palm.R"))
				palm.basis = palm.basis.orthonormalized()
				_camera.fov = 45.0
				_camera.near = 0.02
				_camera.look_at_from_position(palm.origin + palm.basis.z * palm_side * 0.42 - palm.basis.y * 0.02, palm.origin - palm.basis.y * 0.02, palm.basis.y)
				halves.append(await _picture())
			body.free()
		var sheet: Image = Image.create_empty(1280, 360, false, Image.FORMAT_RGB8)
		for index: int in 4:
			sheet.blit_rect(halves[index], Rect2i(160, 0, 320, 360), Vector2i(index * 320, 0))
		sheet.save_png("%s/hands_%d.png" % [_out, hero])


## Everybody's own eyes in the game: the torch in the hand, the look a little down.
func _first_person() -> void:
	_world.add_child(NoiseSystem.new())
	add_child(Notebook.new())
	Graybox.box(_world, Vector3(20.0, 0.2, 20.0), Vector3(0.0, -0.1, 0.0), Color(0.3, 0.27, 0.22))
	for hero: int in 4:
		var sheet: Image = Image.create_empty(1280, 360, false, Image.FORMAT_RGB8)
		for dirty: bool in [false, true]:
			HeroLook.is_dirty = dirty
			var player: Player = PLAYER.instantiate() as Player
			player.name = "1"
			player.character = hero
			_world.add_child(player)
			var torch: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
			torch.data = ItemCatalog.data(&"flashlight")
			_world.add_child(torch)
			await get_tree().physics_frame
			player.inventory.pick_up(torch)
			player.look(Vector2(0.0, 260.0))
			await get_tree().create_timer(1.2).timeout
			_camera = player.camera()
			sheet.blit_rect(await _picture(), Rect2i(0, 0, 640, 360), Vector2i(640 if dirty else 0, 0))
			player.free()
		sheet.save_png("%s/first_%d.png" % [_out, hero])
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## The heroes with a bare arm in a real level, with the torch and the bottle: the look ahead and a little down.
func _own_eyes(called: String) -> void:
	var spot: Vector3 = _level.get(&"spawn_point") if called == "own_park" else Vector3(76.0, 0.6, -24.0)
	HeroLook.is_dirty = called == "own_farm"
	(_world.get_node(^"1") as Player).free()
	for hero: int in [0, 1]:
		var player: Player = PLAYER.instantiate() as Player
		player.name = "1"
		player.character = hero
		player.position = spot
		_world.add_child(player)
		await get_tree().create_timer(0.6).timeout
		for kind: StringName in [&"flashlight", &"bottle"]:
			var thing: WorldItem = StartKit.WORLD_ITEM.instantiate() as WorldItem
			thing.data = ItemCatalog.data(kind)
			_world.add_child(thing)
			await get_tree().physics_frame
			player.inventory.pick_up(thing)
			await get_tree().create_timer(0.8).timeout
		(player.get_node(^"%Flashlight") as Flashlight).set_on(true)
		for look: float in [0.0, -0.5]:
			player.set_pitch(look)
			await get_tree().create_timer(1.5).timeout
			_camera = player.camera()
			var image: Image = await _picture()
			image.resize(1280, 720, Image.INTERPOLATE_NEAREST)
			image.save_png("%s/%s_%d_%s.png" % [_out, called, hero, "ahead" if look == 0.0 else "down"])
		player.free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _picture() -> Image:
	_camera.make_current()
	for frame: int in 6:
		await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.resize(640, 360, Image.INTERPOLATE_NEAREST)
	return image


func _shoot(called: String, eye: Vector3, look: Vector3, fov: float) -> void:
	_camera.fov = fov
	_camera.look_at_from_position(eye, look)
	var image: Image = await _picture()
	image.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	image.save_png("%s/%s.png" % [_out, called])
