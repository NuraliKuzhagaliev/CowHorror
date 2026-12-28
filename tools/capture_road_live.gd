extends Node3D
## The road to the lone tree and what happens there (chapter 1), in the real level, frame by frame, for looking at. Not shipped.
## godot --path . --fixed-fps 30 --resolution 960x540 res://tools/capture_road_live.tscn -- OUT_DIR case ...

const LEVEL: PackedScene = preload("res://levels/steppe_road/steppe_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _story: SteppeStory
var _out: String
var _eye: Camera3D


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_story = _level.get(&"story") as SteppeStory
	_story.set_physics_process(false)
	_eye = Camera3D.new()
	_eye.fov = 62.0
	add_child(_eye)
	await _wait(40)
	for called: String in args.slice(1):
		await call(StringName(called))
	get_tree().quit()


func _wait(frames: int) -> void:
	for frame: int in frames:
		await get_tree().process_frame


func _shot(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, called])


func _mark(called: String) -> Vector3:
	return SteppeKit.marker(_level.get(&"steppe") as Node3D, called)


func _spawn(peer: int, character: int, at: Vector3, towards: Vector3) -> Player:
	var player: Player = PLAYER.instantiate() as Player
	player.name = str(peer)
	player.character = character
	player.position = at
	add_child(player)
	_look(player, towards)
	return player


func _look(player: Player, at: Vector3) -> void:
	var to: Vector3 = at - (player.global_position + Vector3.UP * (player.get_node(^"%Stance") as Stance).eye_height)
	player.rotation.y = atan2(-to.x, -to.z)
	player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))


## Somebody in the saddle turns their head.
func _aim(player: Player, at: Vector3) -> void:
	var view: Transform3D = player.view_transform()
	var to: Vector3 = at - view.origin
	player.turn_view(wrapf(PathWalker.yaw_of(to) - PathWalker.yaw_of(-view.basis.z), -PI, PI), atan2(to.y, Vector2(to.x, to.z).length()) - player.get_pitch())


func _from(at: Vector3, towards: Vector3) -> void:
	_eye.global_position = at
	_eye.look_at(towards)
	_eye.make_current()


# ---- the last shot of the day ----------------------------------------------------------------------------------------

## Arman at the edge of the fog, his light on them; the own hand up, a friend's hand, and what is on his tape.
func goodbye() -> void:
	var parked: Vector3 = _mark("marker_bikes_parked")
	_story.events.skip(true)
	_story.fog.level = 1.0
	_story.friend.place(parked, -PI / 2.0)
	var team: Array[Player] = [_spawn(1, 1, _mark("marker_group_wait") + Vector3(0.6, 0.3, 0.6), parked + Vector3(0.0, 1.4, 6.0))]
	await _wait(10)
	_story.player_stops_for_test()
	_story.talk.play([["ARM", "S8_TREE"]], parked)
	while _story.goodbye.step != ArmanGoodbye.Step.FILMS:
		_story.tick(1.0 / 30.0)
		await _wait(1)
		if _story.goodbye.step == ArmanGoodbye.Step.WALKS and _story.goodbye.clock > 1.4 and _story.goodbye.clock < 1.44:
			_look(team[0], _story.friend.global_position + Vector3.UP * 1.4)
			await _shot("bye_1_he_goes")
	for frame: int in 130:
		_look(team[0], _story.friend.global_position + Vector3.UP * 1.3)
		_story.tick(1.0 / 30.0)
		await _wait(1)
		match frame:
			14:
				await _shot("bye_2_his_light")
				team[0].signals.wave()
			28:
				await _shot("bye_3_own_hand")
				_from(team[0].global_position + Vector3(1.5, 1.5, -2.0), team[0].global_position + Vector3(0.1, 1.5, 0.6))
			32:
				await _shot("bye_4_from_beside")
				team[0].camera().make_current()
	await _wait(10)
	print("NOTE frames ", _story.footage.counts())
	for index: int in _story.footage.counts()[0]:
		_story.footage.image(0, index).save_png("%s/bye_tape_%02d.png" % [_out, index])
	team[0].queue_free()


# ---- the bus stop ----------------------------------------------------------------------------------------------------

## Two at the bus stop, all lights out: what they see over the shoulder as the lamps die, and from beside.
func bus_stop() -> void:
	var events: RoadEvents = _story.events
	var team: Array[Player] = []
	var way: PackedVector3Array = _story.ground_route(_story.road_way())
	var along: float = events.holds_him_at(way)
	var stands: Vector3 = PathWalker.point_at(way, along)
	_story.friend.place(stands, -PI / 2.0)
	_story.friend.mount()
	_story.friend.film(true)
	_story.loss.set_lamp(true)
	for index: int in 2:
		var bike: Vehicle = _story._bikes()[index]
		bike.global_position = PathWalker.point_at(way, along - 5.0 - 2.0 * index) + Vector3(0.0, 0.3, 1.2 - 2.4 * index)
		var player: Player = _spawn(1, 1, bike.global_position, Vector3.ZERO) if index == 0 else null
		if player != null:
			bike.seat(player)
			team.append(player)
	await _wait(50)
	await _shot("stop_0_lights_on")
	_from(stands + Vector3(7.0, 1.9, -2.5), stands + Vector3(-6.0, 1.0, 1.0))
	await _wait(2)
	await _shot("stop_0_from_beside")
	(team[0].camera()).make_current()
	events.state = RoadEvents.State.ASKED
	events.clock = 0.3
	_story._bikes()[0].lamp.press()
	_story._bikes()[1].lamp.press()
	var shots: Array[float] = [0.4, 2.0, 4.8, 6.3, 8.6, 9.5, 10.5, 12.0]
	var next: int = 0
	var back: bool = false
	while events.state <= RoadEvents.State.DARK:
		events.tick(1.0 / 30.0, team, true)
		await _wait(1)
		if events.state == RoadEvents.State.DARK and not back:
			back = events.clock > 0.6
			if back:
				_aim(team[0], _story.lamps.posts[_story.lamps.nearest_to(-126.0)].global_position + Vector3(0.0, -4.0, 0.0))
		if next < shots.size() and events.state == RoadEvents.State.DARK and events.clock >= shots[next]:
			await _shot("stop_%d_at_%.1f" % [next + 1, shots[next]])
			next += 1
	_aim(team[0], stands + Vector3(20.0, 1.0, 0.0))
	await _wait(20)
	await _shot("stop_9_lights_on")


# ---- the thorns -----------------------------------------------------------------------------------------------------

## On the knees at the wheel: the palm, a thorn in the tyre, one between the fingers, the tape, the flame, the pump.
func tyre() -> void:
	var bike: Vehicle = _story.thorns.bikes()[0]
	var at: Vector3 = _mark("marker_bike_01")
	bike.global_position = at + Vector3.UP * 0.1
	_story.friend.place(at + Vector3(4.0, 0.0, 5.0), 0.0)
	await _wait(20)
	bike.tyres.set_to(BikeTyres.State.FLAT)
	var wheel: Vector3 = bike.to_global(Vector3(0.05, 0.6, 0.6))
	var player: Player = _spawn(1, 1, bike.to_global(Vector3(0.95, 0.15, 0.62)), wheel)
	await _wait(12)
	player.flashlight.set_on(true)
	Input.action_press(&"interact")
	await _wait(40)
	await _shot("tyre_1_palm")
	Input.action_press(&"move_right")
	await _wait(14)
	await _shot("tyre_2_turning")
	Input.action_release(&"move_right")
	var feel: TyreFeel = bike.tyres.feel
	feel.angle = wrapf(feel.palm - feel.holes[0] - 0.42, -PI, PI)
	await _wait(3)
	await _shot("tyre_3_stub_beside_the_palm")
	for thorn: int in 2:
		feel.angle = wrapf(feel.palm - feel.holes[feel.nearest()], -PI, PI)
		while bike.tyres.get(&"_held_thorn") == null:
			await _wait(1)
		await _wait(16)
		await _shot("tyre_4_thorn_%d" % thorn)
		await _wait(16)
	await _wait(30)
	await _shot("tyre_5_tape")
	while bike.tyres.state == BikeTyres.State.PULLED:
		await _wait(1)
	Input.action_release(&"interact")
	await _wait(6)
	Input.action_press(&"interact")
	await _wait(16)
	await _shot("tyre_6_flame")
	_story.loss.hum._apply_breath()
	await _wait(18)
	await _shot("tyre_7_flame_leans")
	while bike.tyres.state == BikeTyres.State.TAPED:
		await _wait(1)
	for stroke: int in 3:
		Input.action_release(&"interact")
		await _wait(5)
		Input.action_press(&"interact")
		await _wait(5)
		await _shot("tyre_8_pump_%d" % stroke)
		await _wait(6)
	Input.action_release(&"interact")
	player.queue_free()
	await _wait(3)


## A friend at the wheel, seen from beside: the hand on the tyre of the other side of the net.
func tyre_friend() -> void:
	var bike: Vehicle = _story.thorns.bikes()[0]
	var at: Vector3 = _mark("marker_bike_01")
	bike.global_position = at + Vector3.UP * 0.1
	await _wait(20)
	bike.tyres.set_to(BikeTyres.State.FLAT)
	var friend: Player = _spawn(2, 3, bike.to_global(Vector3(0.95, 0.15, 0.62)), bike.to_global(Vector3(0.0, 0.5, 0.6)))
	var word: PlayerSync = friend.get_node(^"Sync") as PlayerSync
	word.net_position = friend.global_position
	word.net_yaw = friend.rotation.y
	word.net_crouched = true
	word.net_pitch = -0.6
	word.synchronized.emit()
	bike.tyres.interactable().set_holding(friend, true)
	_from(bike.to_global(Vector3(1.6, 1.3, 2.2)), bike.to_global(Vector3(0.3, 0.5, 0.4)))
	var lamp: OmniLight3D = OmniLight3D.new()
	add_child(lamp)
	lamp.global_position = bike.to_global(Vector3(1.6, 2.2, 1.6))
	for step: int in 5:
		word.gesture(&"work", bike.tyres.interactable().grip.global_position)
		friend.animator.gesture(&"work", bike.tyres.interactable().grip.global_position)
		await _wait(12)
	await _shot("tyre_friend")
	friend.queue_free()
	lamp.queue_free()
	await _wait(2)


# ---- the lamp that was dead ------------------------------------------------------------------------------------------

## Where everything stands (numbers only).
func where() -> void:
	for called: String in ["marker_cow_stage4", "marker_bikes_parked", "marker_group_wait", "marker_cow_lock_look", "trigger_cow_reveal", "trigger_thorns"]:
		print("WHERE ", called, " ", _mark(called).snapped(Vector3.ONE * 0.1))
	for index: int in _story.lamps.posts.size():
		var post: Node3D = _story.lamps.posts[index]
		var light: Light3D = RoadLamps.lights_of(post)[0]
		print("WHERE lamp ", index, " ", post.global_position.snapped(Vector3.ONE * 0.1), " ", light.get_class(), " ", light.light_energy, " ", light.light_color)


## The whole of it as somebody at the bikes sees it: every picture, and how light the frame is over the time.
func reveal() -> void:
	var player: Player = _spawn(1, 1, _mark("marker_group_wait") + Vector3(1.6, 0.3, 1.4), _mark("trigger_field_enter"))
	_story.events.skip(false)
	_story.loss.skip_to_end()
	_story.fog.level = 1.0
	_story.fog.clear_to(RoadFog.CLEAR_TAPE, 0.0)
	await _wait(60)
	player.camera().make_current()
	_story._enter(SteppeStory.Phase.REVEAL)
	_story.reveal.begin()
	var shots: Array[float] = [0.6, 1.4, 2.6, 3.8, 4.5, 5.15, 5.7, 6.06, 6.4, 6.66, 7.0, 7.28, 7.7, 8.0, 8.4, 8.78, 8.95]
	var next: int = 0
	while _story.phase == SteppeStory.Phase.REVEAL:
		_story.tick(1.0 / 30.0)
		await _wait(1)
		var light: float = await _brightness()
		print("NOTE %.2f %s lit %s light %.4f x %.1f fov %.0f" % [_story.reveal.clock, CowReveal.Picture.find_key(_story.reveal.picture),
			_story.reveal.is_lit, light, _story.cow.global_position.x, player.camera().fov])
		if next < shots.size() and _story.reveal.clock >= shots[next]:
			await _shot("cow_%02d_at_%.2f" % [next, shots[next]])
			next += 1
	for index: int in 3:
		for frame: int in 60:
			_look(player, _story.cow.global_position + Vector3.UP * 3.0)
			_story.tick(1.0 / 30.0)
			await _wait(1)
		await _shot("cow_after_%d" % index)
	player.queue_free()


## The mean light of the picture, 0 to 1.
func _brightness() -> float:
	await RenderingServer.frame_post_draw
	var small: Image = get_viewport().get_texture().get_image()
	small.resize(32, 18, Image.INTERPOLATE_BILINEAR)
	var sum: float = 0.0
	for y: int in 18:
		for x: int in 32:
			sum += small.get_pixel(x, y).get_luminance()
	return sum / (32.0 * 18.0)
