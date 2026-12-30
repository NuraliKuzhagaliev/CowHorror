extends Node
## The great frights of the dreams (DreamFright), each as a strip of pictures on the screen of the game, with a sleeper who
## behaves as it waits for: who looks back, walks past a pillar, turns to the door.
## godot --path . --resolution 1280x720 res://tools/capture_dream_frights.tscn -- pixels|smooth OUT_PREFIX KIND
## KIND: fire pillar door lamps crow post film hanging

const WAY_TEST: GDScript = preload("res://tests/test_dream_way.gd")
const THEMES: Dictionary[String, int] = {"fire": 0, "pillar": 0, "door": 1, "lamps": 1, "crow": 2, "post": 2, "film": 3, "hanging": 3}
const PLACES: Array[Vector3] = [Vector3(0.0, 0.0, -17.0), Vector3(-14.5, 0.0, -16.0), Vector3(0.0, 0.0, -13.0), Vector3(2.4, 0.0, -23.0)]
const TURNS: float = 5.0
const EVERY: float = 0.1

var _stage: DreamStage
var _dream: Dream
var _fright: DreamFright
var _since: float = 0.0


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var kind: String = args[2]
	var theme: int = THEMES[kind]
	_stage = DreamStage.create(self, theme, 11, args[0])
	_dream = _stage.dream
	await _stage.wait(3.5)
	_stage.stand(PLACES[theme], Vector3.LEFT if theme == 1 else Vector3.FORWARD)
	_dream.friends.finish()
	_dream.scares.is_quiet = true
	_dream.lesson.stop()
	_dream.frights.set_physics_process(false)
	for fright: DreamFright in _dream.frights._waiting:
		if (fright.get_script() as Script).get_global_name() == "DreamFright" + kind.capitalize():
			_fright = fright
	await call("_show_" + kind)
	Input.action_release(&"move_forward")
	_stage.save_strip("%s%s.png" % [args[1], kind], 5)
	get_tree().quit()


func _fork() -> void:
	for tick: int in 1500:
		if _dream.way.right_place().is_finite():
			return
		await get_tree().physics_frame


func _tick() -> void:
	await get_tree().physics_frame
	_since += 1.0 / 60.0
	if _since >= EVERY and _dream.frights.current != null:
		_since = 0.0
		await _stage.take(384)


func _turn_to(at: Vector3) -> void:
	var to: Vector3 = DreamWay.flat(at - _dream.walker.position)
	_dream.walker.rotation.y += clampf(angle_difference(_dream.walker.rotation.y, atan2(-to.x, -to.z)), -TURNS / 60.0, TURNS / 60.0)


func _start() -> bool:
	_fright.trail = _dream.frights.trail
	if not _fright.may_begin():
		return false
	print("BEGINS")
	_dream.frights._was_nothing = true
	_dream.frights._begin(_fright)
	_dream.frights.set_physics_process(true)
	return true


## To its end, with something to do in every tick.
func _play(each: Callable, seconds: float) -> void:
	for tick: int in int(seconds * 60.0):
		if _dream.frights.current == null:
			break
		if each.is_valid():
			each.call()
		await _tick()
	print("STRUCK ", _fright.has_struck, " after ", _fright.clock)
	for tick: int in 12:
		await _tick()
	await _stage.take(384)


func _show_fire() -> void:
	await _fork()
	for mark: DreamMark in (_dream.way as DreamWayOpen).marks:
		for turn: int in 8:
			var off: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn * TAU / 8.0) * 5.0
			_stage.stand(mark.position - off, off)
			await _stage.wait(0.1)
			if _start():
				await _play(Callable(), 9.0)
				return


func _show_pillar() -> void:
	_stage.stand(Vector3(2.2, 0.0, -13.5), Vector3.FORWARD)
	Input.action_press(&"move_forward")
	for tick: int in 200:
		if _start():
			break
		await _tick()
	await _play(Callable(), 8.0)


func _show_lamps() -> void:
	for row: int in [-1, -2, 1, 2]:
		for x: float in [-22.0, -30.0, 22.0, -14.0]:
			for look: Vector3 in [Vector3.LEFT, Vector3.RIGHT]:
				_stage.stand(Vector3(x, 0.0, row * 16.0), look)
				await _stage.wait(1.2)
				if _start():
					await _play(Callable(), 12.0)
					return


func _show_door() -> void:
	var reader: Object = (WAY_TEST.get(&"Reader") as GDScript).new()
	reader.set(&"dream", _dream)
	var begun: bool = false
	for tick: int in 5000:
		reader.call(&"tick")
		if (_dream.way as DreamWayHouse).door_behind() != null and _start():
			begun = true
			break
		await _tick()
	Input.action_release(&"move_forward")
	if begun:
		await _play(func() -> void:
			if _fright.clock > 1.5 and not _fright.has_struck and (_fright as DreamFrightDoor)._slammed_at < 0.0:
				_turn_to((_fright as DreamFrightDoor)._door_at()), 14.0)


func _show_crow() -> void:
	_stage.stand(Vector3(0.0, 0.0, 3.0), Vector3.FORWARD)
	Input.action_press(&"move_forward")
	for tick: int in 400:
		_dream.frights._remember()
		if _dream.walker.position.z < -12.0 and _start():
			break
		await _tick()
	Input.action_release(&"move_forward")
	var crow: DreamFrightCrow = _fright as DreamFrightCrow
	await _play(func() -> void:
		var is_back: bool = crow._seen < DreamFrightCrow.LOOKED + 0.25 and crow.clock > 0.6
		var to: Vector3 = crow._crow.position - _dream.walker.position
		_turn_to(_dream.walker.position + (to if is_back else -to)), 24.0)


func _show_post() -> void:
	await _fork()
	var mark: DreamMark = (_dream.way as DreamWayOpen).marks.filter(func(one: DreamMark) -> bool: return not one.is_right)[0]
	for distance: float in [6.0, 5.0, 4.0]:
		_stage.stand(mark.position + mark.looks_to() * distance, -mark.looks_to())
		await _stage.wait(1.0)
		_stage.stand(_dream.walker.position, mark.looks_to())
		await _stage.wait(0.2)
		if _start():
			break
	await _play(func() -> void:
		if _fright.clock > 0.7:
			_turn_to(mark.position), 14.0)


func _show_film() -> void:
	var film: DreamFrightFilm = _fright as DreamFrightFilm
	for view: int in 3:
		await _fork()
		var mark: DreamMark = (_dream.way as DreamWayOpen).right_mark()
		(_dream.way as DreamWayOpen).last_right = mark
		film._reached = 1
		film.on_reached(true)
		film._since = 2.5
		for turn: int in 8:
			var off: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn * TAU / 8.0)
			if [5.0, 9.0, 14.0].any(func(far: float) -> bool: return _dream.world.scenery.is_trap_piece(DreamWorld.piece_of(mark.position + off * far))):
				continue
			_stage.stand(mark.position + off * 5.0, off)
			await _stage.wait(0.1)
			if _start():
				Input.action_press(&"move_forward")
				await _play(Callable(), 5.0)
				Input.action_release(&"move_forward")
				_dream.frights.set_physics_process(false)
				break


func _show_hanging() -> void:
	var trees: Dictionary[Vector2i, Vector3] = (_dream.world.scenery as DreamTree).trees
	for piece: Vector2i in trees:
		_stage.stand(trees[piece] + Vector3(0.0, 0.0, 4.0), Vector3(0.25, 0.0, -1.0))
		await _stage.wait(0.5)
		if _start():
			await _play(Callable(), 8.0)
			return
