extends Node
## Arman's camcorder (ArmanCamcorder) seen close: on the bike with a player riding behind him, at the tree with a player
## coming up, and in the grass after the blow; for each, what its lens sees (what goes on his tape).
## godot --path . --resolution 960x540 res://tools/maps/torch_view.tscn -- OUT_PREFIX

const LEVEL: PackedScene = preload("res://levels/steppe_road/steppe_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const VIEWS: Dictionary[String, Vector3] = {"side": Vector3(-1.9, 1.7, 0.3), "front": Vector3(0.6, 1.6, -3.2), "back": Vector3(-0.8, 1.9, 3.6)}

var _prefix: String
var _camera: Camera3D
var _story: SteppeStory
var _player: Player
var _level: Node3D


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	_level = level
	_story = level.story
	_story.set_physics_process(false)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = level.spawn_point
	add_child(_player)
	_camera = Camera3D.new()
	_camera.fov = 60.0
	_camera.cull_mask = 1048575 | ArmanFootage.TAPE_LAYER
	add_child(_camera)
	_camera.make_current()
	await get_tree().create_timer(1.5).timeout
	await _ride(level)
	await _tree()
	await _taken()
	get_tree().quit()


func _ride(level: Node3D) -> void:
	var friend: RoadFriend = _story.friend
	var start: Vector3 = SteppeKit.marker(level.steppe, "spawn_loc03") + Vector3(20.0, 0.0, 0.0)
	var way: PackedVector3Array = _story.ground_route([start, start + Vector3(60.0, 0.0, 0.0)])
	friend.place(way[0], PathWalker.yaw_of(way[1] - way[0]))
	friend.mount()
	friend.film(true)
	_story.taking.set_lamp(true)
	friend.start(way, SteppeStory.RIDE_SPEED)
	for second: float in [2.0, 4.0]:
		await get_tree().create_timer(2.0).timeout
		_player.global_position = friend.global_position + friend.global_basis.z * 6.0 + Vector3.UP * 0.3
		await _shoot_around(friend, "ride_%.0f" % second)


func _tree() -> void:
	var friend: RoadFriend = _story.friend
	var taking: TreeTaking = _story.taking
	friend.halt()
	friend.dismount(Transform3D(Basis.IDENTITY, taking.spot + Vector3(-30.0, 0.0, 0.0)))
	friend.place(taking.spot, PathWalker.yaw_of(SteppeKit.marker(_level.get(&"steppe") as Node3D, "marker_tree_friend_goes") + SteppeStory.TRUNK - taking.spot))
	friend.stand_with(ArmanNpc.CLIP_AT_TREE)
	_player.global_position = taking.spot + TreeTaking.flat(taking.run_way[taking.run_way.size() - 1] - taking.spot) * 9.0 + Vector3.UP
	for second: float in [1.5, 5.0]:
		await get_tree().create_timer(second).timeout
		await _shoot_around(friend, "tree_%.1f" % second)
	# Somebody comes up right behind him.
	_player.global_position = taking.spot + friend.global_basis.z * 7.0 + Vector3.UP
	await get_tree().create_timer(2.5).timeout
	await _shoot_around(friend, "tree_behind")


func _taken() -> void:
	var taking: TreeTaking = _story.taking
	taking.begin()
	taking.set_process(false)
	for until: float in [TreeTaking.HIT_AT + 1.0, TreeTaking.GRAB_AT + 0.5, TreeTaking.DRAG_AT + 1.5, TreeTaking.DRAG_AT + 3.0]:
		while taking.is_running and taking.clock < until:
			taking.advance(1.0 / 30.0)
			await get_tree().process_frame
		await _lens("taken_%.1f" % until)
		var lens: Transform3D = taking.stage.camcorder.lens()
		for what: Array in [["friend", taking.friend.global_position + Vector3.UP * 0.3], ["run_end", taking.run_way[taking.run_way.size() - 1]], ["mouth", taking.mouth]]:
			var local: Vector3 = lens.affine_inverse() * (what[1] as Vector3)
			print("%.1f %s right=%.1f up=%.1f ahead=%.1f" % [until, what[0], local.x, local.y, -local.z])
	var camcorder: ArmanCamcorder = taking.stage.camcorder
	_camera.look_at_from_position(camcorder.global_position + Vector3(1.2, 0.9, 1.2), camcorder.global_position)
	await _save("taken_grass")


func _shoot_around(friend: RoadFriend, name_: String) -> void:
	for view: String in VIEWS:
		var basis: Basis = friend.global_basis
		var eye: Vector3 = friend.global_position + basis.x * VIEWS[view].x + Vector3.UP * VIEWS[view].y + basis.z * VIEWS[view].z
		_camera.look_at_from_position(eye, friend.global_position + Vector3.UP * 1.1)
		await _save("%s_%s" % [name_, view])
	var camcorder: ArmanCamcorder = _story.taking.stage.camcorder
	_camera.look_at_from_position(camcorder.global_position - friend.global_basis.x * 1.3 + Vector3.UP * 0.6, camcorder.global_position)
	await _save("%s_camcorder" % name_)
	await _lens(name_)
	print("%s CAM visible=%s in_frame=%d ahead=%.2f" % [name_, camcorder.visible, _story.footage.in_frame(), (-camcorder.global_basis.z).dot(-friend.global_basis.z)])


## What the tape gets: the lens's own view.
func _lens(name_: String) -> void:
	var camcorder: ArmanCamcorder = _story.taking.stage.camcorder
	_camera.global_transform = camcorder.lens()
	_camera.fov = ArmanFootage.FOV
	_camera.near = ArmanFootage.NEAR
	await _save("%s_lens" % name_)
	_camera.fov = 60.0
	_camera.near = 0.05


func _save(name_: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_])
