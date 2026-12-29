extends Node
## Pictures of one dream from the sleeper's eyes, for judging it: the quiet start with the friends, a fork of the way (from
## where one stands, the right mark and a false one from nearer), further off, and all of it again when the place has rotted;
## then the trap of this dream (with "trap" at the end nothing but it), a black figure with open eyes, his shadow and the end
## (with "end" nothing but that). Drawn small, as in the game on the preset LOW. It also prints how bright the lower half of
## each picture is (its median, 0..255, and the share below 16).
## godot --path . --resolution 1280x720 res://tools/maps/dream_view.tscn -- THEME(0-3) OUT_PREFIX [SEED] [trap|end]

const FAR_OFF: Array[Vector3] = [Vector3(34.0, 0.0, -46.0), Vector3(-30.0, 0.0, -16.0), Vector3(26.0, 0.0, -44.0), Vector3(34.0, 0.0, -40.0)]

var _dream: Dream
var _prefix: String
var _screen: SubViewport


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_prefix = args[1]
	_screen = SubViewport.new()
	_screen.size = Vector2i(640, 360)
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_screen.own_world_3d = true
	Settings.quality = Settings.Quality.LOW
	_screen.positional_shadow_atlas_size = Settings.shadow_atlas()
	add_child(_screen)
	_dream = Dream.create(int(args[0]), int(args[2]) if args.size() > 2 else 11, [-1, 1, 2, 3] as Array[int])
	_screen.add_child(_dream)
	_dream.walker.frozen = true
	# The moon of a farm: nothing of it may be seen in the dream.
	var farm_moon: DirectionalLight3D = DirectionalLight3D.new()
	farm_moon.light_energy = 8.0
	farm_moon.light_color = Color.GREEN
	_screen.add_child(farm_moon)
	await _wait(2.5)
	await _shot("a_start")
	_dream.friends.finish()
	_dream.scares.is_quiet = true
	_dream.walker.frozen = false
	if _dream.theme == &"house":
		_dream.walker.place(Vector3(-21.0, 0.1, -16.0))
	elif _dream.theme == &"field":
		_dream.walker.place(Vector3(0.0, 0.1, -13.0))
	while not _dream.way.right_place().is_finite():
		await get_tree().physics_frame
	_dream.walker.frozen = true
	if args.has("trap"):
		await _trap()
		get_tree().quit()
		return
	if args.has("end"):
		_rot_through()
		await _wait(0.5)
		await _the_end()
		get_tree().quit()
		return
	await _views("clean")
	_rot_through()
	await _views("rotten")
	await _watchers()
	var since: int = Time.get_ticks_usec()
	for x: int in 12:
		_dream.world._build(Vector2i(40 + x, 40))
	print("DREAM_VIEW one piece is made in %.1f ms" % ((Time.get_ticks_usec() - since) / 12000.0))
	print("DREAM_VIEW fps %d pieces %d draws %d" % [Engine.get_frames_per_second(), _dream.world.piece_count(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()


func _rot_through() -> void:
	_dream.scale_of_it.known_for = DreamScale.ROT_SECONDS - 1.0
	_dream.scale_of_it.value = 30.0
	_dream.sky_broken = 1.0
	_dream._sky_in = 0.0
	# The scales stand still from here on.
	_dream.set_physics_process(false)
	_dream.world.rot = 1.0
	for one: DreamWorld.Rotting in _dream.world._rotting:
		one.show_rot(1.0)


## A black one with its eyes open; his shadow, a lamp behind; and he himself.
func _watchers() -> void:
	var here: Vector3 = _dream.walker.position
	for metres: float in [2.0, 6.0]:
		var figure: DreamFigure = DreamFigure.shadow()
		_dream.add_child(figure)
		figure.position = DreamWay.flat(here) + Vector3.FORWARD * metres
		figure.face(Vector3.BACK)
		figure.pace(0.0)
		await _wait(0.3)
		figure.open_eyes(1.0)
		_look(here, Vector3.FORWARD, 0.05)
		await _wait(0.1)
		await _shot("w_eyes_%d" % int(metres))
		figure.queue_free()
	_dream.follower.come()
	await _wait(DreamFollower.COMES_AFTER + 1.5)
	var lamp: OmniLight3D = _dream.world.scenery.lamp(_dream.world, here + Vector3(0.6, 2.3, 3.4), DreamHouse.WARM, 1.6, 9.0)
	_look(here, Vector3.FORWARD, -0.45)
	await _wait(1.0)
	await _shot("w_shadow")
	lamp.queue_free()
	await _the_end()


func _the_end() -> void:
	_look(_dream.walker.position, Vector3.FORWARD, 0.0)
	_dream.follower.come_round()
	await _wait(DreamFollower.ROUND_IN + DreamFollower.LUNGE_IN + 0.12)
	await _shot("w_end")
	await _wait(0.35)
	await _shot("w_end_2")


func _trap() -> void:
	_dream.set_physics_process(false)
	if _dream.theme == &"house":
		var way: DreamWayHouse = _dream.way as DreamWayHouse
		var house: DreamHouse = _dream.world.scenery as DreamHouse
		for round: int in 2:
			var key: Vector3i = house.standing().keys().filter(func(one: Vector3i) -> bool: return one.y == -1 and not house.kinds.has(one))[round]
			house.set_kind(key, DreamDoor.Kind.TRAP)
			_look(way._place_of(key, -1.0) + Vector3(1.6, 0.0, 0.0), way._place_of(key, 0.0) - way._place_of(key, -1.0) - Vector3(1.6, 0.0, 0.0), -0.2)
			await _wait(0.5)
			await _shot("t%d_door" % round)
			way._trap_door = key
			way.is_trap_open = true
			_dream.walker.frozen = false
			await _wait(1.0)
			_dream.walker._pitch = -0.35
			await _shot("t%d_from_above" % round)
			Input.action_press(&"move_forward")
			await _wait(4.0)
			Input.action_release(&"move_forward")
			_dream.walker._pitch = 0.1
			await _shot("t%d_below" % round)
			_dream.walker.rotation.y = -PI / 2.0
			await _shot("t%d_low_door" % round)
			(_dream.trap as DreamTrapRoom)._go_back()
			await _wait(0.5)
		return
	var middle: Vector3 = _nearest_trap()
	_look(middle + Vector3(0.0, 0.0, 11.0), Vector3.FORWARD, 0.0)
	await _wait(1.5)
	await _shot("t_before")
	_dream.walker.frozen = false
	if _dream.theme == &"bridge":
		_look(middle + Vector3(-0.75, 0.0, 2.3), Vector3.FORWARD, -0.4)
		await _shot("t_down")
		_dream.walker.place(middle + Vector3(-0.75, -0.5, 0.6))
		await _wait(0.3)
		for landing: int in 5:
			_dream.walker.place(middle + Vector3(0.4, -7.4, -2.3))
			await _wait(0.2)
		_dream.walker.rotation.y = PI
		await _wait(0.3)
		await _shot("t_landing")
		return
	_look(middle + Vector3(0.0, 0.0, 3.0), Vector3.FORWARD, 0.05)
	await _wait(1.0)
	if _dream.theme == &"tree":
		var to: Vector3 = (_dream.trap as DreamTrapCorn)._tree.position - _dream.walker.position
		_dream.walker.rotation.y = atan2(-to.x, -to.z)
	await _wait(1.0)
	await _shot("t_inside")
	if _dream.theme == &"field":
		_look(middle + Vector3(0.0, 0.0, 9.5), Vector3.FORWARD, 0.05)
		await _wait(0.6)
		await _shot("t_backwards")


func _nearest_trap() -> Vector3:
	for reach: int in range(2, 9):
		for x: int in range(-reach, reach + 1):
			for z: int in range(-reach, reach + 1):
				if _dream.world.scenery.is_trap_piece(Vector2i(x, z)):
					return Vector3(x, 0.0, z) * DreamScenery.PIECE
	return Vector3.ZERO


func _views(state: String) -> void:
	var here: Vector3 = _dream.walker.position
	var marks: Array[Vector3] = _marks()
	_look(here, DreamWay.flat(marks[0] - here), 0.02)
	await _lit(true)
	await _shot(state + "_1_fork")
	for index: int in mini(marks.size(), 2):
		var back: Vector3 = DreamWay.flat(here - marks[index]).normalized()
		_look(marks[index] + back * (1.7 if _dream.theme == &"house" else 4.2), -back, -0.3 if _dream.theme == &"house" else 0.0)
		await _lit(index == 0)
		await _shot(state + ("_2_right" if index == 0 else "_3_false"))
	var off: Vector3 = FAR_OFF[DreamRules.THEMES.find(_dream.theme)]
	_look(off, Vector3(0.6, 0.0, -1.0) if _dream.theme != &"house" else Vector3.LEFT, 0.05)
	await _wait(3.0)
	await _shot(state + "_4_far_off")
	_look(here, Vector3.FORWARD, 0.0)


## The right one first, then a false one.
func _marks() -> Array[Vector3]:
	var found: Array[Vector3] = [_dream.way.right_place()]
	if _dream.theme == &"house":
		var way: DreamWayHouse = _dream.way as DreamWayHouse
		for key: Vector3i in (_dream.world.scenery as DreamHouse).kinds:
			if key != way.right_door:
				found.append(way._place_of(key, 0.0))
	else:
		for mark: DreamMark in (_dream.way as DreamWayOpen).marks:
			if not mark.is_right:
				found.append(mark.position)
	return found


## Until the right mark, or a false one, is lit.
func _lit(is_right: bool) -> void:
	await _wait(0.6)
	for frame: int in 900:
		await get_tree().process_frame
		if _dream.theme == &"house":
			for door: DreamDoor in (_dream.world.scenery as DreamHouse).standing().values():
				if door.lit >= 0.99 and (door.kind == DreamDoor.Kind.RIGHT) == is_right:
					return
		else:
			for mark: DreamMark in (_dream.way as DreamWayOpen).marks:
				if mark.is_right == is_right and DreamDoor.light_at(mark._phase, DreamMark.LIT) >= 0.99:
					return


func _look(at: Vector3, way: Vector3, pitch: float) -> void:
	_dream.walker.place(at * Vector3(1.0, 0.0, 1.0) + Vector3.UP * 0.1)
	_dream.walker.rotation.y = atan2(-way.x, -way.z)
	_dream.walker._pitch = pitch


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var picture: Image = _screen.get_texture().get_image()
	print("%s: at %s, rot %.2f, scale %.0f, %s" % [shot_name, _dream.walker.position, _dream.scale_of_it.rot(), _dream.scale_of_it.value, _brightness(picture)])
	picture.save_png("%s%s.png" % [_prefix, shot_name])


## Of the lower half: there is the ground one walks on.
static func _brightness(picture: Image) -> String:
	var ground: Image = picture.get_region(Rect2i(0, picture.get_height() >> 1, picture.get_width(), picture.get_height() >> 1))
	ground.convert(Image.FORMAT_L8)
	var values: PackedByteArray = ground.get_data()
	values.sort()
	return "median %d, below 16: %d %%" % [values[values.size() >> 1], roundi(100.0 * values.bsearch(16) / values.size())]
