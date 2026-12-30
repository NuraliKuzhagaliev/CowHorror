extends Node3D
## The first half of chapter 1 without standing about, in the real levels, frame by frame, for looking at; and a trial of one
## warm light where the farm lies (docs/CHAPTER1_ALIVE.md, step 0). Not shipped.
## godot --path . --fixed-fps 30 --resolution 960x540 res://tools/capture_alive.tscn -- OUT_DIR case ...

const RIVERSIDE: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const STEPPE: PackedScene = preload("res://levels/steppe_road/steppe_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const STEP: float = 1.0 / 30.0
## The trial light: the colour of the farmer's lantern, so big and so far (metres).
const WARM: Color = Color(1.0, 0.62, 0.28)
const LIGHT_AT: float = 480.0
const LIGHT_SIZE: float = 3.4
## The farm's yard on the farm's map.
const YARD: Vector3 = Vector3(40.0, 6.0, 20.0)

var _out: String
var _level: Node3D
var _player: Player


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	for called: String in args.slice(1):
		await call(StringName(called))
	get_tree().quit()


func _wait(frames: int) -> void:
	for frame: int in frames:
		await get_tree().process_frame


func _shot(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, called])


func _open(scene: PackedScene, at: Vector3) -> void:
	_level = scene.instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = at
	add_child(_player)


func _close() -> void:
	_player.free()
	_level.free()
	await _wait(2)


func _look(at: Vector3) -> void:
	var to: Vector3 = at - (_player.global_position + Vector3.UP * 1.6)
	_player.rotation.y = atan2(-to.x, -to.z)
	_player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


# ---- what is built ----------------------------------------------------------------------------------------------------

## The list of his files, the first picture, the half of his bar.
func opening() -> void:
	_open(RIVERSIDE, RiversideKit.SPAWN + Vector3.UP * 0.4)
	var story: RiversideStory = _level.get(&"story") as RiversideStory
	story.set_physics_process(false)
	var marks: Array[float] = [0.4, 1.6, 2.9, 3.4, 4.0, 4.7, 5.6, 7.5]
	var clock: float = 0.0
	var next: int = 0
	var is_out: bool = false
	while clock < 40.0 and story.phase == RiversideStory.Phase.GATHER:
		story.tick(STEP)
		await _wait(1)
		clock += STEP
		if next < marks.size() and clock >= marks[next]:
			await _shot("opening_%d_at_%.1f" % [next, marks[next]])
			next += 1
		if clock > 6.0:
			_player.global_position = story.friend.global_position + story.friend.global_basis.z * 1.7
			_look(story.friend.global_position + Vector3.UP * 1.15)
		if story.half.step == HalfBar.Step.HELD_OUT and not is_out:
			is_out = true
			for frame: int in 30:
				story.tick(STEP)
				_look(story.friend.global_position + Vector3.UP * 1.15)
				await _wait(1)
			await _shot("half_bar")
			var his: Vector3 = story.friend.global_position
			print("BAR he %s reach %s palm %s item %s seen %s" % [his, story.friend.reach - his, story.friend.left_palm() - his,
				story.half.item.global_position - his, story.half.item.is_visible_in_tree()])
			var eye: Camera3D = Camera3D.new()
			eye.fov = 35.0
			add_child(eye)
			var palm: Vector3 = story.friend.left_palm()
			var out: Vector3 = ((palm - his) * Vector3(1.0, 0.0, 1.0)).normalized()
			eye.global_position = palm + out * 0.7 + out.cross(Vector3.UP) * 0.5 + Vector3.UP * 0.35
			eye.look_at(palm)
			eye.make_current()
			await _wait(3)
			await _shot("half_bar_side")
			break
	await _close()


## He rides beside, looked at from the saddle and from outside.
func beside() -> void:
	_open(RIVERSIDE, RiversideKit.ROUTE[0] + Vector3.UP * 0.3)
	var story: RiversideStory = _level.get(&"story") as RiversideStory
	story.set_physics_process(false)
	story.intro.end()
	_level.call(&"cover", false, 0.0)
	await _wait(20)
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	bike.seat(_player)
	await _wait(4)
	bike.set_physics_process(false)
	var way: PackedVector3Array = story.on_ground(RiversideStory.first_ride(), false)
	var eye: Camera3D = Camera3D.new()
	add_child(eye)
	var along: float = 0.0
	for frame: int in 420:
		along += 5.5 * STEP
		bike.global_position = PathWalker.point_at(way, along)
		var heading: Vector3 = PathWalker.heading_at(way, along)
		bike.rotation.y = PathWalker.yaw_of(heading)
		bike.reset_physics_interpolation()
		story.tick(STEP)
		await _wait(1)
		if frame in [240, 330, 400]:
			await _shot("beside_%d_ahead" % frame)
			var to: Vector3 = story.friend.global_position + Vector3.UP * 1.3 - _player.view_transform().origin
			_player.turn_view(wrapf(PathWalker.yaw_of(to) - PathWalker.yaw_of(-_player.view_transform().basis.z), -PI, PI) * 0.8, 0.0)
			await _wait(3)
			await _shot("beside_%d_to_him" % frame)
			eye.global_position = bike.global_position + heading * 5.0 + Vector3.UP * 1.8
			eye.look_at(bike.global_position + Vector3.UP * 0.9)
			eye.make_current()
			await _wait(2)
			await _shot("beside_%d_from_before" % frame)
			_player.camera().make_current()
	await _close()


## Arman's mug: on his handlebar beside one, on one's own, he flees with a look back, he listens at night with his back to one.
func mug() -> void:
	_open(RIVERSIDE, RiversideKit.ROUTE[0] + Vector3.UP * 0.3)
	var story: RiversideStory = _level.get(&"story") as RiversideStory
	story.set_physics_process(false)
	story.intro.end()
	_level.call(&"cover", false, 0.0)
	await _wait(20)
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	bike.seat(_player)
	await _wait(4)
	bike.set_physics_process(false)
	var eye: Camera3D = Camera3D.new()
	add_child(eye)
	var way: PackedVector3Array = story.on_ground(RiversideStory.first_ride(), false)
	story._is_bell_said = true
	await _ride_with(story, bike, way, 0.0, 3.0, 6.4)
	await _from(eye, story.friend.global_position, PathWalker.heading_at(way, story.friend.distance), 2.2, "mug_0_on_his_bike")
	while story.mug.holder == MugGame.ARMAN and _rode < 120.0:
		await _ride_with(story, bike, way, _rode, STEP, 6.4)
	await _wait(2)
	await _shot("mug_1_hung_on_me")
	await _ride_with(story, bike, way, _rode, 0.7, 6.4)
	_player.set_pitch(-0.75)
	await _wait(2)
	await _shot("mug_2_down_at_my_bar")
	_player.set_pitch(-0.05)
	await _from(eye, bike.global_position, PathWalker.heading_at(way, _rode), 1.5, "mug_3_my_bar_close")
	await _ride_with(story, bike, way, _rode, 1.4, 6.4)
	await _shot("mug_4_he_is_off")
	# He has it again, seen from the saddle behind him.
	story.set(&"_line", 9)
	story.mug._apply(MugGame.ARMAN, MugGame.Stage.CARRIED, false)
	for far: float in [3.0, 7.0]:
		story.friend.distance = _rode + far
		await _ride_with(story, bike, way, _rode, 0.4, 6.4)
		await _shot("mug_9_he_has_it_%d" % int(far))
	# The night road.
	story.friend.mount()
	_level.call(&"begin_at_night")
	story.mug._apply(1, MugGame.Stage.CARRIED, false)
	story.talk.stop()
	story._go(RiversideStory.ROUTE_FAR, 0.0, RiversideStory.Phase.FAR_RIDE)
	story._is_bridge_seen = true
	story.mug.begin_the_night()
	way = story._route
	var end: float = PathWalker.length(way)
	story.friend.distance = end - MugGame.QUIET_FROM - 6.0
	await _ride_with(story, bike, way, end - MugGame.QUIET_FROM - 14.0, 4.0, 5.0)
	await _shot("mug_5_he_listens")
	await _ride_with(story, bike, way, _rode, 3.0, 2.8)
	await _shot("mug_6_closer")
	while story.mug.in_reach(_player) != MugGame.ARMAN and story.mug.holder != MugGame.ARMAN:
		await _ride_with(story, bike, way, _rode, STEP, 2.8)
	await _shot("mug_7_in_reach")
	await _from(eye, story.friend.global_position, PathWalker.heading_at(way, story.friend.distance), 2.4, "mug_8_from_before")
	print("MUG diary %s" % [story.mug.diary])
	await _close()


## Where the bots' bikes ran against something on the way to the bridge.
func block() -> void:
	var at: Vector3 = Vector3(-18.9, 9.2, -1114.1)
	_open(RIVERSIDE, at + Vector3(0.0, 0.3, -4.0))
	var story: RiversideStory = _level.get(&"story") as RiversideStory
	story.set_physics_process(false)
	_level.call(&"begin_at_night")
	_level.call(&"cover", false, 0.0)
	await _wait(20)
	_player.set_physics_process(false)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.omni_range = 25.0
	lamp.light_energy = 3.0
	add_child(lamp)
	lamp.global_position = at + Vector3.UP * 5.0
	var eye: Camera3D = Camera3D.new()
	add_child(eye)
	for side: int in 2:
		eye.global_position = at + Vector3(-5.0 if side == 0 else 5.0, 5.0, -5.0)
		eye.look_at(at)
		eye.make_current()
		await _wait(3)
		await _shot("block_%d" % side)
	# From above, the way in white: a post beside it is as good as a wall to a bike.
	for step: int in 60:
		var ball: MeshInstance3D = MeshInstance3D.new()
		var dot: SphereMesh = SphereMesh.new()
		dot.radius = 0.12
		dot.height = 0.24
		ball.mesh = dot
		add_child(ball)
		ball.global_position = PathWalker.point_at(story.on_ground(RiversideStory.ROUTE_BACK), 25.0 + step) + Vector3.UP * 0.2
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 44.0
	eye.global_position = at + Vector3(-5.0, 30.0, -12.0)
	eye.look_at(at + Vector3(-5.0, 0.0, -12.0), Vector3.FORWARD)
	await _wait(3)
	await _shot("block_top")
	print("BLOCK model %s, way %s" % [RiversideKit.to_model(at), RiversideStory.ROUTE_BACK])
	lamp.queue_free()
	await _close()


var _rode: float = 0.0


## The player's bike rolls down the middle of the way from this metre for so long.
func _ride_with(story: RiversideStory, bike: Vehicle, way: PackedVector3Array, from: float, seconds: float, speed: float) -> void:
	_rode = from
	for frame: int in ceili(seconds / STEP):
		_rode += speed * STEP
		var heading: Vector3 = PathWalker.heading_at(way, _rode)
		bike.global_position = PathWalker.point_at(way, _rode) + heading.cross(Vector3.UP) * 0.3
		bike.rotation.y = PathWalker.yaw_of(heading)
		bike.speed = speed
		bike.reset_physics_interpolation()
		story.tick(STEP)
		await _wait(1)


## From before and a little aside, at the handlebar.
func _from(eye: Camera3D, at: Vector3, heading: Vector3, far: float, called: String) -> void:
	eye.global_position = at + heading * far + heading.cross(Vector3.UP) * -far * 0.45 + Vector3.UP * 1.25
	eye.look_at(at + Vector3.UP * 0.85 + heading * 0.3)
	eye.make_current()
	await _wait(2)
	await _shot(called)
	_player.camera().make_current()


## Down the hill without pedalling, from the saddle: the bikes where they are put after the fall, the old sign, his hand.
func hill() -> void:
	_open(RIVERSIDE, RiversideKit.to_world(Vector3(1498.6, 6.6, 10.0)))
	var story: RiversideStory = _level.get(&"story") as RiversideStory
	_level.call(&"begin_at_night")
	_level.call(&"cover", false, 0.0)
	await _wait(30)
	_player.global_position = RiversideKit.to_world(Vector3(1498.6, 6.6, 10.0))
	for index: int in 4:
		(_level.get_node("Bike%d" % index) as Vehicle).return_to(RiversideKit.to_world(Vector3(1505.6, 9.7, -53.0)) + Vector3(-0.8 * index - 12.0, 0.3, 0.0))
	story.collapse._apply_state(BridgeCollapse.State.FALLING, 60.0)
	story.friend.place(RiversideKit.to_world(Vector3(1500.6, 7.0, 4.6)), 0.0)
	story._go(RiversideStory.ROUTE_OVER.slice(8), 0.0, RiversideStory.Phase.CROSSING)
	var next: int = 0
	var clock: float = 0.0
	while clock < 40.0 and not story.collapse.is_way_back_gone():
		await _wait(1)
		clock += STEP
	print("HILL the bridge is gone after %.1f s" % clock)
	clock = 0.0
	var bike: Vehicle = _level.get_node(^"Bike0") as Vehicle
	while clock < 60.0 and story.phase < RiversideStory.Phase.SKIP or story.phase == RiversideStory.Phase.SIGN:
		await _wait(1)
		clock += STEP
		if next == 0 and clock > 9.5:
			next = 1
			_look(bike.global_position + Vector3.UP * 0.6)
			await _wait(2)
			await _shot("hill_0_the_bikes")
			bike.seat(_player)
			# One push on the pedals, no more.
			Input.action_press(&"move_forward")
			await _wait(12)
			Input.action_release(&"move_forward")
		elif next >= 1 and next < 9 and clock > 10.5 + 1.6 * next:
			await _shot("hill_%d_%.0f_kmh" % [next, bike.speed * 3.6])
			print("HILL %.1f s: %.1f m/s, pedals %.1f, he %.1f m behind" % [clock, bike.speed, bike.controls.y, _player.global_position.distance_to(story.friend.global_position)])
			next += 1
		if next >= 1 and _player.vehicle != null:
			# Only the handlebar, along the road.
			var way: PackedVector3Array = story.on_ground(RiversideStory.ROUTE_OVER.slice(8) + RiversideStory.ROUTE_ROAD.slice(1))
			var ahead: Vector3 = PathWalker.point_at(way, PathWalker.project(way, bike.global_position) + 5.0) - bike.global_position
			bike.rotation.y = lerp_angle(bike.rotation.y, PathWalker.yaw_of(ahead), 0.15)
	print("HILL at the end after %.1f s, heard %s" % [clock, story.narrator.heard])
	await _close()


## The black between the evening and the night, as the whole game shows it.
func title() -> void:
	var main: Node = (load("res://core/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _wait(60)
	main.call(&"_start_story")
	await _wait(200)
	for menu: Node in main.find_children("*", "MainMenu", true, false):
		(menu as MainMenu).dismiss()
	await _shot("title_0_the_start")
	var level: Node = main.get_node(^"Screen/SubViewport/Level")
	var story: RiversideStory = level.get(&"story") as RiversideStory
	story.intro.end()
	(level.get_node(^"Bike0") as Vehicle).seat(Graybox.players(get_tree())[0])
	await _wait(90)
	print("TITLE cut from phase %d" % story.phase)
	level.call(&"cut_to_far")
	while not bool(level.get(&"is_night")):
		await _wait(1)
	for number: int in 6:
		await _wait(25)
		await _shot("title_%d" % (number + 1))
	main.queue_free()
	await _wait(3)


# ---- the hill and the trial of the light ---------------------------------------------------------------------------------

## One warm point, not dimmed by the fog, towards `at`; `bare` a lone hard point, else with a soft glow.
func _light(from: Vector3, at: Vector3, is_through: bool) -> Array[MeshInstance3D]:
	var made: Array[MeshInstance3D] = []
	var towards: Vector3 = (at - from).normalized()
	for part: Vector2 in [Vector2(LIGHT_SIZE, 1.0), Vector2(LIGHT_SIZE * 4.0, 0.28)]:
		var look: StandardMaterial3D = StandardMaterial3D.new()
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		look.disable_fog = true
		look.no_depth_test = is_through
		var fade: GradientTexture2D = GradientTexture2D.new()
		fade.fill = GradientTexture2D.FILL_RADIAL
		fade.fill_from = Vector2(0.5, 0.5)
		fade.fill_to = Vector2(1.0, 0.5)
		fade.gradient = Gradient.new()
		fade.gradient.set_color(0, WARM * part.y)
		fade.gradient.set_color(1, Color.BLACK)
		look.albedo_texture = fade
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2.ONE * part.x
		quad.material = look
		var mesh: MeshInstance3D = MeshInstance3D.new()
		mesh.mesh = quad
		add_child(mesh)
		mesh.global_position = from + towards * LIGHT_AT
		made.append(mesh)
	return made


## From here one looks towards the farm, without the light and with it.
func _trial(called: String, stands: Vector3, farm: Vector3, turn: float = 0.0) -> void:
	_player.global_position = stands + Vector3.UP * 0.2
	_look(farm)
	_player.rotation.y += turn
	await _wait(25)
	_look(farm)
	_player.rotation.y += turn
	await _wait(2)
	await _shot("light_%s_without" % called)
	for is_through: bool in [false, true]:
		var eye: Camera3D = _player.camera()
		var made: Array[MeshInstance3D] = _light(eye.global_position, farm, is_through)
		await _wait(3)
		await _shot("light_%s_%s" % [called, "through" if is_through else "with"])
		var on: Vector2 = eye.unproject_position(made[0].global_position) / get_viewport().get_visible_rect().size
		print("LIGHT %s on the screen %s, far %.0f, current %s, behind %s" % [called, on, eye.far, eye.is_current(), _hit(made[0].global_position)])
		for mesh: MeshInstance3D in made:
			mesh.free()


func _hit(at: Vector3) -> String:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(_player.camera().global_position, at, 1)
	query.exclude = [_player.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return "nothing" if hit.is_empty() else "%s at %.0f m" % [(hit["collider"] as Node).name, _player.global_position.distance_to(hit["position"] as Vector3)]


func light() -> void:
	_open(RIVERSIDE, RiversideKit.to_world(Vector3(1498.6, 6.6, 10.0)))
	(_level.get(&"story") as RiversideStory).set_physics_process(false)
	_level.call(&"begin_at_night")
	_level.call(&"cover", false, 0.0)
	await _wait(40)
	# The road goes on to the steppe where it ends here; the farm lies ahead and to the right of it, as on the steppe's map.
	var end: Vector3 = RiversideKit.to_world(RiversideStory.ROUTE_ROAD[2])
	var on: Vector3 = (end - RiversideKit.to_world(RiversideStory.ROUTE_ROAD[1])).normalized()
	var farm: Vector3 = end + on * 685.0 + on.cross(Vector3.UP) * 540.0 + Vector3.UP * 8.0
	await _trial("1_hill", RiversideKit.to_world(Vector3(1498.6, 6.5, 12.0)), farm)
	await _trial("5_before_station", RiversideKit.to_world(Vector3(1500.0, 9.6, -63.0)), RiversideKit.to_world(Vector3(1560.0, 11.0, -90.0)))
	await _close()
	_open(STEPPE, Vector3(-300.0, 6.5, 0.4))
	var story: SteppeStory = _level.get(&"story") as SteppeStory
	story.set_physics_process(false)
	story.friend.visible = false
	await _wait(40)
	farm = FieldJoin.TO_FARM.affine_inverse() * YARD
	print("LIGHT the farm on the steppe's map %s" % farm)
	var way: PackedVector3Array = story.ground_route(story.road_way())
	await _trial("2_steppe_road", PathWalker.point_at(way, 60.0), farm)
	await _trial("3_bus_stop", PathWalker.point_at(way, story.events.holds_him_at(way)), farm)
	story.fog.level = 1.0
	await _trial("3_bus_stop_in_fog", PathWalker.point_at(way, story.events.holds_him_at(way)), farm)
	story.fog.level = 0.0
	await _trial("4_turn", SteppeKit.marker(_level.get(&"steppe") as Node3D, "marker_bikes_parked") + Vector3(110.0, 0.5, 0.0), farm)
	await _close()
