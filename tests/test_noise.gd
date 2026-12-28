extends GutTest
## Footstep radii, noise reporting and carrying a heavy thing together.

const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const PLAYER: PackedScene = preload("res://game/player/player.tscn")

var _noise: NoiseSystem


func before_each() -> void:
	_noise = add_child_autofree(NoiseSystem.new())
	watch_signals(_noise)
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5


func _player(peer_id: int, at: Vector3) -> Player:
	var player: Player = PLAYER.instantiate()
	player.name = str(peer_id)
	player.position = at
	add_child_autofree(player)
	return player


func _ladder() -> WorldItem:
	var item: WorldItem = ITEM.instantiate()
	item.data = load("res://game/items/data/ladder.tres") as ItemData
	item.position = Vector3(5.0, 0.2, 0.0)
	add_child_autofree(item)
	return item


func test_step_radius_depends_on_gait_and_surface() -> void:
	assert_eq(FootstepEmitter.step_radius(FootstepEmitter.Gait.WALK, &"concrete"), 5.0)
	assert_eq(FootstepEmitter.step_radius(FootstepEmitter.Gait.CROUCH, &"concrete"), 1.0)
	assert_almost_eq(FootstepEmitter.step_radius(FootstepEmitter.Gait.SPRINT, &"metal"), 21.0, 0.001)
	assert_almost_eq(FootstepEmitter.step_radius(FootstepEmitter.Gait.WALK, &"hay"), 3.0, 0.001)


func test_walking_makes_noise() -> void:
	var player: Player = _player(2, Vector3.ZERO)
	await wait_physics_frames(3)
	for i: int in 30:
		player.global_position.x += 0.06
		await wait_physics_frames(1)
	assert_signal_emitted(_noise, "noise_made")
	var args: Array = get_signal_parameters(_noise, "noise_made")
	assert_eq(args[1], 5.0)
	assert_eq(args[3], 2)


func test_a_second_player_shares_the_load() -> void:
	var first: Player = _player(1, Vector3.ZERO)
	var second: Player = _player(2, Vector3(1.5, 0.0, 0.0))
	var item: WorldItem = _ladder()
	await wait_physics_frames(2)
	first.inventory.pick_up(item)
	assert_eq(first.inventory.speed_factor(), Inventory.HEAVY_SPEED_FACTOR)
	item._on_interacted(second)
	assert_eq(item.helper_id, 2)
	assert_eq(first.inventory.speed_factor(), 1.0)
	assert_eq(second.inventory.speed_factor(), 1.0)
	item.let_go_helper()
	assert_eq(second.inventory.model.heavy, "")
	assert_eq(first.inventory.speed_factor(), Inventory.HEAVY_SPEED_FACTOR)


func test_walking_apart_lets_the_helper_go() -> void:
	var first: Player = _player(1, Vector3.ZERO)
	var second: Player = _player(2, Vector3(1.5, 0.0, 0.0))
	var item: WorldItem = _ladder()
	await wait_physics_frames(2)
	first.inventory.pick_up(item)
	item._on_interacted(second)
	second.global_position.x = 8.0
	await wait_physics_frames(3)
	assert_eq(item.helper_id, 0)
	assert_eq(item.holder_id, 1)


func test_dropping_a_shared_load_frees_both() -> void:
	var first: Player = _player(1, Vector3.ZERO)
	var second: Player = _player(2, Vector3(1.5, 0.0, 0.0))
	var item: WorldItem = _ladder()
	await wait_physics_frames(2)
	first.inventory.pick_up(item)
	item._on_interacted(second)
	first.inventory._request_drop.rpc_id(1)
	await wait_seconds(CharacterAnimator.PUT_DOWN_SECONDS + 0.1)
	assert_eq(item.state, WorldItem.State.IN_WORLD)
	assert_eq(first.inventory.model.heavy, "")
	assert_eq(second.inventory.model.heavy, "")
