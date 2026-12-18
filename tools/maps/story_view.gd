extends Node
## Frames of the friend and the station scene, seen from outside.
## godot --path . --resolution 960x540 res://tools/maps/story_view.tscn -- OUT_PREFIX

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _story: RiversideStory
var _camera: Camera3D
var _prefix: String


func _ready() -> void:
	_prefix = OS.get_cmdline_user_args()[0]
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_story = _level.story
	var player: Player = PLAYER.instantiate() as Player
	player.name = "1"
	player.position = _level.spawn_point
	add_child(player)
	# A teammate, to see what the others see of a player at the counter (the own head is hidden).
	var mate: Player = PLAYER.instantiate() as Player
	mate.name = "2"
	mate.position = RiversideKit.to_world(Vector3(1578.8, 9.4, -101.6))
	mate.character = 2
	add_child(mate)
	# A different person, and both with heads: these frames are looked at from outside.
	player._show_head_of(player, true)
	_camera = Camera3D.new()
	add_child(_camera)
	await _wait(3.0)
	var friend: RoadFriend = _story.friend
	print("FRIEND ", friend.global_position, " body ", friend.body.global_position, " clip ", friend.body.current_clip(), " riding ", friend.body.is_riding(), " d ", friend.distance)
	await _shot("a_ride", friend.global_position + friend.global_basis * Vector3(3.0, 1.4, 0.5), friend.global_position + Vector3.UP * 0.8)
	_level.cut_to_far()
	await _wait(3.0)
	await _shot("b_far", friend.global_position + friend.global_basis * Vector3(1.8, 1.6, -3.0), friend.global_position + Vector3.UP)
	friend.distance = 10000.0
	await _wait(1.0)
	await _shot("c_parked", _at(Vector3(1569.0, 11.0, -99.5)), _at(Vector3(1565.5, 9.6, -97.3)))
	_story.inside_seconds = 4.0
	player.global_position = RiversideKit.to_world(RiversideStory.COUNTER) + Vector3.UP * 0.2
	while _story.phase != RiversideStory.Phase.GOING_IN:
		await _wait(0.2)
	await _wait(3.5)
	await _shot("d_walking", _at(Vector3(1578.0, 10.9, -97.5)), friend.global_position + Vector3.UP)
	while _story.phase != RiversideStory.Phase.INSIDE:
		await _wait(0.2)
	await _wait(1.5)
	await _shot("e_locked", _at(Vector3(1576.0, 10.9, -100.0)), _at(Vector3(1572.4, 10.0, -104.2)))
	# What he sees in the window, from inside the room (the door is shut: only this camera sees it).
	await _shot("e2_vent", _at(Vector3(1572.3, 10.7, -104.9)), _at(Vector3(1571.8, 11.3, -107.2)))
	while _story.phase != RiversideStory.Phase.COMING_OUT:
		await _wait(0.1)
	while friend.global_position.distance_to(mate.global_position) > 0.45 and friend.is_moving:
		await get_tree().process_frame
	await _shot("f_runs", _at(Vector3(1577.6, 10.9, -97.8)), mate.global_position + Vector3.UP)
	get_tree().quit()


func _at(model: Vector3) -> Vector3:
	return RiversideKit.to_world(model)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name_of: String, from: Vector3, to: Vector3) -> void:
	_camera.global_position = from
	_camera.look_at(to)
	_camera.make_current()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_of])
