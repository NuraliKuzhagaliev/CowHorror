extends Node
## Development tool, not shipped: pictures of the evening by the river and of the shop's window at night, on the real map.
##   Godot_console.exe --path . res://tools/riverside/town_view.tscn -- OUT_FOLDER [only=PART_OF_A_NAME]

const LEVEL: PackedScene = preload("res://levels/riverside_road/riverside_road.tscn")

var _level: Node3D
var _camera: Camera3D
var _out: String
var _only: String = ""


func _ready() -> void:
	_out = OS.get_cmdline_user_args()[0]
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("only="):
			_only = word.trim_prefix("only=")
	DirAccess.make_dir_recursive_absolute(_out)
	CutscenePlayer.enabled = false
	_level = LEVEL.instantiate() as Node3D
	add_child(_level)
	_camera = Camera3D.new()
	_camera.fov = 75.0
	add_child(_camera)
	_camera.make_current()
	for tick: int in 10:
		await get_tree().physics_frame
	var story: RiversideStory = _level.get(&"story") as RiversideStory
	story.set_physics_process(false)
	_level.call(&"cover", false, 0.0)
	await _evening()
	_level.call(&"begin_at_night")
	_level.call(&"cover", false, 0.0)
	await get_tree().create_timer(0.5).timeout
	await _cars(_level.get(&"_night_traffic") as CityTraffic, "night_car")
	await _station(story)
	get_tree().quit()


func _evening() -> void:
	var couple: BenchCouple = _level.get(&"couple") as BenchCouple
	var rider: Node3D = Node3D.new()
	add_child(rider)
	rider.global_position = couple.to_global(Vector3(-9.0, 0.0, 4.0))
	var from: Vector3 = couple.to_global(Vector3(-2.2, 1.5, 3.2))
	await _shot("bench_as_they_sit", from, couple.to_global(Vector3.UP * 0.9), 30)
	couple.look_after(rider, 30.0)
	await _shot("bench_after_the_bell", from, couple.to_global(Vector3.UP * 0.9), 90)
	await _cars(_level.get(&"_evening_traffic") as CityTraffic, "car")
	# What they ride towards at the end, and from where the picture goes at the latest.
	for metres: float in [130.0, 90.0, 70.0, 45.0, 30.0, 14.0]:
		var end_of_it: PackedVector3Array = RiversideKit.ROUTE
		var here: float = PathWalker.project(end_of_it, Vector3(-9.0, 0.0, metres))
		var eyes: Vector3 = PathWalker.point_at(end_of_it, here) + Vector3.UP * 1.6
		await _shot("end_%03d" % int(metres), eyes, eyes + PathWalker.heading_at(end_of_it, here) * 20.0)
	var folk: RiverFolk = _level.get(&"folk") as RiverFolk
	for index: int in folk.fishermen.size():
		var man: Node3D = folk.fishermen[index]
		await _shot("fisher_%d" % index, man.to_global(Vector3(2.0, 1.5, 1.8)), man.to_global(Vector3(0.0, 0.7, 0.3)))
		await _shot("fisher_back_%d" % index, man.to_global(Vector3(-1.6, 1.7, -2.4)), man.to_global(Vector3(0.0, 0.5, 2.0)))
	for metres: float in [40.0, 18.0]:
		var at: Vector3 = PathWalker.point_at(RiversideKit.ROUTE, PathWalker.project(RiversideKit.ROUTE, folk.fishermen[0].global_position) - metres)
		await _shot("from_the_path_%d" % int(metres), at + Vector3.UP * 1.7, folk.fishermen[0].global_position + Vector3.UP * 0.6)
	folk.along = 90.0
	folk.is_walking = true
	await get_tree().create_timer(1.0).timeout
	var walker: Node3D = folk.walker
	await _shot("walker", walker.to_global(Vector3(0.6, 1.6, 3.0)), walker.to_global(Vector3(0.0, 1.0, 0.0)))
	await _shot("walker_far", walker.to_global(Vector3(2.5, 1.7, 14.0)), walker.to_global(Vector3(0.0, 1.0, 0.0)))
	var town: TownLife = _level.get(&"town") as TownLife
	var way: PackedVector3Array = RiversideKit.ROUTE
	for along: float in [60.0, 170.0, 300.0]:
		var at: Vector3 = PathWalker.point_at(way, along) + Vector3.UP * 1.7
		var best: Vector3 = Vector3.INF
		for window: Vector3 in town.windows:
			if window.distance_to(at) < best.distance_to(at) and window.z < at.z:
				best = window
		if best.is_finite():
			await _shot("windows_%d" % int(along), at, best)
	var lamps: RideLamps = _level.get(&"story").get(&"lamps") as RideLamps
	var third: Vector3 = lamps.posts[2].global_position
	var before: Vector3 = PathWalker.point_at(way, PathWalker.project(way, third) - 30.0) + Vector3.UP * 1.7
	await _shot("lamps_dark", before, third)
	lamps.burning = 0
	lamps._apply(3, true)
	await _shot("lamps_lit", before, third)


## One of each kind, from the side and from before it, and as it is seen from the bike path.
func _cars(traffic: CityTraffic, called: String) -> void:
	var seen: Dictionary[String, bool] = {}
	traffic.set_physics_process(false)
	for lane: CityTraffic.Lane in traffic.lanes.values():
		for car: CityTraffic.Car in lane.cars:
			var kind: String = car.body.scene_file_path.get_file().trim_prefix("veh_").get_basename()
			if seen.has(kind):
				continue
			seen[kind] = true
			var driver: Node3D = car.body.get_node(^"Driver") as Node3D
			var face: Vector3 = driver.to_global(Vector3(-0.4, 0.15, 0.0))
			await _shot("%s_%s_side" % [called, kind], driver.to_global(Vector3(0.9, 0.5, -2.6)), face, 4)
			await _shot("%s_%s_front" % [called, kind], driver.to_global(Vector3(3.6, 0.5, -1.2)), face, 4)
			if kind == "bus":
				await _shot("%s_bus_rows" % called, car.body.to_global(Vector3(0.5, 2.0, -5.5)), car.body.to_global(Vector3(0.0, 1.5, 0.0)), 4)
			await _shot("%s_%s_far" % [called, kind], driver.to_global(Vector3(3.5, 0.6, -9.0)), face, 4)
	traffic.set_physics_process(true)


func _station(story: RiversideStory) -> void:
	var locusts: WindowLocusts = story.locusts
	var glass: Vector3 = locusts.to_global(Vector3(1577.3, 11.0, -97.6))
	var from_yard: Vector3 = locusts.to_global(Vector3(1577.8, 10.8, -91.5))
	await _shot("glass_before", from_yard, glass)
	locusts._apply(WindowLocusts.Stage.FEW, true)
	await _shot("glass_few", from_yard, glass)
	await _shot("glass_few_near", locusts.to_global(Vector3(1576.6, 10.85, -96.0)), locusts.to_global(Vector3(1575.8, 10.95, -97.8)))
	await _shot("glass_few_inside", locusts.to_global(Vector3(1576.8, 10.8, -100.2)), locusts.to_global(Vector3(1577.2, 11.1, -97.6)))
	locusts._apply(WindowLocusts.Stage.MANY, true)
	await _shot("glass_many", from_yard, glass)
	await _shot("glass_many_near", locusts.to_global(Vector3(1579.6, 10.85, -95.4)), locusts.to_global(Vector3(1579.9, 11.0, -97.2)))
	await _shot("glass_many_inside", locusts.to_global(Vector3(1579.4, 10.8, -99.6)), locusts.to_global(Vector3(1579.9, 11.0, -97.2)))
	locusts._apply(WindowLocusts.Stage.CLOUD, true)
	var lamp: Vector3 = locusts._round.global_position
	await _shot("cloud", lamp + Vector3(0.0, -2.0, -7.5), lamp)
	await _shot("cloud_near", lamp + Vector3(1.0, -1.8, -3.0), lamp)
	# They have ridden away: the hall goes dark row by row, he stands at the last glass, and the locusts are still on it.
	story.scare._apply_state(int(CashierScare.State.LEAVING), 0.0, 0, Vector3.ZERO)
	for index: int in 6:
		await _shot("leaving_%d" % index, locusts.to_global(Vector3(1577.8, 10.9, -90.0)), glass, 1)
		await get_tree().create_timer(2.0).timeout
	locusts._lamp.visible = false
	for index: int in 4:
		await get_tree().create_timer(0.3).timeout
		await _shot("scatter_%d" % index, lamp + Vector3(0.0, -2.0, -7.5), lamp, 1)


func _shot(called: String, from: Vector3, at: Vector3, frames: int = 14) -> void:
	if _only != "" and not called.contains(_only):
		return
	_camera.global_position = from
	_camera.look_at(at)
	for frame: int in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, called])
