extends GutTest
## The keys of the phone and of the camcorder (`LivingKeys`): the pressed one sinks and burns brighter than the others, it
## comes back when it is let go, and the case nods towards it.

const CAMERA: PackedScene = preload("res://game/evidence/camcorder_model.tscn")


func _tick(keys: LivingKeys, seconds: float) -> void:
	for step: int in int(seconds / 0.01):
		keys.tick(0.01)


func _camera() -> CamcorderLook:
	return add_child_autofree(CAMERA.instantiate()) as CamcorderLook


func test_every_key_of_the_camera_is_there() -> void:
	var look: CamcorderLook = _camera()
	for key: StringName in CamcorderLook.KEYS:
		assert_true(look.keys.has(key), key)
	assert_eq(CamcorderLook.KEYS.size(), CameraBrowser.Press.size())


func test_the_pressed_key_sinks_and_burns_and_the_others_do_not() -> void:
	var look: CamcorderLook = _camera()
	var node: Node3D = look.find_child("cam_key_up", true, false) as Node3D
	var rest: Vector3 = node.position
	look.keys.down(&"up")
	_tick(look.keys, 0.08)
	assert_gt(node.position.distance_to(rest), 0.001, "it goes in")
	assert_eq(look.keys.heat(&"up"), 1.0)
	assert_eq(look.keys.heat(&"down"), 0.0)
	assert_gt(look.keys.turn.length(), 0.001, "the case nods")
	_tick(look.keys, 1.0)
	assert_true(look.keys.is_in(&"up"), "held down it stays in")
	look.keys.up(&"up")
	_tick(look.keys, 1.5)
	assert_almost_eq(node.position, rest, Vector3.ONE * 0.00002)
	assert_eq(look.keys.heat(&"up"), 0.0, "dark again")
	assert_almost_eq(look.keys.turn, Vector3.ZERO, Vector3.ONE * 0.001)


func test_a_short_touch_is_seen_as_well() -> void:
	var look: CamcorderLook = _camera()
	look.keys.tap(&"ok")
	_tick(look.keys, 0.05)
	assert_true(look.keys.is_in(&"ok"))
	_tick(look.keys, 0.2)
	assert_false(look.keys.is_in(&"ok"))


## Up and down nod opposite ways, and so do left and right.
func test_the_case_nods_towards_the_key() -> void:
	var turns: Dictionary[StringName, Vector3] = {}
	for key: StringName in [&"up", &"down", &"left", &"right"]:
		var look: CamcorderLook = _camera()
		look.keys.tap(key)
		_tick(look.keys, 0.03)
		turns[key] = look.keys.turn
	assert_lt(turns[&"up"].x, turns[&"down"].x)
	assert_lt(turns[&"left"].y, turns[&"right"].y)


func test_nothing_is_reckoned_when_nothing_moves() -> void:
	var look: CamcorderLook = _camera()
	look.keys.tap(&"ok")
	_tick(look.keys, 2.0)
	assert_false(look.keys.tick(0.01))
