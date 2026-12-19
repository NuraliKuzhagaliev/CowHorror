extends Node3D
## Capture helper (not shipped): eight giants side by side, each an eighth of a cycle further, for judging his gait.
## `-- OUT.png speed=5.4 clear=9 carry=0 reach=0 view=side|front held=shoulder|neck|lift`: `held` gives him somebody.

const COUNT: int = 8

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _args: Dictionary[String, String] = {}
var _seats: Array[CarrySeat] = []
var _rigs: Array[GiantRig] = []


func _ready() -> void:
	for word: String in OS.get_cmdline_user_args():
		var pair: PackedStringArray = word.split("=")
		_args[pair[0] if pair.size() > 1 else "out"] = pair[pair.size() - 1]
	get_window().size = Vector2i(1800, 620)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, -35.0, 0.0)
	add_child(sun)
	var env: WorldEnvironment = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.5, 0.55)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.75)
	add_child(env)
	Graybox.box(self, Vector3(80.0, 0.2, 80.0), Vector3(0.0, -0.1, 0.0), Color(0.3, 0.36, 0.22))
	var front: bool = _args.get("view", "side") == "front"
	var gap: float = 2.6
	for index: int in COUNT:
		var body: Node3D = Node3D.new()
		body.position.x = (float(index) - (COUNT - 1) / 2.0) * gap
		body.rotation.y = PI if front else -PI / 2.0
		add_child(body)
		var rig: GiantRig = FarmsteadFarmer.dress(body)
		rig.carry = float(_args.get("carry", "0"))
		rig.reach = float(_args.get("reach", "0"))
		rig.reach_to = body.global_transform * Vector3(0.0, 1.2, -1.2)
		for tick: int in 120:
			rig.drive(0.05, float(_args.get("speed", "2.4")), float(_args.get("clear", "9")))
		rig.stride.phase = float(index) / COUNT
		rig.stride.speed *= 0.001 if _args.has("freeze") else 1.0
		_rigs.append(rig)
		if _args.has("held"):
			_hold(body, rig, index)
	var cam: Camera3D = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 6.9
	add_child(cam)
	cam.position = Vector3(0.0, 1.7, 12.0)
	cam.make_current()
	if _args.has("held"):
		# A remote body needs a few ticks for its pose.
		for tick: int in 12:
			await get_tree().physics_frame
	for index: int in 2:
		await get_tree().process_frame
	# The phases moved on by the frames drawn: all by the same.
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_args["out"])
	get_tree().quit()


## A friend's body in his hands, as FarmCarry puts it there.
func _hold(body: Node3D, rig: GiantRig, index: int) -> void:
	var seat: CarrySeat = CarrySeat.new()
	seat.giant = body
	seat.ground = body.global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, -1.2))
	var neck: bool = _args["held"] == "neck"
	seat.pose = CarrySeat.Pose.HELD_UP if neck else CarrySeat.Pose.SHOULDER
	seat.shoulder = FarmCarry.BEFORE_FACE if neck else rig.shoulder()
	# Lifting: each of the eight a little further up.
	seat.up = float(index) / (COUNT - 1) if _args["held"] == "lift" else 1.0
	add_child(seat)
	_seats.append(seat)
	if neck:
		rig.one_hand = true
		rig.reach = 1.0
		rig.reach_to = seat.body_place().origin + Vector3.UP * 1.42
	else:
		rig.carry = smoothstep(0.5, 1.0, seat.up)
	for tick: int in 30:
		rig.drive(0.05, float(_args.get("speed", "2.4")), 9.0)
	var friend: Player = PLAYER.instantiate()
	friend.name = str(20 + index)
	friend.set_multiplayer_authority(20 + index)
	add_child(friend)
	friend.be_carried(seat)


func _physics_process(_delta: float) -> void:
	for index: int in _seats.size():
		if _seats[index].pose == CarrySeat.Pose.SHOULDER:
			_seats[index].shoulder = _rigs[index].shoulder()
