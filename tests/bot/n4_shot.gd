extends Node
## Screenshot tour of chapter 4 in a real window (gd-capture): `godot --path . res://tests/bot/n4_shot.tscn -- OUT_DIR`.
## Not a test and not shipped: it builds the same world as `N4Harness`, puts a free camera at fixed viewpoints and saves PNGs.

var _out: String = "user://n4_shots"
var _camera: Camera3D
var _h: N4Harness


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_h = N4Harness.new()
	add_child(_h)
	await _h.start()
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	_camera = Camera3D.new()
	_camera.fov = 70.0
	_h.level.add_child(_camera)
	_camera.make_current()
	for player: Player in _h.players:
		player.visible = false
		player.input_locked = true
		(player.get_node(^"%Camera") as Camera3D).current = false
	_camera.make_current()
	_h.level.zorka.set_physics_process(false)
	await _shot("01_trail", Vector3(0.0, 1.6, -40.0), Vector3(0.0, 1.8, -140.0))
	await _shot("02_trail_head_spawn", Vector3(0.0, 1.7, 8.0), Vector3(0.0, 1.8, -60.0))
	await _shot("03_tower_from_clearing_edge", Vector3(0.0, 1.7, -205.0), Vector3(0.0, 4.0, -262.0))
	await _shot("04_cabin_interior_radio_room", Vector3(0.5, 1.7, -259.5), Vector3(-4.5, 1.2, -263.0))
	await _shot("05_cabin_kitchen", Vector3(0.8, 1.7, -263.0), Vector3(5.0, 1.0, -263.0))
	_h.station.show_silhouette(true)
	await _shot("06_cctv_silhouette_on_monitor", Vector3(-2.6, 1.3, -261.3), Vector3(-5.3, 1.1, -261.3))
	_h.station.show_silhouette(false)
	_h.station.power.cut()
	await get_tree().create_timer(0.3).timeout
	await _shot("07_dark_cabin_after_the_cut", Vector3(0.5, 1.7, -259.5), Vector3(-4.5, 1.2, -263.0))
	await _shot("08_dark_clearing_after_the_cut", Vector3(0.0, 1.7, -240.0), Vector3(0.0, 3.0, -262.0))
	var body_at: Vector3 = N4Rules.PANELS[0] + N4Rules.BODY_OFFSET
	_h.level.body.place(body_at, 1.2)
	_h.level.body.show_to_all(true)
	_h.level.body.set_lying(true)
	_h.level.body.set_torch(true)
	await _shot("09_panel_a_with_the_body", body_at + Vector3(-3.0, 1.7, 5.0), body_at + Vector3(0.0, 0.3, 0.0))
	await _shot("10_panel_a_kiosk_front", N4Rules.PANELS[0] + Vector3(-9.0, 1.7, 8.0), N4Rules.PANELS[0] + Vector3(0.0, 1.2, 0.0))
	await _shot("11_spoke_to_panel_b", N4Rules.TOWER + Vector3(-60.0, 1.7, 0.0), N4Rules.PANELS[1] + Vector3(0.0, 1.5, 0.0))
	_h.station.power.restore()
	await get_tree().create_timer(0.3).timeout
	var cow: Zorka = _h.level.zorka
	cow.visible = true
	cow.global_position = N4Rules.TOWER + Vector3(31.0, 0.0, 6.0)
	cow.rotation.y = -1.2
	await _shot("12_lit_clearing_with_the_cow_at_the_edge", N4Rules.TOWER + Vector3(0.0, 1.7, 8.0), N4Rules.TOWER + Vector3(31.0, 1.2, 6.0))
	await _shot("13_lit_clearing_overview", N4Rules.TOWER + Vector3(-10.0, 9.0, 34.0), N4Rules.TOWER + Vector3(0.0, 2.0, 0.0))
	await _shot("14_lookout_tower_from_below", N4Rules.TOWER + Vector3(25.0, 1.7, 10.0), N4Rules.LOOKOUT_BASE + Vector3(0.0, 18.0, 0.0))
	await _shot("15_forest_among_trunks", Vector3(60.0, 1.7, -300.0), Vector3(60.0, 2.0, -360.0))
	get_tree().quit()


func _shot(label: String, at: Vector3, look: Vector3) -> void:
	_camera.look_at_from_position(at, look)
	for frame: int in 8:
		await get_tree().process_frame
	var image: Image = get_viewport().get_texture().get_image()
	var path: String = "%s/%s.png" % [_out, label]
	image.save_png(path)
	print("SHOT ", path, " ", image.get_size())
