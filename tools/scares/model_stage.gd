extends Node
## Not shipped. Puts a model of a scare before the camera as the player will see it: the PS1 material, the final screen
## effect, 640x360 stretched to the window, a dark room and one hard light. The shots are a JSON list:
##   godot --path . --resolution 1280x720 res://tools/scares/model_stage.tscn -- SHOTS.json OUT_FOLDER [only,these]
## A shot: name, model (res:// or a file), eye, look, fov, lamp {at, look, energy, colour, angle}, fill (the light of the
## night), turn (degrees), shapes {mouth_open: 1}, clip, at (seconds) or strip (so many pictures over the clip), hide [meshes],
## show [meshes], walk (metres the body covers in the clip), wall (a wall so far behind it),
## coat (the farmer wears it).

const POST: Shader = preload("res://assets/shaders/psx_post.gdshader")
const PICTURE: Vector2i = Vector2i(640, 360)

var _world: SubViewport
var _camera: Camera3D
var _lamp: SpotLight3D
var _air: Environment
var _wall: MeshInstance3D
var _coat: MeshInstance3D
var _loaded: Dictionary[String, Node3D] = {}


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var shots: Array = JSON.parse_string(FileAccess.get_file_as_string(args[0])) as Array
	var only: PackedStringArray = args[2].split(",") if args.size() > 2 else PackedStringArray()
	DirAccess.make_dir_recursive_absolute(args[1])
	get_window().unfocusable = true
	Settings.psx_effect = PsxMaterial.Effect.DEFAULT
	Settings.psx_dither = true
	Settings.brightness = 1.0
	Settings.apply()
	_build_screen()
	_build_room()
	for one: Variant in shots:
		var shot: Dictionary = one as Dictionary
		if only.is_empty() or only.has(String(shot["name"])):
			await _take(shot, "%s/%s.png" % [args[1], shot["name"]])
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
	_world.positional_shadow_atlas_size = 2048
	screen.add_child(_world)
	add_child(screen)


func _build_room() -> void:
	var sky: WorldEnvironment = WorldEnvironment.new()
	_air = Environment.new()
	_air.background_mode = Environment.BG_COLOR
	_air.background_color = Color(0.006, 0.007, 0.009)
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_air.ambient_light_color = Color(0.55, 0.65, 0.8)
	sky.environment = _air
	_world.add_child(sky)
	_camera = Camera3D.new()
	_camera.near = 0.02
	_world.add_child(_camera)
	_lamp = SpotLight3D.new()
	_lamp.shadow_enabled = true
	_lamp.shadow_bias = 0.02
	_lamp.spot_range = 9.0
	_world.add_child(_lamp)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 0.19, 0.17)
	for is_floor: bool in [true, false]:
		var sheet: MeshInstance3D = MeshInstance3D.new()
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = Vector2(14.0, 14.0)
		plane.material = material
		sheet.mesh = plane
		_world.add_child(sheet)
		if not is_floor:
			sheet.rotation.x = PI / 2.0
			_wall = sheet
	PsxMaterial.apply_to(_world)


func _model(path: String) -> Node3D:
	if _loaded.has(path):
		return _loaded[path]
	var made: Node3D
	if path.begins_with("res://"):
		made = (load(path) as PackedScene).instantiate() as Node3D
	else:
		var reader: GLTFDocument = GLTFDocument.new()
		var state: GLTFState = GLTFState.new()
		reader.append_from_file(path, state)
		made = reader.generate_scene(state) as Node3D
	_world.add_child(made)
	if path.ends_with("char_farmer.glb"):
		_coat = ScareFace.dress(made)
	for node: Node in made.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			var paint: StandardMaterial3D = mesh.get_active_material(surface) as StandardMaterial3D
			if paint != null:
				paint.cull_mode = BaseMaterial3D.CULL_BACK
	PsxMaterial.apply_to(made)
	_loaded[path] = made
	return made


func _take(shot: Dictionary, path: String) -> void:
	for other: Node3D in _loaded.values():
		other.hide()
	var model: Node3D = _model(String(shot["model"]))
	model.show()
	model.position = _vector(shot.get("place", [0, 0, 0]))
	model.rotation_degrees = Vector3(0.0, float(shot.get("turn", 0.0)), float(shot.get("roll", 0.0)))
	_wall.position = Vector3(0.0, 3.0, -float(shot.get("wall", 2.5)))
	_wall.visible = not shot.has("no_wall")
	_air.ambient_light_energy = float(shot.get("fill", 0.05))
	_camera.fov = float(shot.get("fov", 75.0))
	_camera.position = _vector(shot["eye"])
	_camera.look_at(_vector(shot["look"]), _vector(shot.get("up", [0, 1, 0])))
	var lamp: Dictionary = shot.get("lamp", {}) as Dictionary
	_lamp.position = _vector(lamp.get("at", [0.7, 1.4, 1.2]))
	_lamp.look_at(_vector(lamp.get("look", shot["look"])), Vector3(0.01, 1.0, 0.0))
	_lamp.light_energy = float(lamp.get("energy", 3.0))
	_lamp.light_color = Color(String(lamp.get("colour", "ffeccc")))
	_lamp.spot_angle = float(lamp.get("angle", 40.0))
	var shapes: Dictionary = shot.get("shapes", {}) as Dictionary
	var hidden: Array = shot.get("hide", []) as Array
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		mesh.visible = not hidden.has(String(mesh.name))
		for index: int in mesh.get_blend_shape_count():
			mesh.set_blend_shape_value(index, float(shapes.get(String((mesh.mesh as ArrayMesh).get_blend_shape_name(index)), 0.0)))
	if _coat != null:
		_coat.visible = shot.has("coat")
	var players: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	var player: AnimationPlayer = players[0] as AnimationPlayer if not players.is_empty() else null
	var count: int = int(shot.get("strip", 1))
	var clip: String = String(shot.get("clip", ""))
	var sheet: Image = null
	var columns: int = int(shot.get("columns", 4))
	for picture: int in count:
		if player != null and clip != "":
			var length: float = player.get_animation(clip).length
			var at: float = float(shot.get("at", 0.0)) if count == 1 else length * picture / float(count)
			player.play(clip)
			player.seek(at, true)
			player.pause()
			model.position.z = _vector(shot.get("place", [0, 0, 0])).z + float(shot.get("walk", 0.0)) * at / length
		elif player != null:
			player.stop()
			for skeleton: Node in model.find_children("*", "Skeleton3D", true, false):
				(skeleton as Skeleton3D).reset_bone_poses()
		for frame: int in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image: Image = get_viewport().get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.resize(PICTURE.x, PICTURE.y, Image.INTERPOLATE_NEAREST)
		if count == 1:
			image.save_png(path)
			return
		if sheet == null:
			sheet = Image.create_empty(PICTURE.x * columns, PICTURE.y * ceili(float(count) / columns), false, Image.FORMAT_RGB8)
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, PICTURE), Vector2i(PICTURE.x * (picture % columns), PICTURE.y * floori(float(picture) / columns)))
	sheet.save_png(path)


func _vector(value: Variant) -> Vector3:
	var numbers: Array = value as Array
	return Vector3(float(numbers[0]), float(numbers[1]), float(numbers[2]))
