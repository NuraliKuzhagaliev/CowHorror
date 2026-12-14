extends VehTestBase
## The shotgun with real bodies: pellets, the 3-pellet rule, immunity, noise, reload, dry click (M12).

const SHELL: ItemData = preload("res://game/items/data/shell.tres")


class FakeCow:
	extends CharacterBody3D
	var shots: int = 0
	var staggered: float = 0.0

	func on_shot(_from: Vector3) -> void:
		shots += 1

	func on_stunned(seconds: float) -> void:
		staggered = seconds


func _cow(at: Vector3) -> FakeCow:
	var cow: FakeCow = FakeCow.new()
	cow.collision_layer = 1 << 3
	cow.add_to_group(&"monsters")
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.4, 2.2, 2.6)
	shape.shape = box
	cow.add_child(shape)
	add_child_autofree(cow)
	cow.global_position = at
	return cow


func _armed(shells: int) -> Array:
	var player: Player = make_player()
	var gun: WorldItem = autofree(ShotgunState.place(self, "Gun", Vector3(0, 0.5, -2), shells))
	gun.take(player)
	return [player, gun, ShotgunState.of(gun)]


func _fire(player: Player, state: ShotgunState) -> void:
	state.ask_fire(-player.view_transform().basis.z, false)


func test_a_shot_at_a_cow_in_front_hits_and_uses_a_shell() -> void:
	var cow: FakeCow = _cow(Vector3(0, 1.1, -10))
	var made: Array = _armed(2)
	var player: Player = made[0] as Player
	var state: ShotgunState = made[2] as ShotgunState
	await wait_physics_frames(3)
	watch_signals(state)
	_fire(player, state)
	assert_eq(state.loaded, 1)
	assert_eq(cow.shots, 1)
	assert_signal_emitted(state, "fired")


func test_a_second_hit_within_8_seconds_does_nothing_and_the_cooldown_holds() -> void:
	var cow: FakeCow = _cow(Vector3(0, 1.1, -10))
	var made: Array = _armed(2)
	var player: Player = made[0] as Player
	var state: ShotgunState = made[2] as ShotgunState
	await wait_physics_frames(3)
	_fire(player, state)
	_fire(player, state)
	assert_eq(state.loaded, 1, "the second barrel is 0.35 s later, not at once")
	await wait_seconds(0.5)
	_fire(player, state)
	assert_eq(state.loaded, 0)
	assert_eq(cow.shots, 1, "shot-immune for 8 s")


func test_a_miss_changes_nothing_but_still_makes_noise() -> void:
	var cow: FakeCow = _cow(Vector3(30, 1.1, -10))
	var noise: NoiseSystem = add_child_autofree(NoiseSystem.new())
	var radii: Array[float] = []
	noise.noise_made.connect(func(_at: Vector3, radius: float, _kind: int, _src: int) -> void: radii.append(radius))
	var made: Array = _armed(2)
	var player: Player = made[0] as Player
	var state: ShotgunState = made[2] as ShotgunState
	await wait_physics_frames(3)
	_fire(player, state)
	assert_eq(cow.shots, 0)
	assert_true(radii.has(60.0), "heard 60 m away")
	assert_eq(state.loaded, 1)


func test_out_of_range_and_behind_a_wall_do_not_hit() -> void:
	var far: FakeCow = _cow(Vector3(0, 1.1, -40))
	var wall: StaticBody3D = Graybox.box(self, Vector3(8, 4, 0.4), Vector3(0, 2, -5), Color.GRAY)
	autofree(wall)
	var near: FakeCow = _cow(Vector3(0, 1.1, -10))
	var made: Array = _armed(2)
	var player: Player = made[0] as Player
	var state: ShotgunState = made[2] as ShotgunState
	await wait_physics_frames(3)
	_fire(player, state)
	assert_eq(near.shots, 0, "a wall in between")
	assert_eq(far.shots, 0, "40 m is out of range")


func test_an_empty_gun_clicks_and_never_fires() -> void:
	var cow: FakeCow = _cow(Vector3(0, 1.1, -10))
	var made: Array = _armed(0)
	var player: Player = made[0] as Player
	var state: ShotgunState = made[2] as ShotgunState
	await wait_physics_frames(3)
	_fire(player, state)
	assert_eq(state.loaded, 0)
	assert_eq(cow.shots, 0)


func test_a_gun_nobody_holds_or_a_dead_shooter_cannot_fire() -> void:
	var cow: FakeCow = _cow(Vector3(0, 1.1, -10))
	var made: Array = _armed(2)
	var player: Player = made[0] as Player
	var gun: WorldItem = made[1] as WorldItem
	var state: ShotgunState = made[2] as ShotgunState
	await wait_physics_frames(3)
	player.is_dead = true
	_fire(player, state)
	assert_eq(state.loaded, 2, "dead")
	player.is_dead = false
	gun.release(Vector3(0, 1, -3), Vector3.ZERO)
	await wait_physics_frames(2)
	state.ask_fire(Vector3(0, 0, -1), false)
	assert_eq(state.loaded, 2, "lying on the ground")
	assert_eq(cow.shots, 0)


func test_reload_takes_1_2_seconds_per_shell_and_eats_the_shells() -> void:
	var made: Array = _armed(0)
	var player: Player = made[0] as Player
	var state: ShotgunState = made[2] as ShotgunState
	var shells: Array[WorldItem] = []
	for index: int in 3:
		var shell: WorldItem = autofree(Graybox.item(self, "Shell%d" % index, SHELL, Vector3(0, 0.5, -3)))
		shell.take(player)
		shells.append(shell)
	await wait_physics_frames(3)
	state.ask_reload()
	assert_true(state.reloading)
	await wait_seconds(1.0)
	assert_eq(state.loaded, 0, "not yet")
	await wait_seconds(0.45)
	assert_eq(state.loaded, 1)
	await wait_seconds(1.3)
	assert_eq(state.loaded, 2)
	assert_false(state.reloading, "full")
	var used: int = 0
	for shell: WorldItem in shells:
		if shell.state == WorldItem.State.CONSUMED:
			used += 1
	assert_eq(used, 2, "two shells used, one left")


func test_firing_interrupts_a_reload() -> void:
	var made: Array = _armed(1)
	var player: Player = made[0] as Player
	var state: ShotgunState = made[2] as ShotgunState
	var shell: WorldItem = autofree(Graybox.item(self, "Shell", SHELL, Vector3(0, 0.5, -3)))
	shell.take(player)
	await wait_physics_frames(3)
	state.ask_reload()
	await wait_seconds(0.4)
	_fire(player, state)
	assert_false(state.reloading)
	await wait_seconds(1.5)
	assert_eq(state.loaded, 0, "the shot used the loaded one; the reload never finished")


func test_reload_needs_shells_and_a_gun_that_is_not_full() -> void:
	var made: Array = _armed(2)
	var state: ShotgunState = made[2] as ShotgunState
	await wait_physics_frames(2)
	state.ask_reload()
	assert_false(state.reloading, "full")
	state.loaded = 0
	state.ask_reload()
	assert_false(state.reloading, "no shells")


func test_a_farmer_is_staggered_through_on_stunned_with_1_5_seconds() -> void:
	var farmer: Farmer = Farmer.new()
	add_child_autofree(farmer)
	var made: Array = _armed(2)
	var state: ShotgunState = made[2] as ShotgunState
	await wait_physics_frames(2)
	state._hit_monster(farmer, Vector3.ZERO)
	assert_eq(ShotgunRules.FARMER_STAGGER, 1.5)
	assert_eq(farmer.state, Zorka.State.STUNNED, "staggered through on_stunned, not the cow's on_shot")


func test_the_loaded_shells_are_saved_and_junk_is_clamped() -> void:
	var made: Array = _armed(2)
	var state: ShotgunState = made[2] as ShotgunState
	assert_eq(state.get_state(), {"loaded": 2})
	state.set_state({"loaded": 1})
	assert_eq(state.loaded, 1)
	state.set_state({"loaded": 99})
	assert_eq(state.loaded, 2)
	state.set_state({"loaded": "x"})
	assert_eq(state.loaded, 2)


func test_the_handler_is_registered_and_refuses_a_sprinting_player() -> void:
	ItemTools.clear()
	ItemTools.register_defaults()
	assert_true(ItemTools.has_handler(ItemData.Tool.SHOTGUN))
	var made: Array = _armed(2)
	var player: Player = made[0] as Player
	var gun: WorldItem = made[1] as WorldItem
	var state: ShotgunState = made[2] as ShotgunState
	var handler: ItemTools.Handler = ItemTools.handler_for(ItemData.Tool.SHOTGUN)
	await wait_physics_frames(2)
	player.is_sprinting = true
	handler.use_pressed(player, gun)
	assert_eq(state.loaded, 2, "no shot while sprinting")
	player.is_sprinting = false
	handler.use_pressed(player, gun)
	assert_eq(state.loaded, 1)
	handler.secondary(player, gun, ItemTools.RELOAD)
	assert_false(state.reloading, "no shells in the slots")
	ItemTools.clear()
	ItemTools.register_defaults()


func test_a_shot_from_a_car_window_does_not_hit_the_own_car() -> void:
	strip(&"road", 50.0, 200.0)
	var cow: FakeCow = _cow(Vector3(0, 1.1, -12))
	var car: Vehicle = make_car(1.0, false)
	car.global_position = Vector3(0, 0.05, 0)
	var made: Array = _armed(2)
	var player: Player = made[0] as Player
	var state: ShotgunState = made[2] as ShotgunState
	await wait_physics_frames(3)
	car._on_interacted(player)
	car._on_interacted(make_player(2))
	await wait_physics_frames(2)
	_fire(player, state)
	assert_eq(state.loaded, 1)
	assert_eq(cow.shots, 1, "the pellets cleared the window and the own car")
