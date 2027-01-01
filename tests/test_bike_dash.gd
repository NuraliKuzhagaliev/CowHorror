extends GutTest
## Shift in the saddle: standing on the pedals, as long as the legs last, on the evening's bikes until the thorns; and what
## a hit does while they play tag.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const PACE: float = RiversideStory.RIDE_SPEED * VehicleRules.FRIEND_LEAD

var _world: Node3D
var _bike: Vehicle
var _player: Player


func before_each() -> void:
	_world = add_child_autofree(Node3D.new()) as Node3D
	_box(Vector3(20.0, 1.0, 600.0), Vector3(0.0, -0.5, 0.0))
	_bike = Vehicle.create(Vehicle.Kind.BIKE)
	_bike.max_speed = PACE
	_bike.is_outing = true
	_bike.can_dash = true
	_world.add_child(_bike)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_world.add_child(_player)
	_bike.occupants[0] = 1
	_player.board(_bike, 0)
	_bike.speed = PACE
	await wait_physics_frames(3)
	Input.action_press(&"move_forward")


func after_each() -> void:
	for action: StringName in [&"move_forward", &"sprint", &"crouch"]:
		Input.action_release(action)


func _box(size: Vector3, at: Vector3) -> void:
	var solid: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	solid.position = at
	solid.add_child(shape)
	_world.add_child(solid)


func _breath() -> Stamina:
	return _player.get_node(^"%Stamina") as Stamina


func test_the_bike_shoots_forward_at_once() -> void:
	Input.action_press(&"sprint")
	await wait_physics_frames(12)
	assert_gt(_bike.speed, PACE + 0.8, "felt within a fifth of a second")
	await wait_physics_frames(20)
	assert_almost_eq(_bike.speed, BikeDash.SPEED, 0.15)
	assert_lt(_bike.speed, Vehicle.CRASH_SPEED, "never a crash by itself")


func test_the_legs_last_as_long_as_a_run_and_rest_as_the_breath_does() -> void:
	Input.action_press(&"sprint")
	var from: int = Engine.get_physics_frames()
	while not _breath().are_legs_spent and Engine.get_physics_frames() - from < 1800:
		await wait_physics_frames(1)
	var run: float = Stamina.MAXIMUM / _breath().drain_per_second
	assert_between((Engine.get_physics_frames() - from) / 60.0, run - 0.2, run + 1.2, "a run on foot (and the moment until the bike is fast)")
	assert_false(_breath().is_winded, "nobody pants in the saddle")
	assert_eq(_breath().value, Stamina.MAXIMUM, "and whoever gets off can run")
	from = Engine.get_physics_frames()
	await wait_physics_frames(3)
	while not _bike.is_dashing and Engine.get_physics_frames() - from < 600:
		await wait_physics_frames(1)
	assert_lt((Engine.get_physics_frames() - from) / 60.0, 3.5, "the key held down: soon they stand up again")
	Input.action_release(&"sprint")
	await wait_physics_frames(400)
	assert_eq(_breath().legs, 1.0, "six and a half seconds later they are as good as new")


func test_tired_legs_are_heard_in_the_bell() -> void:
	assert_eq(BikeBell.voice_of(_player), BikeBell.Voice.CALM)
	_breath().legs = 0.1
	assert_eq(BikeBell.voice_of(_player), BikeBell.Voice.HURRIED)


func test_not_with_the_key_alone_nor_softly() -> void:
	Input.action_release(&"move_forward")
	Input.action_press(&"sprint")
	await wait_physics_frames(20)
	assert_lt(_bike.speed, PACE, "nobody pedals")
	Input.action_press(&"move_forward")
	Input.action_press(&"crouch")
	await wait_physics_frames(120)
	assert_lt(_bike.speed, Vehicle.SOFT_PEDALS + 0.2, "Ctrl is Ctrl")
	assert_false(_bike.is_dashing)


func test_nothing_of_it_after_the_thorns() -> void:
	_breath().spend(50.0)
	_bike.tyres.set_to(BikeTyres.State.MENDED)
	_bike.speed = PACE
	Input.action_press(&"sprint")
	await wait_physics_frames(120)
	assert_almost_eq(_bike.speed, PACE, 0.2)
	assert_almost_eq(_breath().value, 50.0, 0.01, "the chase and the corn: the breath stays as it was")


func test_a_bike_of_another_chapter_is_as_it_was() -> void:
	_bike.is_outing = false
	_breath().spend(50.0)
	Input.action_press(&"sprint")
	await wait_physics_frames(120)
	assert_almost_eq(_bike.speed, PACE, 0.2)
	assert_almost_eq(_breath().value, 50.0, 0.01)


func test_playing_tag_a_wall_only_shakes_the_handlebar() -> void:
	_box(Vector3(10.0, 3.0, 1.0), Vector3(0.0, 1.5, -12.0))
	_bike.is_playing = true
	_bike.speed = Vehicle.CRASH_SPEED + 1.0
	Input.action_press(&"sprint")
	var shaken: bool = false
	for tick: int in 180:
		await wait_physics_frames(1)
		shaken = shaken or _bike.balance.is_shaking()
	assert_true(shaken)
	assert_eq(_bike.driver(), 1, "still in the saddle")
	assert_eq(_bike.health, _bike.max_health)


func test_the_handlebar_swings_and_the_bike_goes_on() -> void:
	var heading: float = _bike.rotation.y
	_bike.wobble()
	var most: float = 0.0
	for tick: int in 90:
		await wait_physics_frames(1)
		most = maxf(most, absf(_bike.rotation.y - heading))
	assert_gt(most, 0.01, "it is felt")
	assert_lt(absf(_bike.rotation.y - heading), 0.25, "and nobody is off the path for it")
	assert_almost_eq(_bike.speed, PACE, 0.3)
