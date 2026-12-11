extends GutTest
## The hint ladder, the flare pistol and firecrackers.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")


class Target:
	extends StaticBody3D
	var stunned_for: float = 0.0

	func on_stunned(seconds: float) -> void:
		stunned_for = seconds


class FakePuzzle:
	extends Node
	var puzzle_id: StringName = &"fake"
	var is_solved: bool = false
	var hint_keys: PackedStringArray = ["HINT_LOCK_1", "HINT_LOCK_2", "HINT_LOCK_3"]


var _player: Player
var _noise: NoiseSystem


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_noise = add_child_autofree(NoiseSystem.new())
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position = Vector3(0.0, 0.05, 0.0)
	add_child_autofree(_player)
	await wait_physics_frames(2)


func _item(path: String, at: Vector3) -> WorldItem:
	var item: WorldItem = ITEM.instantiate() as WorldItem
	item.data = load(path) as ItemData
	item.position = at
	add_child_autofree(item)
	return item


func _target_ahead() -> Target:
	var target: Target = add_child_autofree(Target.new())
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(2.0, 3.0, 0.5)
	shape.shape = box
	target.add_child(shape)
	target.position = Vector3(0.0, 1.5, -10.0)
	return target


func test_hints_come_one_by_one_and_not_for_a_solved_puzzle() -> void:
	var notebook: Notebook = add_child_autofree(Notebook.new())
	var hints: HintDirector = add_child_autofree(HintDirector.new())
	var puzzle: FakePuzzle = add_child_autofree(FakePuzzle.new())
	hints.advance(puzzle, 100.0)
	assert_eq(notebook.entries.size(), 0)
	hints.advance(puzzle, 100.0)
	assert_eq(notebook.entries.size(), 1, "after 3 minutes")
	hints.advance(puzzle, 200.0)
	assert_eq(notebook.entries.size(), 2, "after 6 minutes")
	hints.advance(puzzle, 300.0)
	assert_eq(notebook.entries.size(), 3, "after 10 minutes")
	hints.advance(puzzle, 600.0)
	assert_eq(notebook.entries.size(), 3, "nothing more to say")
	var solved: FakePuzzle = add_child_autofree(FakePuzzle.new())
	solved.puzzle_id = &"other"
	solved.is_solved = true
	hints.advance(solved, 1000.0)
	assert_eq(notebook.entries.size(), 3)


func test_a_reload_starts_the_waiting_again() -> void:
	var notebook: Notebook = add_child_autofree(Notebook.new())
	var hints: HintDirector = add_child_autofree(HintDirector.new())
	var puzzle: FakePuzzle = add_child_autofree(FakePuzzle.new())
	hints.advance(puzzle, 170.0)
	hints.reset()
	hints.advance(puzzle, 170.0)
	assert_eq(notebook.entries.size(), 0)


func test_the_pistol_stuns_what_it_hits_and_spends_a_flare() -> void:
	var target: Target = _target_ahead()
	var gun: WorldItem = _item("res://game/items/data/flare_pistol.tres", Vector3(0.0, 0.2, -1.0))
	var flare: WorldItem = _item("res://game/items/data/flare_round.tres", Vector3(1.0, 0.2, -1.0))
	await wait_physics_frames(2)
	_player.inventory.pick_up(gun)
	_player.inventory.pick_up(flare)
	await wait_physics_frames(2)
	watch_signals(_noise)
	_player.inventory._request_fire.rpc_id(1, Vector3(0.0, 0.0, -1.0))
	assert_eq(target.stunned_for, Inventory.FLARE_STUN_SECONDS)
	assert_eq(flare.state, WorldItem.State.CONSUMED)
	assert_signal_emitted(_noise, "noise_made")


func test_without_a_flare_nothing_happens() -> void:
	var target: Target = _target_ahead()
	var gun: WorldItem = _item("res://game/items/data/flare_pistol.tres", Vector3(0.0, 0.2, -1.0))
	await wait_physics_frames(2)
	_player.inventory.pick_up(gun)
	await wait_physics_frames(2)
	_player.inventory._request_fire.rpc_id(1, Vector3(0.0, 0.0, -1.0))
	assert_eq(target.stunned_for, 0.0)


func test_a_wall_stops_the_flare() -> void:
	var wall: StaticBody3D = add_child_autofree(StaticBody3D.new())
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(6.0, 4.0, 0.3)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0.0, 2.0, -5.0)
	var target: Target = _target_ahead()
	var gun: WorldItem = _item("res://game/items/data/flare_pistol.tres", Vector3(0.0, 0.2, -1.0))
	var flare: WorldItem = _item("res://game/items/data/flare_round.tres", Vector3(1.0, 0.2, -1.0))
	await wait_physics_frames(2)
	_player.inventory.pick_up(gun)
	_player.inventory.pick_up(flare)
	await wait_physics_frames(2)
	_player.inventory._request_fire.rpc_id(1, Vector3(0.0, 0.0, -1.0))
	assert_eq(target.stunned_for, 0.0)


func test_a_firecracker_bangs_after_its_fuse() -> void:
	var cracker: WorldItem = _item("res://game/items/data/firecrackers.tres", Vector3(3.0, 0.3, 3.0))
	await wait_physics_frames(2)
	watch_signals(_noise)
	cracker.release(Vector3(3.0, 0.3, 3.0), Vector3.ZERO)
	await wait_seconds(1.0)
	assert_eq(cracker.state, WorldItem.State.IN_WORLD, "the fuse is still burning")
	await wait_seconds(1.5)
	assert_eq(cracker.state, WorldItem.State.CONSUMED)
	var found: bool = false
	for i: int in get_signal_emit_count(_noise, "noise_made"):
		if get_signal_parameters(_noise, "noise_made", i)[1] == 35.0:
			found = true
	assert_true(found, "a 35 m bang was heard")


func test_a_bottle_smash_is_heard_by_monsters() -> void:
	var bottle: WorldItem = _item("res://game/items/data/bottle.tres", Vector3(2.0, 3.0, 2.0))
	await wait_physics_frames(2)
	watch_signals(_noise)
	bottle.release(Vector3(2.0, 3.0, 2.0), Vector3(0.0, -9.0, 0.0))
	await wait_seconds(1.5)
	assert_signal_emitted(_noise, "noise_made")
