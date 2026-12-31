extends Node3D
## His hand on the edge of the bridge: from the eyes of who holds him, of who holds them, and from the side. Not shipped.
## godot --path . --fixed-fps 30 --resolution 960x540 res://tools/capture_hand.tscn -- OUT_DIR VIEW TIMES [helpers] [who]
## VIEW: own (the one who holds), side, far (a third one's eyes), low (from under it), second (who has the jacket).
## `who`: the character of the one who holds.

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const PLACES: Array[Vector3] = [Vector3(0.4, 0.4, 2.6), Vector3(-0.8, 0.4, 3.4), Vector3(-2.2, 0.4, 4.0)]

var _level: Node3D
var _hand: BridgeHand
var _bones: Array[BoneAttachment3D] = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0]
	var view: String = args[1]
	var times: Array = Array(args[2].split(",")).map(func(text: String) -> float: return text.to_float())
	var helpers: int = args[3].to_int() if args.size() > 3 else 1
	var who: int = args[4].to_int() if args.size() > 4 else 0
	DirAccess.make_dir_recursive_absolute(out)
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	var story: RiversideStory = _level.get(&"story") as RiversideStory
	story.set_physics_process(false)
	_hand = story.hand
	var edge: Transform3D = _hand.edge()
	var own_index: int = {"second": 1, "far": 2}.get(view, 0)
	for index: int in 3:
		if index > 0 and index >= helpers and index != own_index:
			continue
		var player: Player = PLAYER.instantiate() as Player
		# The own one is peer 1.
		player.name = "1" if index == own_index else str(index + 2)
		player.character = (who + index) % 4
		player.position = edge * PLACES[index]
		player.rotation.y = edge.basis.get_euler().y
		add_child(player)
	_level.call(&"begin_at_night")
	_level.call(&"cover", false, 0.0)
	for frame: int in 40:
		await get_tree().process_frame
	var collapse: BridgeCollapse = story.collapse
	collapse._apply_state(BridgeCollapse.State.FALLING, 60.0)
	for frame: int in 4:
		await get_tree().physics_frame
	story.friend.walk_bike(true)
	story.friend.start(PackedVector3Array([edge * Vector3(0.1, 0.0, -5.0), edge * Vector3(0.1, 0.0, 0.4)]), 2.9)
	collapse._apply_state(BridgeCollapse.State.GONE, 0.0)
	_watch_the_arm()
	var camera: Camera3D = null
	if view in ["side", "low", "top", "back", "near"]:
		camera = Camera3D.new()
		camera.fov = 50.0
		add_child(camera)
		var from: Vector3 = {"side": Vector3(-2.1, 0.5, -0.1), "low": Vector3(-1.3, -1.0, -1.6), "top": Vector3(-0.55, 0.75, -0.55), "back": Vector3(-2.6, 1.2, 0.2), "near": Vector3(0.3, 0.7, -0.9)}[view]
		var to: Vector3 = {"side": Vector3(0.0, 0.0, 0.1), "low": Vector3(0.0, 0.0, 0.1), "top": Vector3(0.0, 0.1, 0.03), "back": Vector3(-0.4, 0.4, 0.8), "near": Vector3(0.0, 0.0, 0.0)}[view]
		camera.look_at_from_position(edge * from, edge * to)
		camera.make_current()
	else:
		(get_node("1") as Player).camera().make_current()
	var hidden: bool = view == "top"
	var next: int = 0
	while next < times.size():
		await get_tree().process_frame
		var now: float = _hand.seconds()
		_hold(helpers, now, own_index)
		if hidden and camera != null:
			camera.make_current()
		if now >= times[next]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%02d_%.2f.png" % [out, view, next, times[next]])
			next += 1
			_measure()
	get_tree().quit()


## Without other machines: the host says who has him, and the bodies of the others are put where they would go.
func _hold(helpers: int, now: float, own_index: int) -> void:
	_hand.set_meta(&"capture", true)
	if now < 0.45 or _hand.step != BridgeHand.Step.HANGING:
		return
	var names: Array[int] = [2, 3, 4]
	names[own_index] = 1
	var first: int = names[0] if helpers > 0 else 0
	var next: int = names[1] if helpers > 1 else 0
	if _hand.main != first or _hand.second != next:
		_hand._apply_hold(first, next)
	for index: int in 2:
		var other: Player = get_node_or_null(str(names[index])) as Player
		if other != null and index != own_index and index < helpers:
			var sync: PlayerSync = other.get_node(^"Sync") as PlayerSync
			sync.net_position = other.global_position.move_toward(_hand._place(index, now), 0.2)
			sync.net_yaw = _hand.edge().basis.get_euler().y
			sync.net_pitch = -0.4
			sync.net_crouched = true
			sync._on_synchronized()


## The own arm in the space of the camera (right, up, back), to see what of it lies too near.
func _measure() -> void:
	var line: String = "%.2f  eye %s" % [_hand.seconds(), (_hand.edge().affine_inverse() * (get_node("1") as Player).camera().global_position).snappedf(0.01)]
	for bone: BoneAttachment3D in _bones:
		var to_eye: Transform3D = (get_node("1") as Player).camera().get_global_transform_interpolated().affine_inverse()
		line += "  %s %s" % [bone.bone_name, (to_eye * bone.global_position).snappedf(0.01)]
	print("ARM ", line)


func _watch_the_arm() -> void:
	var own: Player = get_node("1") as Player
	var skeleton: Skeleton3D = own.animator._driver._skeleton
	var rig: RigMeasure = own.animator._driver.rig
	for bone: int in [rig.upper_arm[RigMeasure.RIGHT], rig.forearm[RigMeasure.RIGHT], rig.hand[RigMeasure.RIGHT]]:
		var at: BoneAttachment3D = BoneAttachment3D.new()
		at.bone_name = skeleton.get_bone_name(bone)
		skeleton.add_child(at)
		_bones.append(at)
