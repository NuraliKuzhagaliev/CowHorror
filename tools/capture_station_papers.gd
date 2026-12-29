extends Node3D
## What is read on the second map of chapter 1, by the eyes and the phone of whoever stands there: the notice on the glass
## door, the note on the counter, the old sign at the fork. Not shipped.
## godot --path . --fixed-fps 30 --resolution 960x540 res://tools/capture_station_papers.tscn -- OUT_DIR

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _out: String
var _player: Player


func _ready() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var level: Node3D = LEVEL.instantiate() as Node3D
	add_child(level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	add_child(_player)
	var story: RiversideStory = level.get(&"story") as RiversideStory
	story.set_physics_process(false)
	level.call(&"begin_at_night")
	level.call(&"cover", false, 0.0)
	await _wait(40)
	_player.camera().make_current()
	var notice: Vector3 = story.notes.notice.global_position
	var out: Vector3 = story.notes.notice.global_basis.z
	await _stand(notice + out * 3.4, notice)
	await _shot("door_far")
	await _stand(notice + out * 1.75, notice)
	await _shot("door_near")
	_player.pocket_light.shine(PocketLight.Kind.PHONE)
	await _wait(30)
	await _shot("door_phone")
	var note: Vector3 = RiversideKit.to_world(ShopNotes.ON_COUNTER)
	await _stand(RiversideKit.to_world(Vector3(1580.75, 9.25, -100.4)), note)
	await _shot("counter")
	var sign_at: Vector3 = story.fork_sign.board()
	for place: Array in [["hill", Vector3(1492.6, 3.7, 49.0)], ["fork", Vector3(1496.5, 3.5, 52.8)], ["near", Vector3(1500.3, 3.5, 54.9)]]:
		await _stand(RiversideKit.to_world(place[1] as Vector3), sign_at)
		await _shot("sign_" + str(place[0]))
	print("SIGN at ", RiversideKit.to_model(story.fork_sign.global_position), " focus ", (_player.get_node(^"%Interactor") as Interactor).focus)
	story.friend.place(RiversideKit.to_world(Vector3(1498.6, 3.5, 53.8)), 0.0)
	story.friend.reach_for(sign_at)
	for frame: int in 40:
		story.friend.turn_to(PathWalker.yaw_of(sign_at - story.friend.global_position), 4.0, 1.0 / 30.0)
		await get_tree().process_frame
	await _stand(RiversideKit.to_world(Vector3(1494.6, 3.6, 51.6)), sign_at)
	await _shot("sign_arman")
	get_tree().quit()


func _stand(at: Vector3, looks_at: Vector3) -> void:
	_player.global_position = at + Vector3.UP * 0.1
	_player.reset_physics_interpolation()
	await _wait(14)
	var to: Vector3 = looks_at - _player.view_transform().origin
	_player.rotation.y = atan2(-to.x, -to.z)
	_player.set_pitch(atan2(to.y, Vector2(to.x, to.z).length()))
	await _wait(8)


func _wait(frames: int) -> void:
	for frame: int in frames:
		await get_tree().process_frame


func _shot(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, called])
