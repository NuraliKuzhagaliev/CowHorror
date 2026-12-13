extends GutTest
## The alarm clock (GDD 10, SHOULD): placed, it rings after 10 s for 15 s and lures within 20 m.

const ITEM: PackedScene = preload("res://game/items/world_item.tscn")

var _noise: NoiseSystem
var _heard: Array[float] = []


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_noise = add_child_autofree(NoiseSystem.new())
	_heard.clear()
	_noise.noise_made.connect(func(_at: Vector3, radius: float, _kind: int, _peer: int) -> void: _heard.append(radius))


func _clock() -> WorldItem:
	var item: WorldItem = ITEM.instantiate() as WorldItem
	item.data = (load("res://game/items/data/alarm_clock.tres") as ItemData).duplicate() as ItemData
	item.position = Vector3(0.0, 0.3, 0.0)
	add_child_autofree(item)
	return item


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func test_the_clock_data_follows_the_design() -> void:
	var data: ItemData = load("res://game/items/data/alarm_clock.tres") as ItemData
	assert_eq(data.ring_delay, 10.0)
	assert_eq(data.ring_seconds, 15.0)
	assert_eq(data.ring_radius, 20.0)


func test_a_placed_clock_is_silent_until_its_delay_is_over_then_rings() -> void:
	var clock: WorldItem = _clock()
	clock.data.ring_delay = 0.3
	clock.data.ring_seconds = 2.0
	clock.release(Vector3(0.0, 0.3, 0.0), Vector3.ZERO)
	await _wait(0.15)
	assert_false(_heard.has(20.0), "silent before the delay")
	await _wait(0.5)
	assert_true(_heard.has(20.0), "rings after the delay with a 20 m lure")


func test_a_clock_taken_back_before_it_rings_stays_quiet() -> void:
	var clock: WorldItem = _clock()
	clock.data.ring_delay = 0.3
	clock.data.ring_seconds = 2.0
	clock.release(Vector3(0.0, 0.3, 0.0), Vector3.ZERO)
	clock._apply_held(1)
	await _wait(0.7)
	assert_false(_heard.has(20.0), "a clock in somebody's hand does not ring")


func test_the_ring_stops_after_its_seconds() -> void:
	var clock: WorldItem = _clock()
	clock.data.ring_delay = 0.1
	clock.data.ring_seconds = 2.0
	clock.release(Vector3(0.0, 0.3, 0.0), Vector3.ZERO)
	await _wait(3.8)
	var count: int = _heard.count(20.0)
	await _wait(1.5)
	assert_eq(_heard.count(20.0), count, "no more pulses after the ring is over")
	assert_lte(count, 3)
