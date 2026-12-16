extends Node
## Frames of the friend walking his bike over the bridge, the tree, what is left there and the recording.
## godot --path . --resolution 960x540 res://tools/maps/tree_view.tscn -- OUT_PREFIX

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _camera: Camera3D
var _prefix: String


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	level.cut_to_far()
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = level.spawn_point
	add_child(player)
	_camera = Camera3D.new()
	add_child(_camera)
	await _wait(4.0)
	var story: RiversideStory = level.story
	story.set_physics_process(false)
	player.set_physics_process(false)
	player.global_position = RiversideKit.to_world(Vector3(1505.9, 9.7, -44.0))
	var friend: RoadFriend = story.friend
	var way: PackedVector3Array = story.on_ground(RiversideStory.ROUTE_OVER)
	friend.walk_bike(true)
	friend.start(way, 1.2)
	await _wait(6.0)
	var torch: OmniLight3D = OmniLight3D.new()
	torch.omni_range = 7.0
	torch.light_energy = 1.4
	add_child(torch)
	torch.global_position = friend.global_position + Vector3.UP * 2.5
	await _shot("a_walk_side", friend.global_position + friend.global_basis * Vector3(-2.2, 1.4, -0.6), friend.global_position + Vector3.UP * 0.8)
	await _shot("b_walk_front", friend.global_position + friend.global_basis * Vector3(0.6, 1.7, -2.0), friend.global_position + Vector3.UP * 0.9)
	friend.halt()
	var tree: Vector3 = RiversideKit.to_world(RiversideStory.ROUTE_TREE[2])
	torch.global_position = tree + Vector3(0.0, 3.0, -2.0)
	story.clues.show_clues()
	await _shot("c_clues", RiversideKit.to_world(Vector3(1746.5, 2.8, 97.0)), tree)
	RoadScenes.register()
	# Scenes are on in the game (Main turns them on), off in a level built on its own.
	CutscenePlayer.enabled = true
	CutscenePlayer.play_story_scene(level, RoadScenes.TAPE)
	await _wait(1.0)
	torch.visible = false
	await _wait(3.0)
	await _grab("d_tape_field")
	await _wait(7.5)
	await _grab("e_tape_sky")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name_of: String, from: Vector3, to: Vector3) -> void:
	_camera.global_position = from
	_camera.look_at(to)
	_camera.make_current()
	_camera.reset_physics_interpolation()
	await _wait(0.2)
	await _grab(name_of)


func _grab(name_of: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_of])
