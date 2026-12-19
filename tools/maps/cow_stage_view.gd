extends Node
## Frames of the cow coming and going, through the player's own eyes (docs/COW_VOICE.md).
## godot --path . --resolution 640x360 res://tools/maps/cow_stage_view.tscn -- OUT_PREFIX steppe|farm

const STEPPE: String = "res://levels/steppe_road/steppe_road.tscn"
const FARM: String = "res://levels/farmstead/farmstead.tscn"
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _level: Node3D
var _prefix: String
var _player: Player


func _ready() -> void:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	_prefix = words[0]
	_level = (load(STEPPE if words[1] == "steppe" else FARM) as PackedScene).instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = _level.spawn_point
	add_child(_player)
	await _wait(1.0)
	(_player.get_node(^"%Flashlight") as Flashlight).set_on(true)
	if words[1] == "steppe":
		await _steppe()
	else:
		await _farm()
	get_tree().quit()


func _steppe() -> void:
	var story: SteppeStory = _level.story
	story.enter_walk_for_test()
	await _stand(_m("trigger_camlock_02") + Vector3(-9.0, 0.4, 0.0), _m("trigger_camlock_02") + Vector3(60.0, 0.0, 0.0))
	_player.global_position = _m("trigger_camlock_02") + Vector3(-5.0, 0.4, 0.0)
	await _shot("a1_road_ahead")
	await _wait(0.5)
	print("watch: cow shown=%s at %s" % [story.cow.visible, story.cow.global_position])
	var stood: Vector3 = story.cow.global_position
	_turn(story.cow.global_position)
	await _shot("a2_turned_she_stands")
	await _wait(2.0)
	_turn(_player.global_position * 2.0 - story.cow.global_position)
	await _wait(1.5)
	print("turned away: cow shown=%s at %s" % [story.cow.visible, story.cow.global_position])
	_turn(stood)
	await _shot("a3_looked_back_gone")
	# Looked at all the time she has to walk off.
	_player.global_position = _m("marker_bikes_parked") + Vector3(4.0, 0.5, 0.0)
	var place: Vector3 = _m("marker_bikes_parked") + Vector3(-24.0, 0.0, 1.0)
	story.stage.cut_to(place, _player.global_position)
	_turn(place)
	await _wait(0.4)
	story.stage.leave()
	for index: int in 8:
		_turn(story.cow.global_position)
		await _shot("b%d_goes" % index)
		print("leaving %d: phase %d shown=%s at %.0f m %s -> %s state %d vel %.1f" % [index, story.stage.phase, story.cow.visible, story.cow.global_position.distance_to(_player.global_position),
			story.cow.global_position, story.cow.drive_goal, story.cow.state, story.cow.velocity.length()])
		await _wait(0.7)
	# Looked at all the time the bikes are reached out of the dark.
	story.stage.cut()
	var bikes: Vector3 = _m("marker_bikes_cow_attack")
	_player.global_position = _m("marker_bikes_parked") + Vector3(18.0, 0.5, 0.0)
	_turn(bikes)
	await _wait(0.4)
	story.stage.appear(bikes, _m("marker_bikes_parked"), CowStage.RUN)
	for index: int in 7:
		await _shot("c%d_comes" % index)
		print("coming %d: phase %d shown=%s at %.0f m %s -> %s state %d vel %.1f" % [index, story.stage.phase, story.cow.visible, story.cow.global_position.distance_to(_player.global_position),
			story.cow.global_position, story.cow.drive_goal, story.cow.state, story.cow.velocity.length()])
		await _wait(0.4)


func _farm() -> void:
	var hunters: FarmHunters = _level.hunters
	_level.story.set_physics_process(false)
	# At the south side and the east side of the farm, along the rows and across them.
	var number: int = 0
	for eye: Vector3 in [Vector3(76.0, 0.6, 29.0), Vector3(170.0, 0.6, -50.0)]:
		for way: Vector3 in [Vector3(12.0, 0.0, 0.0), Vector3(21.0, 0.0, 0.0), Vector3(8.5, 0.0, 8.5), Vector3(0.0, 0.0, 21.0)]:
			await _stand(eye, eye + way)
			hunters.stage.cut_to(hunters.stage.ground_at(eye + way), _player.global_position)
			await _shot("d%d_corn" % number)
			print("corn %d, %s: rule says watched=%s" % [number, way, hunters.stage.is_watched([_player] as Array[Player], hunters.cow.global_position)])
			number += 1
	hunters.stage.cut()
	await _stand(Vector3(76.0, 0.6, 22.0), Vector3(76.0, 0.6, 60.0))
	_level.story.set_physics_process(true)
	await _wait(0.3)
	_player.global_position = Vector3(76.0, 0.6, 25.5)
	for index: int in 8:
		await _wait(0.15)
		_turn(hunters.cow.global_position)
		await _shot("e%d_charge" % index)
		print("charge %d: shown=%s at %.0f m" % [index, hunters.cow.visible, hunters.cow.global_position.distance_to(_player.global_position)])


func _m(name_of: String) -> Vector3:
	return SteppeKit.marker(_level.steppe, name_of)


func _stand(at: Vector3, towards: Vector3) -> void:
	_player.global_position = at
	_turn(towards)
	await _wait(0.3)


func _turn(towards: Vector3) -> void:
	_player.look_at(Vector3(towards.x, _player.global_position.y, towards.z), Vector3.UP)
	_player.set_pitch(0.0)
	_player.reset_physics_interpolation()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name_of: String) -> void:
	await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s%s.png" % [_prefix, name_of])
