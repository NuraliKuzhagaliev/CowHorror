extends GutTest
## Eyes that are taken from a player (ScareKit.seize, LookLock) come to the point and stay there at any number of frames a second, on foot and in a seat.
## A seated body is turned in the physics ticks only: between two of them the picture still shows the old way, and a turn must not be counted twice.
## The frames and the ticks are stepped by hand, so every rate is exact.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const RATES: Array[int] = [30, 60, 200]
const TICK: float = 1.0 / 60.0
## Off the point by this much, or past it (radians), and nobody would call it held.
const NEAR: float = 0.03

var _player: Player
var _bike: Vehicle
var _due: float = 0.0
## The furthest the eyes went past the point (radians).
var _past: float = 0.0


func before_each() -> void:
	ScareKit.forget_seized()
	Settings.scares = Settings.Scares.FULL
	_due = 0.0
	_past = 0.0


func after_each() -> void:
	ScareKit.forget_seized()


func _put(is_seated: bool) -> void:
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	add_child_autofree(_player)
	_player.set_process(false)
	_player.set_physics_process(false)
	if is_seated:
		_bike = Vehicle.create(Vehicle.Kind.BIKE)
		add_child_autofree(_bike)
		_bike.set_process(false)
		_bike.set_physics_process(false)
		_player.board(_bike, 0)
		_player._turn_left = 0.0
		_player._ride(TICK)
	_player._update_head()


## How far the eyes are from the heading of the point (radians, to the left positive).
func _off(point: Vector3) -> float:
	var view: Transform3D = _player.view_transform()
	return wrapf(PathWalker.yaw_of(point - view.origin) - PathWalker.yaw_of(-view.basis.z), -PI, PI)


## `turner` turns the eyes, as it does every frame; the vehicle under them turns by `bend` (radians a second).
func _run(turner: Node, rate: int, seconds: float, point: Vector3, bend: float = 0.0) -> void:
	var side: float = signf(_off(point))
	var frame: float = 1.0 / rate
	for index: int in roundi(seconds * rate):
		_due += frame
		while _due >= TICK - 0.00001:
			_due -= TICK
			if _player.vehicle != null:
				_bike.rotation.y += bend * TICK
				_player._ride(TICK)
		_player._update_head()
		_past = maxf(_past, -_off(point) * side)
		turner._process(frame)
	if _player.vehicle != null:
		_player._ride(TICK)
	_player._update_head()


func _points() -> Array[Vector3]:
	# Beside, and nearly behind.
	return [Vector3(-6.0, 1.6, -0.6), Vector3(5.0, 2.2, 2.4)]


func test_the_kit_holds_the_eyes_on_the_point_at_any_rate() -> void:
	for is_seated: bool in [false, true]:
		for rate: int in RATES:
			for point: Vector3 in _points():
				before_each()
				_put(is_seated)
				var kit: ScareKit = autofree(ScareKit.new()) as ScareKit
				add_child(kit)
				kit.set_process(false)
				assert_true(kit.seize("S1", point, 0.6))
				_run(kit, rate, 0.5, point)
				var told: String = "%s, %d a second, %s: off %.3f, past %.3f" % ["seated" if is_seated else "standing", rate, point, _off(point), _past]
				gut.p(told)
				assert_lt(absf(_off(point)), NEAR, told)
				assert_lt(_past, NEAR, told)
				_player.free()


func test_a_rider_in_a_bend_keeps_the_eyes_on_it() -> void:
	for rate: int in RATES:
		before_each()
		_put(true)
		var kit: ScareKit = autofree(ScareKit.new()) as ScareKit
		add_child(kit)
		kit.set_process(false)
		assert_true(kit.seize("S1", _points()[0], 1.0))
		_run(kit, rate, 0.9, _points()[0], 0.8)
		assert_lt(absf(_off(_points()[0])), NEAR, "%d a second: %.3f" % [rate, _off(_points()[0])])
		_player.free()


## The soft turn takes a share of what is left: counted twice it would go past.
func test_the_lock_draws_them_there_alike_at_any_rate() -> void:
	for is_seated: bool in [false, true]:
		for soft: float in [0.0, 0.8] as Array[float]:
			for rate: int in RATES:
				before_each()
				_put(is_seated)
				var lock: LookLock = LookLock.create(self)
				autofree(lock)
				lock.set_process(false)
				lock.hold_own(_points()[0], 3.0, 0.0, soft)
				_run(lock, rate, 1.6, _points()[0])
				var told: String = "%s, soft %.1f, %d a second: off %.3f, past %.3f" % ["seated" if is_seated else "standing", soft, rate, _off(_points()[0]), _past]
				gut.p(told)
				assert_lt(absf(_off(_points()[0])), NEAR, told)
				assert_lt(_past, NEAR, told)
				_player.free()
