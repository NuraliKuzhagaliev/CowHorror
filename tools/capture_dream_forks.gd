extends Node
## What a newcomer has to tell apart in a dream: at its first two forks the right mark and a false one, each in the moment
## it is lit, from where the sleeper stands when the fork appears and from the distance where one has to choose. The picture
## of the game on Medium and High (640x360). It walks on through the right mark, then into a false one.
## godot --path . --resolution 1280x720 res://tools/capture_dream_forks.tscn -- THEME(0-3) OUT_PREFIX [SEED]

## From here one more step decides (metres).
const CHOICE: Dictionary[StringName, float] = {&"bridge": 6.0, &"house": 3.0, &"field": 6.0, &"tree": 6.0}

## Walks through the doors of the house as the tests do.
const WAY_TEST: GDScript = preload("res://tests/test_dream_way.gd")

var _dream: Dream
var _prefix: String
var _screen: SubViewport


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_prefix = args[1]
	_screen = SubViewport.new()
	_screen.size = Vector2i(640, 360)
	_screen.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_screen.own_world_3d = true
	Settings.quality = Settings.Quality.MEDIUM
	_screen.positional_shadow_atlas_size = Settings.shadow_atlas()
	add_child(_screen)
	_dream = Dream.create(int(args[0]), int(args[2]) if args.size() > 2 else 11, [-1, 1, 2, 3] as Array[int])
	_screen.add_child(_dream)
	await _wait(2.0)
	_dream.friends.finish()
	_dream.scares.is_quiet = true
	if _dream.theme == &"house":
		_dream.walker.place(Vector3(-20.0, 0.1, -16.0))
	elif _dream.theme == &"field":
		_dream.walker.place(Vector3(0.0, 0.1, -13.0))
	for fork: int in 2:
		if not await _until_fork():
			print("NO FORK ", fork)
			break
		await _show(fork + 1)
		if fork == 0:
			await _through_the_right_one()
	await _into_a_false_one()
	get_tree().quit()


func _until_fork() -> bool:
	for tick: int in 1200:
		if _dream.way.right_place().is_finite():
			return true
		await get_tree().physics_frame
	return false


func _show(fork: int) -> void:
	_dream.walker.frozen = true
	var here: Vector3 = DreamWay.flat(_dream.walker.position)
	var near: float = CHOICE[_dream.theme]
	for is_right: bool in [true, false]:
		var called: String = "f%d_%s" % [fork, "right" if is_right else "false"]
		var mark: Vector3 = _place(is_right)
		if not mark.is_finite():
			print("NONE ", called)
			continue
		await _picture(called + "_stand", here, mark, is_right)
		await _picture(called + "_choose", await _on_the_way(here, mark, near), mark, is_right)
	_look(here, _place(true) - here)
	_dream.walker.frozen = false


## A place of the way one walks to the mark, so far before it.
func _on_the_way(here: Vector3, mark: Vector3, near: float) -> Vector3:
	if _dream.theme == &"house":
		return mark + (here - mark).normalized() * near
	var path: DreamPath = DreamPath.to(_dream.world, here, mark, DreamPath.FINE)
	while not path.advance():
		await get_tree().physics_frame
	var way: PackedVector3Array = path.way()
	for index: int in range(way.size() - 1, 0, -1):
		if way[index - 1].distance_to(mark) >= near:
			return way[index].move_toward(way[index - 1], maxf(near - way[index].distance_to(mark), 0.0))
	return here


func _picture(called: String, from: Vector3, mark: Vector3, is_right: bool) -> void:
	_look(from, mark - from)
	await _lit(mark)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_screen.get_texture().get_image().save_png("%s%s.png" % [_prefix, called])
	print("%s from %.1f m" % [called, from.distance_to(mark)])


## The sleeper as they are led on: what happens at a right mark, a picture at once and one after two seconds.
func _through_the_right_one() -> void:
	var before: float = _dream.scale_of_it.value
	if _dream.theme == &"house":
		var reader: Object = (WAY_TEST.get(&"Reader") as GDScript).new()
		reader.set(&"dream", _dream)
		# Through both rooms, till the next corridor shows its doors.
		for tick: int in 3600:
			if _dream.way.right_marks > 0 and _dream.way.right_place().is_finite():
				break
			reader.call(&"tick")
			await get_tree().physics_frame
		Input.action_release(&"move_forward")
	else:
		await _walk_to(_dream.way.right_place())
	await _after("after_right", before)


func _into_a_false_one() -> void:
	var before: float = _dream.scale_of_it.value
	var at: Vector3 = _place(false)
	if not at.is_finite():
		return
	if _dream.theme == &"house":
		_dream.walker.place(at + (DreamWay.flat(_dream.walker.position) - at) * Vector3(0.0, 0.0, 1.0))
	await _walk_to(at)
	await _after("after_false", before)


func _after(called: String, before: float) -> void:
	for moment: int in 3:
		await RenderingServer.frame_post_draw
		_screen.get_texture().get_image().save_png("%s%s_%d.png" % [_prefix, called, moment])
		await _wait(0.4)
	print("%s: scale %.1f -> %.1f, right %d, false %d" % [called, before, _dream.scale_of_it.value, _dream.way.right_marks, _dream.way.false_marks])


func _walk_to(at: Vector3) -> void:
	var marks: int = _dream.way.right_marks + _dream.way.false_marks
	Input.action_press(&"move_forward")
	for tick: int in 900:
		var to: Vector3 = DreamWay.flat(at - _dream.walker.position)
		if to.length() < 0.35 or (_dream.theme != &"house" and _dream.way.right_marks + _dream.way.false_marks > marks):
			break
		_dream.walker.rotation.y = atan2(-to.x, -to.z)
		await get_tree().physics_frame
	Input.action_release(&"move_forward")


func _place(is_right: bool) -> Vector3:
	if is_right:
		return _dream.way.right_place()
	if _dream.theme == &"house":
		var house: DreamHouse = _dream.world.scenery as DreamHouse
		for key: Vector3i in house.kinds:
			if house.kinds[key] == DreamDoor.Kind.FALSE:
				return (_dream.way as DreamWayHouse)._place_of(key, 0.0)
		return Vector3.INF
	for mark: DreamMark in (_dream.way as DreamWayOpen).marks:
		if not mark.is_right:
			return mark.position
	return Vector3.INF


## Until this mark is lit.
func _lit(at: Vector3) -> void:
	await _wait(0.6)
	for frame: int in 1500:
		await get_tree().process_frame
		if _dream.theme == &"house":
			for key: Vector3i in (_dream.world.scenery as DreamHouse).standing():
				var door: DreamDoor = (_dream.world.scenery as DreamHouse).standing()[key]
				if door.lit >= 0.99 and (_dream.way as DreamWayHouse)._place_of(key, 0.0).distance_to(at) < 0.5:
					return
		else:
			for mark: DreamMark in (_dream.way as DreamWayOpen).marks:
				if mark.position.distance_to(at) < 0.5 and DreamDoor.light_at(mark._phase, DreamMark.LIT) >= 0.99:
					return


func _look(at: Vector3, way: Vector3) -> void:
	_dream.walker.place(at * Vector3(1.0, 0.0, 1.0) + Vector3.UP * 0.1)
	_dream.walker.rotation.y = atan2(-way.x, -way.z)
	_dream.walker._pitch = -0.3 if _dream.theme == &"house" and way.length() < 4.0 else 0.0


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
