extends Node
## Pictures of one dream, for judging it by eye: the quiet start with the friends, then the broken sky, places further off,
## a silhouette and a runner. Drawn small and enlarged, as in the game.
## godot --path . --resolution 1280x720 res://tools/maps/dream_view.tscn -- THEME(0-3) OUT_PREFIX [SEED] [goal]
## With "goal": the way out instead (DreamGoal): from where it begins to call, from nearer, and the last one.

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
	add_child(_screen)
	_dream = Dream.create(int(args[0]), int(args[2]) if args.size() > 2 else 11, [-1, 1, 2, 3] as Array[int])
	_screen.add_child(_dream)
	_dream.walker.frozen = true
	# The moon of a farm: nothing of it may be seen in the dream.
	var farm_moon: DirectionalLight3D = DirectionalLight3D.new()
	farm_moon.light_energy = 8.0
	farm_moon.light_color = Color.GREEN
	_screen.add_child(farm_moon)
	if args.size() > 3 and args[3] == "goal":
		await _way_out()
		get_tree().quit()
		return
	await _wait(2.0)
	await _shot("a_start")
	await _wait(5.0)
	_look(Vector3(0.0, 0.0, 1.0), 0.0, 0.0)
	await _shot("b_parting")
	_dream.friends.finish()
	_dream.scares.set_physics_process(false)
	_look(_dream.world.scenery.realize_at + Vector3(0.3, 0.0, 4.0), 0.4, 0.15)
	await _wait(0.6)
	await _shot("c_gone")
	_dream._sky_in = 0.0
	_dream.sky_broken = 0.45
	_look(Vector3(34.0, 0.0, -40.0), 0.8, 0.2)
	await _wait(1.6)
	await _shot("d_breaking")
	_dream.sky_broken = 1.0
	_look(Vector3(-62.0, 0.0, 30.0), 2.2, 0.05)
	await _wait(1.6)
	await _shot("e_nightmare")
	await _hole()
	_dream.shock(&"jump")
	await _wait(0.6)
	await _shot("e_noise")
	_dream.set_pressure(0.9)
	_dream.scares.set_physics_process(true)
	_dream.scares._run(true)
	await _wait(0.9)
	await _shot("f_runner")
	_dream.walker.tilt_axis = Vector3.BACK
	_dream.walker.tilt = 0.45
	await _shot("g_lean")
	print("DREAM_VIEW fps %d pieces %d draws %d" % [Engine.get_frames_per_second(), _dream.world.piece_count(),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()


## At the edge of the nearest large hole.
func _hole() -> void:
	var holes: DreamHoles = _dream.world.scenery.holes
	for number: int in 4000:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, number * 0.7)
		var at: Vector3 = way * (30.0 + number * 0.02)
		if holes.distance(at.x, at.z) < -0.6:
			while holes.distance(at.x, at.z) < 0.9:
				at -= way * 0.2
			# `_look` steps aside from an edge nearer than a metre.
			at -= way * 0.3
			_look(at, atan2(-way.x, -way.z), -0.5)
			await _wait(1.5)
			await _shot("e_hole")
			return


func _way_out() -> void:
	await _wait(1.0)
	_dream.scares.set_physics_process(false)
	_dream.walker.frozen = false
	await _mark()
	_dream.walker.frozen = true
	await _shot("goal_a_from_the_start")
	_dream.friends.finish()
	await _towards(9.0)
	await _shot("goal_b_nearer")
	_dream.goal.index = DreamRules.GOAL_MARKS - 1
	_dream.sky_broken = 0.6
	_dream._sky_in = 0.0
	_dream.walker.frozen = false
	_dream.goal._look_for_place()
	await _mark()
	_dream.walker.frozen = true
	await _towards(12.0)
	_dream.say(_dream.goal.hint_key())
	await _wait(1.0)
	await _shot("goal_c_last")


func _mark() -> void:
	while _dream.goal.mark == null:
		await get_tree().physics_frame
	await _wait(0.8)


## Stands on the way so many metres before the mark and looks at it.
func _towards(metres: float) -> void:
	var way: PackedVector3Array = _dream.goal.way
	var leg: int = way.size() - 1
	var left: float = metres
	while leg > 1 and way[leg].distance_to(way[leg - 1]) < left:
		left -= way[leg].distance_to(way[leg - 1])
		leg -= 1
	var at: Vector3 = way[leg].move_toward(way[leg - 1], left)
	var to: Vector3 = way[leg] - at
	_look(at, atan2(-to.x, -to.z), 0.05)
	await _wait(0.6)


func _look(at: Vector3, yaw: float, pitch: float) -> void:
	while _dream.world.scenery.holes.distance(at.x, at.z) < 1.0:
		at.x += 1.0
	_dream.walker.place(at + Vector3.UP * 0.1)
	_dream.walker.rotation.y = yaw
	_dream.walker._pitch = pitch


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	print("%s: friends %d realized %s broken %.2f at %s, %d ms" % [shot_name, _dream.friends.count_in_sight(), _dream.is_realized,
		_dream.sky_broken, _dream.walker.position, Time.get_ticks_msec()])
	_screen.get_texture().get_image().save_png("%s%s.png" % [_prefix, shot_name])
