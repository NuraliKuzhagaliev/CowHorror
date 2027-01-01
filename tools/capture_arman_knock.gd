extends Node3D
## Arman knocked off his bike (ArmanKnock) on the night road: an ordinary fall, or the tenth, from the eyes of the one who did it, or from a
## friend's who stands beside them; `other`: it is somebody else who did it, so that their head is seen too. Not shipped.
## godot --path . --fixed-fps 30 --resolution 960x540 res://tools/capture_arman_knock.tscn -- OUT_DIR own|friend|other FALLS_BEFORE [foot] [far] [soft] [every=6]

const RIVERSIDE: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const SECONDS: float = 14.0

var _level: Node3D
var _player: Player


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	var every: int = 6
	for arg: String in args:
		if arg.begins_with("every="):
			every = int(arg.trim_prefix("every="))
	if "soft" in args:
		Settings.scares = Settings.Scares.SOFT
	_level = RIVERSIDE.instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.get(&"spawn_point")
	add_child(_player)
	await get_tree().create_timer(0.5).timeout
	var story: RiversideStory = _level.get(&"story") as RiversideStory
	story.set_state({"phase": float(RiversideStory.Phase.FAR_RIDE)})
	await get_tree().create_timer(6.0).timeout
	var bike: Vehicle = Vehicle.of_peer(1, get_tree())
	var friend: RoadFriend = story.friend
	story.set_physics_process(false)
	friend.halt()
	await get_tree().create_timer(0.3).timeout
	var ahead: Vector3 = -friend.global_basis.z
	# Right behind him and a little to one side, as somebody is who has just ridden into him.
	bike.rotation.y = friend.global_rotation.y
	bike.return_to(friend.global_position - ahead * (1.5 if not "far" in args else 12.0) + friend.global_basis.x * 0.25 + Vector3.UP * 0.1)
	await get_tree().physics_frame
	if "foot" in args:
		_player.stand_at.rpc_id(1, bike.global_position - bike.global_basis.x * 0.9)
	else:
		bike.seat(_player)
	_look(friend)
	var camera: Camera3D
	var whose: int = 1
	if args[1] == "other":
		whose = 2
		var other: Player = PLAYER.instantiate() as Player
		other.name = "2"
		add_child(other)
		other.global_position = _player.global_position
		other.rotation.y = friend.global_rotation.y
		bike.return_to(friend.global_position + ahead * 30.0)
		_player.stand_at.rpc_id(1, friend.global_position + ahead * 30.0)
	if args[1] != "own":
		camera = Camera3D.new()
		camera.fov = 70.0
		add_child(camera)
		var near: float = 1.5 if "close" in args else 2.6
		camera.global_position = friend.global_position + friend.global_basis.x * near - ahead * 1.2 + Vector3.UP * 1.55
		camera.look_at(friend.global_position - ahead * (1.1 if "close" in args else 0.4) + Vector3.UP * (1.4 if "close" in args else 1.1))
		camera.make_current()
	await get_tree().create_timer(0.5).timeout
	ArmanKnock.falls = int(args[2])
	var knock: ArmanKnock = story.rammed
	if camera != null and whose == 2:
		var them: Vector3 = (_level.get_parent().get_node(^"2") as Node3D).global_position
		camera.global_position = them + friend.global_basis.x * 1.5 + ahead * 0.2 + Vector3.UP * 1.6
		camera.look_at(them + ahead * 0.35 + Vector3.UP * 1.3)
		(_level.get_parent().get_node(^"2") as Player).show_name(false)
	knock._knock(whose)
	var frame: int = 0
	while knock.is_on() and frame < int(SECONDS * 30.0):
		await get_tree().process_frame
		if knock.step in [ArmanKnock.Step.LIES, ArmanKnock.Step.GETS_UP, ArmanKnock.Step.WARNS]:
			_look(friend)
		if frame % every == 0 or knock.step in [ArmanKnock.Step.COMES, ArmanKnock.Step.HOLDS] and frame % 3 == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%03d_%s.png" % [args[0], args[1], frame, ArmanKnock.Step.find_key(knock.step)])
		frame += 1
	print("KNOCK done after %d frames, riding %s, heard %s" % [frame, friend.is_riding, story.narrator.heard])
	get_tree().quit()


func _look(friend: RoadFriend) -> void:
	var to: Vector3 = friend.global_position + Vector3.UP * 0.9 - _player.view_transform().origin
	_player.turn_view(wrapf(PathWalker.yaw_of(to) - _player.view_heading(), -PI, PI), atan2(to.y, Vector2(to.x, to.z).length()) - _player.get_pitch())
