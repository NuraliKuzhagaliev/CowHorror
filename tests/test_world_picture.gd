extends GutTest
## The two ways the world's small picture fills the window (Settings.picture, WorldPicture): kept, applied, and the pixels
## where the computer cannot do the smooth one. Without a window there is no graphics card, so a usual run proves the way
## back to the pixels; the same file run with a window proves the smooth picture.

const MAIN: PackedScene = preload("res://core/main.tscn")
const WINDOW: Vector2 = Vector2(1280.0, 720.0)

var _picture: int
var _quality: int
var _effect: PsxMaterial.Effect


func before_each() -> void:
	_picture = Settings.picture
	_quality = Settings.quality
	_effect = Settings.psx_effect


func after_each() -> void:
	Settings.picture = _picture
	Settings.quality = _quality
	Settings.psx_effect = _effect
	Settings.apply()
	Settings.save()


## Settings as they are read from a file with only this in it.
func _read(rows: Dictionary) -> Node:
	var file: ConfigFile = ConfigFile.new()
	for key: String in rows:
		file.set_value(Settings.SECTION, key, rows[key])
	file.save(Settings.path())
	var fresh: Node = autofree((load("res://autoload/settings.gd") as GDScript).new()) as Node
	fresh.call(&"load_from_disk")
	return fresh


func test_pixels_unless_somebody_chose_otherwise() -> void:
	assert_eq(int(_read({"quality": 1}).get(&"picture")), Settings.Picture.PIXELS as int, "a file from before there was a choice")
	assert_eq(int(_read({"picture": 1}).get(&"picture")), Settings.Picture.SMOOTH as int)
	for broken: Variant in [7, -1, "smooth", 1.0, true]:
		assert_eq(int(_read({"picture": broken}).get(&"picture")), Settings.Picture.PIXELS as int, str(broken))


func test_the_choice_survives_the_file() -> void:
	Settings.picture = Settings.Picture.SMOOTH
	Settings.save()
	Settings.picture = Settings.Picture.PIXELS
	Settings.load_from_disk()
	assert_eq(Settings.picture, Settings.Picture.SMOOTH as int, "also where it cannot be shown")


## A screen of the world as in Main, in a window of 1280x720.
func _screen() -> SubViewportContainer:
	var screen: SubViewportContainer = add_child_autofree(SubViewportContainer.new())
	screen.stretch = true
	screen.size = WINDOW
	screen.add_child(SubViewport.new())
	return screen


func test_both_ways_draw_the_world_at_the_same_pixels() -> void:
	var screen: SubViewportContainer = _screen()
	var world: SubViewport = screen.get_child(0) as SubViewport
	for shrink: int in [2, 3]:
		WorldPicture.show_on(screen, world, shrink, false)
		var drawn: Vector2i = world.size
		assert_eq(drawn, Vector2i(WINDOW) / shrink)
		assert_eq(world.scaling_3d_mode, Viewport.SCALING_3D_MODE_BILINEAR)
		assert_eq(world.scaling_3d_scale, 1.0)
		assert_eq(screen.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
		var words: Vector2 = world.get_visible_rect().size
		WorldPicture.show_on(screen, world, shrink, true)
		assert_eq(world.size, Vector2i(WINDOW), "the finished picture is as big as the window")
		assert_eq(world.scaling_3d_mode, Viewport.SCALING_3D_MODE_FSR2)
		assert_eq(Vector2i(Vector2(world.size) * world.scaling_3d_scale), drawn)
		assert_almost_eq(world.mesh_lod_threshold / world.size.x, 1.0 / drawn.x, 0.0001, "no more triangles than before")
		assert_eq(world.get_visible_rect().size, words, "the words and black sheets of a level keep their size")


## A click on a lock or a fuse of the level lands on the same button.
func test_the_mouse_finds_the_buttons_of_a_level_in_both_pictures() -> void:
	var screen: SubViewportContainer = _screen()
	var world: SubViewport = screen.get_child(0) as SubViewport
	for smooth: bool in [false, true]:
		WorldPicture.show_on(screen, world, 2, smooth)
		var at: Vector2 = world.get_final_transform() * Vector2(320.0, 180.0) * screen.stretch_shrink
		assert_eq(at, WINDOW / 2.0, "the middle is the middle")


func test_the_lowest_level_is_not_too_coarse_for_the_smooth_picture() -> void:
	assert_eq(WorldPicture.shrink_for(4, false), 4)
	assert_eq(WorldPicture.shrink_for(4, true), WorldPicture.SMOOTH_SHRINK_MOST)
	for shrink: int in [2, 3]:
		assert_eq(WorldPicture.shrink_for(shrink, true), shrink)


func test_main_shows_what_is_chosen_if_the_computer_can() -> void:
	var main: Node = add_child_autofree(MAIN.instantiate())
	await wait_process_frames(3)
	var screen: SubViewportContainer = main.get_node(^"Screen") as SubViewportContainer
	var world: SubViewport = main.get_node(^"Screen/SubViewport") as SubViewport
	Settings.quality = Settings.Quality.MEDIUM
	Settings.psx_effect = PsxMaterial.Effect.DEFAULT
	Settings.picture = Settings.Picture.SMOOTH
	Settings.apply()
	var can: bool = WorldPicture.can_be_smooth()
	gut.p("this run %s show the smooth picture" % ("can" if can else "cannot"))
	assert_eq(Settings.is_smooth(), can)
	assert_eq(world.scaling_3d_mode, Viewport.SCALING_3D_MODE_FSR2 if can else Viewport.SCALING_3D_MODE_BILINEAR)
	assert_eq(screen.stretch_shrink, 1 if can else 2)
	assert_eq(Settings.world_grain(), 2 if can else 1)
	assert_eq(is_zero_approx(float(Settings.shader_value(&"psx_jitter_strength"))), can, "the vertices do not snap in it")
	Settings.picture = Settings.Picture.PIXELS
	Settings.apply()
	assert_eq(world.scaling_3d_mode, Viewport.SCALING_3D_MODE_BILINEAR)
	assert_eq(screen.stretch_shrink, 2)
	assert_gt(float(Settings.shader_value(&"psx_jitter_strength")), 0.0, "and do again without it")


func test_the_menu_offers_it_and_shows_pixels_where_there_is_no_other_way() -> void:
	Settings.picture = Settings.Picture.SMOOTH
	var menu: SettingsMenu = add_child_autofree(SettingsMenu.new())
	var words: Array[Node] = menu.find_children("*", "Label", true, false)
	var row: Array[Node] = words.filter(func(label: Node) -> bool: return (label as Label).text == "SET_PICTURE")
	assert_eq(row.size(), 1)
	var choice: OptionButton = row[0].get_parent().get_child(1) as OptionButton
	var can: bool = WorldPicture.can_be_smooth()
	assert_eq(choice.selected, Settings.Picture.SMOOTH as int if can else Settings.Picture.PIXELS as int)
	assert_eq(choice.is_item_disabled(Settings.Picture.SMOOTH), not can)
	var hint: String = "SET_PICTURE_HINT" if can else "SET_PICTURE_ONLY"
	assert_true(words.any(func(label: Node) -> bool: return (label as Label).text == hint))
	choice.item_selected.emit(Settings.Picture.PIXELS)
	assert_eq(Settings.picture, Settings.Picture.PIXELS as int)


func test_every_word_has_both_languages() -> void:
	for language: String in ["en", "ru"]:
		var words: Translation = load("res://localization/light.%s.translation" % language) as Translation
		for key: String in ["SET_PICTURE", "SET_PICTURE_PIXELS", "SET_PICTURE_SMOOTH", "SET_PICTURE_HINT", "SET_PICTURE_ONLY"]:
			assert_ne(String(words.get_message(key)), "", "%s %s" % [key, language])


## Regression: at 1920x1080 a pattern of the picture's own pixels made the smooth picture up to 2 % darker, in stripes.
func test_the_dither_is_as_fine_as_the_screen_in_the_smooth_picture_only() -> void:
	var screen: SubViewportContainer = _screen()
	var last_step: ShaderMaterial = ShaderMaterial.new()
	last_step.shader = load("res://assets/shaders/psx_post.gdshader") as Shader
	screen.material = last_step
	for smooth: bool in [true, false]:
		WorldPicture.show_on(screen, screen.get_child(0) as SubViewport, 2, smooth)
		assert_eq(bool(last_step.get_shader_parameter(&"dither_by_screen")), smooth)


## Regression: a drop as pale as in the pixels all but vanished in the smooth picture.
func test_the_rain_is_as_thick_in_both_pictures() -> void:
	var level: Node3D = add_child_autofree(Node3D.new())
	var storm: Storm = Storm.create(level)
	storm.begin(0.1)
	for picture: int in Settings.Picture.values():
		Settings.picture = picture
		Settings.apply()
		var rain: GPUParticles3D = storm.find_child("Rain", false, false) as GPUParticles3D
		var drop: ShaderMaterial = (rain.draw_pass_1 as QuadMesh).material as ShaderMaterial
		var wanted: float = Storm.DROP_SMOOTH if Settings.is_smooth() else Storm.DROP_COLOUR.a
		assert_almost_eq((drop.get_shader_parameter(&"tint") as Color).a, wanted, 0.001)


## Regression: a burst that went between the physics step and the drawing smeared the cow in the smooth picture.
func test_bursts_and_flashes_go_in_the_physics_step() -> void:
	var at_the_wrong_time: Array[String] = []
	var gone: Array[int] = [0]
	# Only what is made here: the tests before this one are still clearing up.
	var made: Dictionary[int, bool] = {}
	var note: Callable = func(node: Node) -> void: made[node.get_instance_id()] = true
	var watch: Callable = func(node: Node) -> void:
		if node is VisualInstance3D and made.has(node.get_instance_id()):
			gone[0] += 1
			if not Engine.is_in_physics_frame():
				at_the_wrong_time.append(str(node))
	get_tree().node_removed.connect(watch)
	get_tree().node_added.connect(note)
	Vfx.burst(self, Vector3.ZERO, Color.WHITE, 4, 1.0, 0.1, 9.0, 0.1)
	Vfx.flash(self, Vector3.ZERO, Color.WHITE, 1.0, 1.0, 0.1)
	get_tree().node_added.disconnect(note)
	await wait_seconds(0.4)
	get_tree().node_removed.disconnect(watch)
	assert_eq(gone[0], 5)
	assert_eq(at_the_wrong_time, [] as Array[String])
