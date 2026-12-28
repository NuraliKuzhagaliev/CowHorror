extends GutTest
## The player's own body in their own eyes: a landing sinks and comes back, a hard stop throws the weight forward, a knee
## gives when the breath is gone, a kerb rolls under the eyes. And with the comfort settings nothing of it moves.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ACTIONS: Array[StringName] = [&"move_forward", &"sprint", &"jump"]

var _bob_was: bool
var _shake_was: float
var _player: Player
var _camera: Camera3D


func before_each() -> void:
	_bob_was = Settings.head_bob
	_shake_was = Settings.camera_shake
	Settings.head_bob = true
	Settings.camera_shake = 1.0
	_box(Vector3(0.0, -0.5, 0.0), Vector3(400.0, 1.0, 400.0))


func after_each() -> void:
	for action: StringName in ACTIONS:
		Input.action_release(action)
	Settings.head_bob = _bob_was
	Settings.camera_shake = _shake_was


func _box(center: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child_autofree(body)
	body.global_position = center


func _spawn(at: Vector3 = Vector3.ZERO) -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	_player.name = "1"
	_player.character = 1
	_player.position = at
	add_child_autofree(_player)
	_camera = _player.camera()


## The most the camera leaves its place in the head: metres and radians.
func _watch(seconds: float) -> Dictionary:
	var out: Dictionary = {"moved": 0.0, "turned": 0.0, "low": 0.0, "nod": 0.0, "roll": 0.0}
	var left: float = seconds
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()
		out["moved"] = maxf(out["moved"], (_camera.position + Vector3(_camera.h_offset, _camera.v_offset, 0.0)).length())
		out["turned"] = maxf(out["turned"], _camera.rotation.length())
		out["low"] = minf(out["low"], _camera.position.y + _camera.v_offset)
		out["nod"] = minf(out["nod"], _camera.rotation.x)
		out["roll"] = maxf(out["roll"], absf(_camera.rotation.z))
	return out


func test_with_the_comfort_settings_nothing_moves() -> void:
	Settings.head_bob = false
	Settings.camera_shake = 0.0
	_spawn(Vector3(0.0, 0.9, 0.0))
	var fell: Dictionary = await _watch(0.8)
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var ran: Dictionary = await _watch(1.0)
	Input.action_release(&"move_forward")
	var skidded: Dictionary = await _watch(0.4)
	Input.action_press(&"move_forward")
	await _watch(0.5)
	(_player.get_node(^"%Stamina") as Stamina).spend(100.0)
	var gave: Dictionary = await _watch(0.4)
	for seen: Dictionary in [fell, ran, skidded, gave]:
		assert_lt(float(seen["moved"]), 0.001, "metres")
		assert_lt(rad_to_deg(float(seen["turned"])), 0.01, "degrees")


func test_a_landing_sinks_and_comes_back() -> void:
	_spawn(Vector3(0.0, 0.9, 0.0))
	var fell: Dictionary = await _watch(0.75)
	assert_between(-float(fell["low"]), 0.04, 0.14, "the view sinks when the feet hit")
	assert_lt(float(fell["nod"]), -deg_to_rad(0.4), "and nods")
	_camera.call(&"land", 40.0)
	var worst: Dictionary = await _watch(0.4)
	assert_lt(-float(worst["low"]), 0.145, "never further than that")
	assert_gt(_camera.position.y + _camera.v_offset, -0.01, "back within 0.4 s")


func test_a_hard_stop_throws_the_weight_forward() -> void:
	_spawn()
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await _watch(1.0)
	var heard: Array[float] = []
	var noise: NoiseSystem = add_child_autofree(NoiseSystem.new()) as NoiseSystem
	noise.noise_made.connect(func(_at: Vector3, radius: float, _kind: int, _peer: int) -> void: heard.append(radius))
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	var seen: Dictionary = await _watch(0.35)
	assert_lt(float(seen["nod"]), -deg_to_rad(0.9), "the head goes on")
	assert_has(heard, FootstepEmitter.SKID_RADIUS, "the soles are heard")
	await _watch(0.4)
	assert_almost_eq(_camera.rotation.x, 0.0, 0.002)


func test_a_knee_gives_when_the_breath_is_gone() -> void:
	_spawn()
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	await _watch(0.8)
	(_player.get_node(^"%Stamina") as Stamina).spend(100.0)
	var seen: Dictionary = await _watch(0.3)
	assert_lt(float(seen["low"]), -0.07, "the view drops")
	assert_gt(float(seen["roll"]), deg_to_rad(1.2), "and tips over the knee")
	assert_lt(Vector2(_player.velocity.x, _player.velocity.z).length(), 3.0, "it costs speed")
	await _watch(0.7)
	assert_gt(Vector2(_player.velocity.x, _player.velocity.z).length(), 3.3, "and on")
	assert_gt(_player.gait.landed_for, 0.5, "once")


func test_a_kerb_rolls_under_the_eyes() -> void:
	_box(Vector3(0.0, 0.125, -5.0), Vector3(6.0, 0.25, 6.0))
	_spawn()
	Input.action_press(&"move_forward")
	var head: Node3D = _player.get_node(^"%Head") as Node3D
	var last: float = head.global_position.y
	var worst: float = 0.0
	var left: float = 3.4
	while left > 0.0:
		await get_tree().process_frame
		var delta: float = get_process_delta_time()
		left -= delta
		# What one tick of 1/60 s would show at this rate.
		worst = maxf(worst, absf(head.global_position.y - last) * minf(1.0, (1.0 / 60.0) / maxf(delta, 0.0001)))
		last = head.global_position.y
	gut.p("the eyes move %.3f m a tick at most over a 0.25 m kerb, up and down" % worst)
	assert_lt(_player.global_position.z, -8.0, "up on it and down again")
	assert_lt(worst, 0.04)


func test_panic_shivers_and_does_not_rock() -> void:
	assert_gt(StressFx.SWAY_HZ, 0.7, "slower than this makes one sick")
	assert_lt(StressFx.SWAY_ROLL, deg_to_rad(1.6))
	assert_lt(StressFx.sway_wave(0.0), 0.2, "it comes in waves")
	assert_almost_eq(StressFx.sway_wave(StressFx.SWAY_WAVE / 2.0), 1.0, 0.01)


func test_the_thing_in_the_hand_gives_a_moment_after_the_view() -> void:
	_spawn(Vector3(0.0, 0.9, 0.0))
	var animator: CharacterAnimator = _player.animator
	var sway: HandSway = (animator.pose_modifier().hands as HeldHands).sway
	var lowest_view: Vector2 = Vector2.ZERO
	var lowest_hand: Vector2 = Vector2.ZERO
	var time: float = 0.0
	while time < 1.0:
		await get_tree().process_frame
		time += get_process_delta_time()
		if _camera.v_offset < lowest_view.y:
			lowest_view = Vector2(time, _camera.v_offset)
		if sway.offset.y < lowest_hand.y:
			lowest_hand = Vector2(time, sway.offset.y)
	gut.p("the view is lowest at %.3f s (%.3f m), the hand at %.3f s (%.3f m)" % [lowest_view.x, lowest_view.y, lowest_hand.x, lowest_hand.y])
	assert_lt(lowest_hand.y, -0.012, "the hand gives")
	assert_gt(lowest_hand.x, lowest_view.x, "after the view")
