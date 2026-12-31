extends Node3D
## The far light from the places it is seen from, in the real levels. Not shipped.
## godot --path . --resolution 1280x720 res://tools/capture_far_light.tscn -- OUT_DIR ABOVE [picture 0/1] [quality] [only]
## ABOVE: how high over the horizon (radians); 0 leaves it as the level has it.

const RIVERSIDE: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")
const STEPPE: PackedScene = preload("res://levels/steppe_road/steppe_road.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _out: String
var _above: float
var _only: String = ""
var _tag: String
var _level: Node3D
var _player: Player
var _world: SubViewport


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0]
	_above = args[1].to_float()
	Settings.picture = args[2].to_int() if args.size() > 2 else 0
	Settings.quality = args[3].to_int() if args.size() > 3 else Settings.Quality.MEDIUM
	_only = args[4] if args.size() > 4 else ""
	Settings.apply()
	_tag = "%s_%d_%d" % [args[1], Settings.picture, Settings.quality]
	DirAccess.make_dir_recursive_absolute(_out)
	await _hill()
	await _steppe()
	get_tree().quit()


func _wait(frames: int) -> void:
	for frame: int in frames:
		await get_tree().process_frame


func _open(scene: PackedScene, at: Vector3) -> void:
	_level = scene.instantiate() as Node3D
	add_child(_level)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.position = at
	add_child(_player)


func _shot(called: String, stands: Vector3, light: FarLight, turn: float = 0.0) -> void:
	if _only != "" and not called.contains(_only):
		return
	_player.global_position = stands + Vector3.UP * 0.2
	for time: int in 2:
		var way: Vector3 = light.way_from(_player.global_position)
		_player.rotation.y = atan2(-way.x, -way.z) + turn
		_player.set_pitch(0.02)
		await _wait(30)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_out, called, _tag])


func _hill() -> void:
	_open(RIVERSIDE, RiversideKit.to_world(Vector3(1498.6, 6.6, 10.0)))
	(_level.get(&"story") as RiversideStory).set_physics_process(false)
	_level.call(&"begin_at_night")
	_level.call(&"cover", false, 0.0)
	await _wait(40)
	var light: FarLight = _light_of(RiversideStory.farm_place())
	await _shot("1_hill_top", RiversideKit.to_world(Vector3(1498.6, 6.5, 12.0)), light)
	await _shot("2_hill_foot", RiversideKit.to_world(Vector3(1494.0, 3.6, 46.0)), light)
	_player.free()
	_level.free()
	await _wait(2)


func _light_of(at: Vector3) -> FarLight:
	var there: FarLight = _level.get_node_or_null(FarLight.NODE_NAME) as FarLight
	if there != null:
		if _above > 0.0:
			there.above = _above
		there.is_lit = true
		return there
	return FarLight.create(_level, at, _above)


func _steppe() -> void:
	_open(STEPPE, Vector3(-300.0, 6.5, 0.4))
	var story: SteppeStory = _level.get(&"story") as SteppeStory
	story.set_physics_process(false)
	story.friend.visible = false
	await _wait(40)
	var light: FarLight = _light_of(FieldJoin.TO_FARM.affine_inverse() * Vector3(40.0, 6.0, 20.0))
	var way: PackedVector3Array = story.ground_route(story.road_way())
	await _shot("3_steppe_road", PathWalker.point_at(way, 60.0), light)
	await _shot("4_bus_stop", PathWalker.point_at(way, story.events.holds_him_at(way)), light)
	# As the story leaves the fog after the tape.
	var parked: Vector3 = SteppeKit.marker(_level.get(&"steppe") as Node3D, "marker_bikes_parked")
	(_level.get(&"fog") as RoadFog).clear_to(RoadFog.CLEAR_TAPE, 0.0)
	await _shot("6_after_tape", parked + Vector3(0.0, 0.3, 0.0), light)
	print("LIGHT covered after the tape %.2f" % light.covered)
	await _shot("5_turn", parked + Vector3(110.0, 0.5, 0.0), light)
	print("LIGHT covered at the turn %.2f" % light.covered)
	_player.free()
	_level.free()
	await _wait(2)
