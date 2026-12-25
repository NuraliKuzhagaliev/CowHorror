class_name TapeLab
extends Node
## The sandbox of the tape package: a night field, a lamp, and a Filmable cow made of boxes 14 m away. Run it to
## film her by hand (`godot --path . res://levels/test/tape_lab.tscn`: Z raises the
## camcorder, it records by itself) or let the tour take screenshots:
##   godot --path . res://levels/test/tape_lab.tscn -- tour OUT_DIR
## Tests build it headless and drive the host functions of `TapeLog` directly.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ITEM_SCENE: PackedScene = preload("res://game/items/world_item.tscn")
const CAMCORDER_DATA: ItemData = preload("res://game/items/data/camcorder.tres")
const COW_DISTANCE: float = 14.0

var player: Player
var camcorder: WorldItem
var cow: Filmable
var lamp: OmniLight3D
var lit_area: LitArea
var world: Node3D
var viewport: SubViewport
var tape: TapeLog
var story: ChapterDirector


func _ready() -> void:
	if ChapterDirector.current == null:
		story = ChapterDirector.new()
		add_child(story)
	if TapeLog.current == null:
		tape = TapeLog.new()
		add_child(tape)
	else:
		tape = TapeLog.current
	ItemTools.register_defaults()
	var container: SubViewportContainer = SubViewportContainer.new()
	container.stretch = true
	container.stretch_shrink = Settings.render_shrink()
	container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(container)
	viewport = SubViewport.new()
	viewport.audio_listener_enable_3d = true
	viewport.handle_input_locally = false
	container.add_child(viewport)
	world = Node3D.new()
	world.name = "World"
	viewport.add_child(world)
	_build_ground()
	_build_cow()
	_build_lamp()
	PsxMaterial.apply_to(world)
	_build_environment()
	_spawn_player()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() >= 2 and args[0] == "tour":
		_tour.call_deferred(args[1])


func _build_ground() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	ground.name = "Ground"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(120.0, 1.0, 120.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	world.add_child(ground)
	_add_box(world, "Floor", Vector3(120.0, 0.1, 120.0), Vector3(0.0, -0.05, 0.0), Color(0.16, 0.18, 0.12))
	for index: int in 8:
		_add_box(world, "Stripe%d" % index, Vector3(0.3, 0.02, 3.0), Vector3(0.0, 0.01, -2.0 - index * 4.0), Color(0.55, 0.55, 0.45))
	for index: int in 6:
		_add_box(world, "Post%d" % index, Vector3(0.2, 1.4, 0.2), Vector3(-7.0, 0.7, -3.0 - index * 5.0), Color(0.3, 0.22, 0.14))


func _build_cow() -> void:
	var root: Node3D = Node3D.new()
	root.name = "Cow"
	root.position = Vector3(0.0, 0.0, -COW_DISTANCE)
	world.add_child(root)
	_add_box(root, "Body", Vector3(1.3, 1.1, 2.4), Vector3(0.0, 1.4, 0.0), Color(0.3, 0.27, 0.26))
	_add_box(root, "Patch", Vector3(1.32, 0.6, 0.9), Vector3(0.0, 1.55, 0.3), Color(0.82, 0.8, 0.74))
	_add_box(root, "Head", Vector3(0.7, 0.7, 0.8), Vector3(0.0, 1.9, 1.5), Color(0.4, 0.34, 0.32))
	_add_box(root, "Horns", Vector3(1.0, 0.1, 0.1), Vector3(0.0, 2.3, 1.45), Color(0.85, 0.8, 0.6))
	for leg: int in 4:
		var x: float = -0.45 if leg % 2 == 0 else 0.45
		var z: float = -0.9 if leg < 2 else 0.9
		_add_box(root, "Leg%d" % leg, Vector3(0.22, 0.9, 0.22), Vector3(x, 0.45, z), Color(0.1, 0.1, 0.11))
	cow = Filmable.new()
	cow.name = "Filmable"
	cow.category = Filmable.Category.ZORKA
	cow.height = 2.2
	root.add_child(cow)


func _build_lamp() -> void:
	_add_box(world, "LampPost", Vector3(0.15, 5.0, 0.15), Vector3(4.0, 2.5, -COW_DISTANCE + 2.0), Color(0.2, 0.2, 0.22))
	lamp = OmniLight3D.new()
	lamp.name = "Lamp"
	lamp.light_color = Color(1.0, 0.82, 0.55)
	lamp.light_energy = 9.0
	lamp.omni_range = 20.0
	lamp.position = Vector3(2.5, 4.5, -COW_DISTANCE + 5.0)
	world.add_child(lamp)
	lit_area = LitArea.new()
	lit_area.name = "LitArea"
	lit_area.size = Vector3(16.0, 8.0, 16.0)
	lit_area.position = Vector3(0.0, 2.0, -COW_DISTANCE)
	lit_area.lamps = [lamp]
	world.add_child(lit_area)


func _build_environment() -> void:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.015, 0.02, 0.035)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.06, 0.07, 0.1)
	environment.ambient_light_energy = 0.8
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.03, 0.04, 0.06)
	environment.fog_density = 0.012
	var holder: WorldEnvironment = WorldEnvironment.new()
	holder.environment = environment
	world.add_child(holder)


func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate() as Player
	player.name = "1"
	player.position = Vector3(0.0, 0.05, 0.0)
	world.add_child(player)
	camcorder = ITEM_SCENE.instantiate() as WorldItem
	camcorder.name = "Camcorder"
	camcorder.data = CAMCORDER_DATA
	camcorder.position = Vector3(0.0, 0.3, -0.8)
	world.add_child(camcorder)
	_pick_up_later.call_deferred()


func _pick_up_later() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	if is_instance_valid(player) and is_instance_valid(camcorder):
		player.inventory.pick_up(camcorder)
		_camera_into_the_hands()


## In the hands and not up at the eyes: the tests and the tour drive the tape themselves.
func _camera_into_the_hands() -> void:
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().is_empty():
		return
	tape.films_by_itself = false
	player.camera_strap.set_process(false)
	player.inventory.raise_strap(true)


func _add_box(parent: Node3D, box_name: String, size: Vector3, at: Vector3, colour: Color) -> MeshInstance3D:
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.name = box_name
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	mesh.material_override = material
	mesh.position = at
	parent.add_child(mesh)
	return mesh


## Turns the street lamp (and the lit area it makes) on or off.
func set_lamp(on: bool) -> void:
	lamp.visible = on


## Moves the player and turns the body to look at `target`.
func put_player(at: Vector3, target: Vector3) -> void:
	player.global_position = at
	var flat: Vector3 = target - at
	player.rotation.y = atan2(-flat.x, -flat.z)
	player.set_pitch(0.0)


# ---- the screenshot tour ----------------------------------------------------------------------------------

func _frames(count: int) -> void:
	for _i: int in count:
		await get_tree().process_frame


func _shot(dir: String, shot_name: String) -> void:
	await _frames(6)
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png("%s/%s.png" % [dir, shot_name])


func _tour(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await _frames(20)
	# 1x, lit
	tape.local_aim(player, camcorder, true)
	await tape_ready()
	tape.host_view(1, true)
	await _shot(dir, "viewfinder_1x")
	# start recording, zoom 6x
	tape.host_record(1, true)
	for _i: int in 5:
		tape.host_zoom(1, 1)
	await _frames(40)
	await _shot(dir, "viewfinder_6x_rec")
	await get_tree().create_timer(3.0).timeout
	tape.host_record(1, false)
	await get_tree().create_timer(1.0).timeout
	# NightShot with the lamp out, close
	set_lamp(false)
	tape.host_night(1)
	put_player(Vector3(0.0, 0.05, -7.0), cow.global_position)
	for _i: int in 4:
		tape.host_zoom(1, -1)
	await _shot(dir, "viewfinder_nightshot")
	tape.host_night(1)
	set_lamp(true)
	put_player(Vector3.ZERO, cow.global_position)
	tape.local_aim(player, camcorder, false)
	await _frames(10)
	# gallery
	var gallery: TapeGallery = TapeGallery.new()
	tape.add_child(gallery)
	gallery.open(player, camcorder, tape)
	await _shot(dir, "gallery")
	gallery.close()
	# playback
	var view: TapePlaybackView = TapePlaybackView.new()
	tape.add_child(view)
	view.begin(tape.top_uids(4))
	await get_tree().create_timer(TapePlayback.INTRO_SECONDS + 1.5).timeout
	await _shot(dir, "playback")
	view.queue_free()
	# upload panel
	var screen: TapeScreen = TapeScreen.new()
	screen.mode = TapeScreen.Mode.UPLOAD_PC
	world.add_child(screen)
	var panel: TapeUploadPanel = TapeUploadPanel.new()
	tape.add_child(panel)
	panel.open(tape, screen)
	panel.toggle(0)
	await _shot(dir, "upload")
	get_tree().quit()


func tape_ready() -> void:
	await _frames(5)
