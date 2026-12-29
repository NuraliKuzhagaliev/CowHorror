extends Node
## Films the hunt in the field, act by act, in the real levels: riders without players' hands ride along the track, the hunt
## runs as in the game, and pictures are taken from the saddle and from outside.
## godot --path . --resolution 960x540 res://tools/capture_field.tscn -- OUT_PREFIX SCENE [riders=N] [out] [every=S] [lamp] [reduced] [low] [marks] [stay]
##
## SCENE: listen (loud on purpose: she comes beside them, the warning), over (she stands over them), leave (the whistle, she
## goes), chase (the farm's side: beep, burst, claws), quiet (the whole steppe side, ridden as one should).
## `marks`: only the moments when the ground cracks and she surges, a picture every 0.14 s. `stay`: nobody swerves.
## `out`: a camera beside the track instead of the eyes. `look=DEG,DEG`: the head turned aside and up.

const FULL: float = 6.45

var _camera: Camera3D
var _level: Node3D
var _ride: FieldRide
var _players: Array[Player] = []
var _bikes: Array[Vehicle] = []
var _places: Array[Vector2] = []
var _speeds: Array[float] = []
var _prefix: String
var _scene: String
var _is_out: bool = false
var _every: float = 0.5
var _shot_in: float = 0.0
var _count: int = 0
var _look: Vector2 = Vector2.ZERO
var _is_ready: bool = false
var _time: float = 0.0
var _lamp: bool = false
var _only_marks: bool = false
var _stays: bool = false
var _mark_left: float = 0.0
var _worst: float = 0.0
var _frames: int = 0


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_prefix = args[0]
	_scene = args[1]
	_is_out = args.has("out")
	_lamp = args.has("lamp")
	_only_marks = args.has("marks")
	_stays = args.has("stay")
	var riders: int = 1
	for arg: String in args:
		if arg.begins_with("riders="):
			riders = int(arg.trim_prefix("riders="))
		elif arg.begins_with("every="):
			_every = float(arg.trim_prefix("every="))
		elif arg.begins_with("look="):
			var turned: PackedStringArray = arg.trim_prefix("look=").split(",")
			_look = Vector2(deg_to_rad(float(turned[0])), deg_to_rad(float(turned[1])))
	# Never as this machine's own settings say.
	Settings.camera_shake = 0.0 if args.has("reduced") else 1.0
	Settings.quality = Settings.Quality.LOW if args.has("low") else Settings.Quality.MEDIUM
	Settings.psx_effect = PsxMaterial.Effect.DEFAULT
	Settings.apply()
	var is_farm: bool = _scene == "chase"
	_level = (load("res://levels/farmstead/farmstead.tscn" if is_farm else "res://levels/steppe_road/steppe_road.tscn") as PackedScene).instantiate() as Node3D
	add_child(_level)
	(_level.get(&"story") as Node).set_physics_process(false)
	var from: float = {"listen": 40.0, "over": 160.0, "leave": 160.0, "chase": 232.0, "quiet": 8.0}[_scene]
	for index: int in riders:
		var player: Player = (load("res://game/player/player.tscn") as PackedScene).instantiate() as Player
		player.name = str(index + 1)
		player.character = index
		add_child(player)
		_players.append(player)
		_bikes.append(_level.get_node("Bike%d" % index) as Vehicle)
		_places.append(Vector2(from - index * 2.4, 0.35 * (1.0 if index % 2 == 0 else -1.0)))
		_speeds.append(3.0)
	_camera = Camera3D.new()
	_camera.far = 900.0
	_camera.fov = 75.0
	_camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_camera)
	await get_tree().create_timer(1.5).timeout
	_ride = _level.get_node(NodePath(FieldRide.NODE_NAME)) as FieldRide
	if not is_farm:
		((_level.get(&"story") as SteppeStory).fog as RoadFog).hand_over(0.1)
	for index: int in riders:
		_bikes[index].set_physics_process(false)
		_bikes[index].seat(_players[index])
	_place()
	for index: int in riders:
		_players[index].global_position = _ride.ground(_places[index])
	_ride.side_of_ride = 1.0
	_ride.said.connect(func(line: FieldHunt.Line, _peer: int) -> void: print("%.2f SAYS %s" % [_time, FieldHunt.Line.keys()[line]]))
	_ride.caught.connect(func(who: Player) -> void:
		print("%.2f CAUGHT %s" % [_time, who.name])
		get_tree().quit())
	if is_farm:
		_ride.begin_in_the_lull()
	else:
		_ride.begin(_players)
		if _scene != "quiet":
			_skip_ahead()
	if _is_out:
		_camera.make_current()
	_is_ready = true


## Straight into the act that is filmed.
func _skip_ahead() -> void:
	_ride.hunt._enter(FieldHunt.Act.LISTEN)
	_ride.hunt._learnt = 10.0
	_ride.hunt.closeness = 0.3
	var last: Vector2 = _places[-1]
	_ride.stage.cut_to(_ride.ground(Vector2(last.x - 9.0, 9.0)), _ride.ground(last))
	_ride.stage.let_go()


func _pace_of(index: int) -> float:
	match _ride.hunt.act:
		FieldHunt.Act.CHASE:
			return FULL
		FieldHunt.Act.HUSH:
			return 2.0
		FieldHunt.Act.RING, FieldHunt.Act.OVER, FieldHunt.Act.WHISTLE:
			return 0.0
		FieldHunt.Act.LISTEN, FieldHunt.Act.WARNING when _scene == "listen":
			return FULL if index == 0 else 5.5
		FieldHunt.Act.SILENCE:
			return 5.5
	return 2.8


func _place() -> void:
	for index: int in _players.size():
		var at: Vector3 = _ride.ground(_places[index]) if _ride != null else Vector3.ZERO
		var way: Vector3 = _ride.route.way_at(_places[index].x)
		_bikes[index].global_position = at + Vector3.UP * 0.05
		_bikes[index].rotation.y = atan2(-way.x, -way.z)
		_bikes[index].speed = _speeds[index]
		if index > 0:
			# Nobody plays them here: their own machine would move the body.
			_players[index].global_position = _bikes[index].seat_transform(0).origin
			_players[index].rotation.y = _bikes[index].rotation.y
		if _bikes[index].lamp.is_lit and not _lamp and _ride.hunt != null and _ride.hunt.act in [FieldHunt.Act.RING, FieldHunt.Act.OVER]:
			_bikes[index].set_headlights(false)


func _physics_process(delta: float) -> void:
	if not _is_ready:
		return
	_time += delta
	for index: int in _players.size():
		var wish: float = _pace_of(index)
		_speeds[index] = move_toward(_speeds[index], wish, (3.2 if wish > _speeds[index] else 9.0) * delta)
		if _places[index].x > _ride.bar - 1.7:
			_speeds[index] = 0.0
		_places[index].x += _speeds[index] * delta
	_place()
	_ride.tick(delta, _players)
	if _ride.cow.visible and _ride.hunt.speed > 2.0 and _ride.cow.get_real_velocity().length() < 0.5:
		for index: int in _ride.cow.get_slide_collision_count():
			var hit: KinematicCollision3D = _ride.cow.get_slide_collision(index)
			print("%.2f STUCK on %s, normal %s, at %.0f" % [_time, (hit.get_collider() as Node).get_path(), hit.get_normal(), _ride.route.project(_ride.cow.global_position).x])
	for event: FieldHunt.Event in _ride.hunt.events:
		print("%.2f %s %s peer %d" % [_time, FieldHunt.Kind.keys()[event.kind], event.at, event.peer])
		if event.kind in [FieldHunt.Kind.HALT, FieldHunt.Kind.DOWN]:
			_speeds[event.peer - 1] *= 0.0 if event.kind == FieldHunt.Kind.HALT else 0.2
		if event.kind in [FieldHunt.Kind.STAB, FieldHunt.Kind.BURST, FieldHunt.Kind.CLAW]:
			_shot_in = 0.06
		if event.kind in [FieldHunt.Kind.MARK, FieldHunt.Kind.NEAR]:
			_mark_left = 1.7
			_shot_in = 0.0
		if event.kind == FieldHunt.Kind.MARK and _scene == "chase" and not _stays:
			_swerve(event.peer - 1, _places[event.peer - 1].y - signf(event.at.y - _places[event.peer - 1].y) * 1.4)
	var ends: Dictionary = {"listen": _time > 26.0, "over": _ride.hunt.act == FieldHunt.Act.WHISTLE, "leave": _ride.hunt.act == FieldHunt.Act.LULL,
		"chase": _places[0].x > 470.0, "quiet": _ride.hunt.act == FieldHunt.Act.LULL}
	if ends[_scene]:
		print("worst frame %.1f ms over %d frames" % [_worst * 1000.0, _frames])
		get_tree().quit()


func _swerve(one: int, to: float) -> void:
	var from: float = _places[one].y
	await get_tree().create_timer(0.35).timeout
	var move: Tween = create_tween()
	move.tween_method(func(at: float) -> void: _places[one].y = at, from, to, 0.55)
	move.tween_method(func(at: float) -> void: _places[one].y = at, to, from, 1.6)


func _process(delta: float) -> void:
	if not _is_ready:
		return
	_frames += 1
	if _time > 1.0:
		_worst = maxf(_worst, delta)
	var me: Player = _players[0]
	if _is_out:
		var middle: Vector3 = _ride.route.at(Vector2(_places[-1].x * 0.5 + _places[0].x * 0.5, 0.0))
		var way: Vector3 = _ride.route.way_at(_places[0].x)
		middle.y = _players[0].global_position.y
		_camera.global_position = middle + way * 7.0 + way.cross(Vector3.UP) * -9.0 + Vector3.UP * 3.6
		_camera.look_at(middle + Vector3.UP * 2.0)
	elif _look != Vector2.ZERO:
		me._ride_look = -_look.x
		me._pitch = _look.y
	_shot_in -= delta
	var is_wanted: bool = _scene in ["listen", "quiet", "chase"] or _ride.hunt.act not in [FieldHunt.Act.LISTEN]
	_mark_left -= delta
	if _only_marks:
		is_wanted = _mark_left > 0.0
	if _shot_in <= 0.0 and is_wanted:
		_shot_in = 0.14 if _only_marks else _every
		_grab()


func _grab() -> void:
	var she: Vector2 = _ride.route.project(_ride.cow.global_position)
	var label: String = "%s_%03d_%s" % [_prefix, _count, str(FieldHunt.Act.keys()[_ride.hunt.act]).to_lower()]
	_count += 1
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(label + ".jpg", 0.88)
	print("%s t %.2f me %.0f, she %.1f ahead %.1f beside, closeness %.2f, lift %.2f, look %.2f" % [
		label.get_file(), _time, _places[0].x, she.x - _places[0].x, she.y, _ride.hunt.closeness,
		_ride.claws._lift if _ride.claws != null else 0.0, _ride.claws.look if _ride.claws != null else 0.0])
