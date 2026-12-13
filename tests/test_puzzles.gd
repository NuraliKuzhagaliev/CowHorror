extends GutTest
## Seeds, the code lock, holding, hiding and boosts, on the host of a one-player game.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _player: Player


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	add_child_autofree(NoiseSystem.new())
	_player = _make_player(1, Vector3.ZERO)


func _make_player(peer_id: int, at: Vector3) -> Player:
	var player: Player = PLAYER.instantiate()
	player.name = str(peer_id)
	player.position = at
	add_child_autofree(player)
	return player


func _spot(capacity: int) -> HideSpot:
	var spot: HideSpot = HideSpot.new()
	spot.capacity = capacity
	var use: Interactable = Interactable.new()
	use.name = "Interactable"
	spot.add_child(use)
	spot.position = Vector3(0.0, 0.0, -3.0)
	add_child_autofree(spot)
	return spot


func test_the_seed_makes_the_codes() -> void:
	assert_eq(SeedService.code_for(&"a", 4, 7), SeedService.code_for(&"a", 4, 7))
	assert_ne(SeedService.code_for(&"a", 4, 7), SeedService.code_for(&"a", 4, 8))
	assert_ne(SeedService.code_for(&"a", 4, 7), SeedService.code_for(&"b", 4, 7))
	assert_eq(SeedService.code_for(&"a", 3, 7).length(), 3)
	assert_true(SeedService.code_for(&"a", 4, 7).is_valid_int())


func test_a_wrong_code_does_not_open_the_lock() -> void:
	var door: Door = (load("res://game/interaction/door.tscn") as PackedScene).instantiate() as Door
	door.is_locked = true
	add_child_autofree(door)
	var lock: CodeLock = (load("res://levels/sandbox/sandbox.tscn") as PackedScene).instantiate().get_node("CodeLock1") as CodeLock
	add_child_autofree(lock.get_parent())
	lock = lock.get_parent().get_node("CodeLock1") as CodeLock
	lock.global_position = _player.global_position + Vector3(0.0, 0.0, -1.0)
	var real: String = lock.expected_code()
	lock._check.rpc_id(1, "0000" if real != "0000" else "1111")
	assert_false(lock.is_solved)
	lock._check.rpc_id(1, real)
	assert_true(lock.is_solved)
	assert_false(lock.door.is_locked)


func test_too_many_wrong_codes_lock_out() -> void:
	var sandbox: Node = add_child_autofree((load("res://levels/sandbox/sandbox.tscn") as PackedScene).instantiate())
	var lock: CodeLock = sandbox.get_node("CodeLock1") as CodeLock
	_player.global_position = lock.global_position + Vector3(0.0, -1.3, 1.0)
	var real: String = lock.expected_code()
	var wrong: String = "0000" if real != "0000" else "1111"
	for i: int in CodeLock.MAX_WRONG:
		lock._check.rpc_id(1, wrong)
	lock._check.rpc_id(1, real)
	assert_false(lock.is_solved)


func test_holding_fills_the_ring_and_needs_both_for_coop() -> void:
	var second: Player = _make_player(2, Vector3(1.0, 0.0, 0.0))
	var body: StaticBody3D = add_child_autofree(StaticBody3D.new())
	var use: Interactable = Interactable.new()
	use.name = "Interactable"
	use.kind = Interactable.Kind.COOP_HOLD
	use.hold_seconds = 0.2
	body.add_child(use)
	watch_signals(use)
	use.set_holding(_player, true)
	await wait_physics_frames(30)
	assert_signal_not_emitted(use, "interacted")
	use.set_holding(second, true)
	await wait_physics_frames(30)
	assert_signal_emitted(use, "interacted")


func test_letting_go_drains_the_ring() -> void:
	var body: StaticBody3D = add_child_autofree(StaticBody3D.new())
	var use: Interactable = Interactable.new()
	use.name = "Interactable"
	use.kind = Interactable.Kind.HOLD
	use.hold_seconds = 2.0
	body.add_child(use)
	use.set_holding(_player, true)
	await wait_physics_frames(30)
	assert_gt(use.progress, 0.1)
	use.set_holding(_player, false)
	await wait_physics_frames(60)
	assert_eq(use.progress, 0.0)


func test_a_spot_takes_only_its_capacity() -> void:
	var spot: HideSpot = _spot(1)
	var second: Player = _make_player(2, Vector3(1.0, 0.0, 0.0))
	spot._apply_enter.rpc(1)
	assert_true(_player.hiding.is_in_spot())
	spot._on_interacted(second)
	assert_false(second.hiding.is_hidden())
	assert_eq(spot.occupants, [1])


func test_hiding_switches_the_flashlight_off_and_locks_it() -> void:
	var spot: HideSpot = _spot(1)
	var light: Flashlight = _player.get_node(^"%Flashlight") as Flashlight
	light.set_on(true)
	spot._apply_enter.rpc(1)
	assert_false(light.is_on)
	light.set_on(true)
	assert_false(light.is_on)


func test_leaving_a_spot_frees_it() -> void:
	var spot: HideSpot = _spot(1)
	spot._apply_enter.rpc(1)
	await wait_seconds(HideController.ENTER_SECONDS + 0.2)
	assert_true(_player.hiding.can_leave())
	spot._request_leave.rpc_id(1)
	await wait_seconds(HideController.LEAVE_SECONDS + 0.2)
	assert_false(_player.hiding.is_hidden())
	assert_eq(spot.occupants.size(), 0)


func test_running_out_of_breath_gasps() -> void:
	var spot: HideSpot = _spot(1)
	spot._apply_enter.rpc(1)
	await wait_seconds(HideController.ENTER_SECONDS + 0.2)
	var noise: NoiseSystem = NoiseSystem.current
	watch_signals(noise)
	_player.hiding._set_breath.rpc(true)
	_player.get_node(^"%Stamina").spend(200.0)
	await wait_physics_frames(3)
	assert_signal_emitted(noise, "noise_made")
	# The out-of-breath panting (4 m) comes too; the hiding gasp is the 6 m one.
	var radii: Array[float] = []
	for index: int in get_signal_emit_count(noise, "noise_made"):
		radii.append(float(get_signal_parameters(noise, "noise_made", index)[1]))
	assert_true(radii.has(HideController.GASP_RADIUS), "the gasp of a hidden player")
	assert_true(_player.hiding.has_cue)


func test_a_boost_lasts_a_short_time() -> void:
	var pad: BoostSpot = BoostSpot.new()
	var use: Interactable = Interactable.new()
	use.name = "Interactable"
	pad.add_child(use)
	add_child_autofree(pad)
	pad._on_interacted(_player)
	assert_true(pad.is_active)
	await wait_seconds(BoostSpot.ACTIVE_SECONDS + 0.3)
	assert_false(pad.is_active)


func _climb_the_high_block(boosted: bool) -> float:
	var sandbox: Node = add_child_autofree((load("res://levels/sandbox/sandbox.tscn") as PackedScene).instantiate())
	_player.global_position = Vector3(-6.0, 0.05, -4.9)
	_player.rotation = Vector3.ZERO
	await wait_physics_frames(3)
	if boosted:
		(sandbox.get_node("BoostPad") as BoostSpot)._on_interacted(_player)
	(sandbox.get_node("HighBlock") as Climbable)._on_interacted(_player)
	await wait_seconds(1.2)
	return _player.global_position.y


func test_a_boost_makes_a_high_ledge_climbable() -> void:
	var height: float = await _climb_the_high_block(true)
	assert_gt(height, 1.9)


func test_the_high_ledge_is_too_high_without_a_boost() -> void:
	var height: float = await _climb_the_high_block(false)
	assert_lt(height, 0.5)
