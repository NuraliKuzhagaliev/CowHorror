extends GutTest
## The beam (TorchBeam, Flashlight) and the dust in it (AirDust): each make paints its own picture, the lamp swings with the
## hand and never leaves the body, one's own torch always casts shadows, dust is seen only where a light is.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _player: Player
var _light: Flashlight
var _quality: int


func before_each() -> void:
	_quality = Settings.quality
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	add_child_autofree(_player)
	_light = _player.get_node(^"%Flashlight") as Flashlight
	await wait_physics_frames(2)


func after_each() -> void:
	Settings.quality = _quality
	Settings.apply()


func test_each_make_paints_its_own_picture() -> void:
	var seen: Dictionary[int, StringName] = {}
	for make: StringName in Flashlight.MAKES:
		assert_true(TorchBeam.MAKES.has(make), "%s has a picture" % make)
		var image: Image = TorchBeam.paint(make)
		seen[hash(image.get_data())] = make
		assert_eq(image.get_size(), Vector2i(TorchBeam.SIZE, TorchBeam.SIZE))
		assert_eq(image.get_pixel(1, 1), Color.BLACK, "%s: nothing in the corner" % make)
		var middle: float = _mean(image, 0.055, 0.1)
		assert_gt(middle, 2.0 * _mean(image, 0.42, 0.56), "%s: the core is hot, the pool is soft" % make)
		assert_eq(TorchBeam.picture(make), TorchBeam.picture(make), "made once")
	assert_eq(seen.size(), Flashlight.MAKES.size())
	assert_eq(TorchBeam.picture(&"no_such_thing"), TorchBeam.picture(ItemCatalog.FLASHLIGHT))


## In an open yard no wall gives the light back: the ground before the feet must get some of it.
func test_more_of_the_light_goes_before_the_feet_than_to_the_ceiling() -> void:
	for make: StringName in Flashlight.MAKES:
		var image: Image = TorchBeam.paint(make)
		var middle: int = image.get_width() / 2
		var aside: int = int(middle * 0.5)
		var down: float = 0.0
		var up: float = 0.0
		for x: int in range(middle - 8, middle + 8):
			down += image.get_pixel(x, middle + aside).srgb_to_linear().g
			up += image.get_pixel(x, middle - aside).srgb_to_linear().g
		assert_gt(down, up * 1.3, String(make))


## The mean light (linear) in a ring round the middle.
func _mean(image: Image, from: float, to: float) -> float:
	var sum: float = 0.0
	var count: int = 0
	for y: int in range(0, image.get_height(), 2):
		for x: int in range(0, image.get_width(), 2):
			var far: float = ((Vector2(x, y) + Vector2(0.5, 0.5)) / image.get_width() * 2.0 - Vector2.ONE).length()
			if far >= from and far < to:
				sum += image.get_pixel(x, y).srgb_to_linear().g
				count += 1
	return sum / maxf(count, 1.0)


func test_ones_own_torch_casts_shadows_on_every_setting_a_friends_does_not_on_low() -> void:
	for quality: int in Settings.Quality.values():
		Settings.quality = quality
		Settings.apply()
		assert_true(_light.shadow_enabled, "the picture of the lens needs them (quality %d)" % quality)
	assert_not_null(_light.light_projector)
	for quality: int in [Settings.Quality.VERY_LOW, Settings.Quality.LOW]:
		Settings.quality = quality
		assert_false(Settings.flashlight_shadows(), "friends are asked by this one")


func test_the_lamp_stays_within_the_body_however_the_hand_swings() -> void:
	_light.set_on(true)
	var most: float = 0.0
	for step: int in 240:
		_player.animator._hands.sway.offset = Vector3(sin(step * 0.4), cos(step * 0.7), 0.0) * 0.05 + Vector3(0.0, -0.035, 0.0)
		_light._swing(1.0 / 60.0)
		most = maxf(most, Vector2(_light.position.x, _light.position.z).length())
	assert_lt(most, 0.36, "it does not swing through a wall one stands at")
	assert_gt(most, 0.29, "it does swing")


func test_ten_presses_in_a_second_leave_it_sane() -> void:
	for press: int in 10:
		_light.toggle()
		await wait_physics_frames(6)
	assert_true(_light.position.is_finite() and _light.rotation.is_finite())
	assert_between(_light.light_energy, 0.0, Flashlight.FULL_ENERGY + 0.001)


func test_a_wall_beside_the_eyes_draws_the_lamp_back() -> void:
	_player.set_physics_process(false)
	_light.set_on(true)
	_light._shine(true)
	_light._physics_process(1.0 / 60.0)
	assert_eq(_light._free_way, 1.0)
	var wall: StaticBody3D = Graybox.box(self, Vector3(0.1, 4.0, 4.0), _player.global_position + Vector3(-0.2, 1.0, 0.0), Color.WHITE)
	await wait_physics_frames(2)
	_light._shine(true)
	_light._physics_process(1.0 / 60.0)
	assert_lt(_light._free_way, 0.7, "it does not shine from inside the wall")
	wall.queue_free()


func test_dust_is_only_where_a_light_is() -> void:
	var dust: AirDust = AirDust.create(add_child_autofree(Node3D.new()) as Node3D)
	await wait_process_frames(2)
	var eye: Vector3 = _light.global_position
	_light.visible = false
	assert_eq(dust.gather(eye), 0, "a dark torch shows none")
	_light.visible = true
	assert_eq(dust.gather(eye), 1)
	assert_eq(dust.gather(eye + Vector3(AirDust.TORCH_REACH + 1.0, 0.0, 0.0)), 0, "too far off to matter")


func test_low_quality_has_fewer_specks_and_a_seventh_fall_takes_the_first() -> void:
	Settings.quality = Settings.Quality.LOW
	Settings.apply()
	var dust: AirDust = AirDust.create(add_child_autofree(Node3D.new()) as Node3D)
	assert_eq(dust.multimesh.instance_count, 90 + AirDust.FALLS * AirDust.EACH_FALL)
	Settings.quality = Settings.Quality.HIGH
	Settings.apply()
	assert_eq(dust.multimesh.instance_count, 220 + AirDust.FALLS * AirDust.EACH_FALL)
	for index: int in 7:
		dust.fall(Vector3(index, 3.0, 0.0), 1.0)
	assert_eq(dust.falling(), AirDust.FALLS)


func test_the_tests_do_not_write_into_the_players_own_settings() -> void:
	assert_eq(Settings.path(), Settings.TEST_PATH)
	assert_eq(ControlBindings.path(), ControlBindings.TEST_PATH)
