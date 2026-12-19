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
	var objective_key: String = ""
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


class NudgingPuzzle:
	extends FakePuzzle
	var nudged: int = 0

	func hint_nudge() -> void:
		nudged += 1


func test_the_ladder_climbs_with_the_time_without_progress() -> void:
	var notebook: Notebook = add_child_autofree(Notebook.new())
	var hints: HintDirector = add_child_autofree(HintDirector.new())
	var puzzle: NudgingPuzzle = add_child_autofree(NudgingPuzzle.new())
	puzzle.add_to_group(&"puzzles")
	hints.advance(0.0)
	hints.advance(100.0)
	assert_eq(hints.rung(), 0)
	hints.advance(100.0)
	assert_eq(hints.rung(), 1, "after 3 minutes: a spoken line, nothing in the notebook yet")
	assert_eq(notebook.entries.size(), 0)
	hints.advance(200.0)
	assert_eq(hints.rung(), 2, "after 6 minutes")
	assert_eq(notebook.entries.size(), 1)
	assert_eq(notebook.entries[0]["text"], "HINT_LOCK_2", "the specific line")
	assert_eq(puzzle.nudged, 0)
	hints.advance(300.0)
	assert_eq(hints.rung(), 3, "after 10 minutes")
	assert_true(notebook.has_note("HINT_LOCK_3"), "the plain answer only now")


func test_the_first_rung_is_spoken_by_a_living_player() -> void:
	add_child_autofree(Notebook.new())
	var dialogue: DialogueDirector = add_child_autofree(DialogueDirector.new())
	var hints: HintDirector = add_child_autofree(HintDirector.new())
	var puzzle: FakePuzzle = add_child_autofree(FakePuzzle.new())
	puzzle.add_to_group(&"puzzles")
	var heard: Array[String] = []
	dialogue.line_played.connect(func(_who: String, text: String, _colour: Color) -> void: heard.append(text))
	hints.advance(0.0)
	hints.advance(181.0)
	assert_eq(heard.size(), 1, "one subtitle")
	assert_eq(heard[0], "HINT_LOCK_1", "a key: every player reads it in their own language")


func test_progress_resets_the_clock() -> void:
	var notebook: Notebook = add_child_autofree(Notebook.new())
	var hints: HintDirector = add_child_autofree(HintDirector.new())
	hints.set_process(false)
	var puzzle: FakePuzzle = add_child_autofree(FakePuzzle.new())
	puzzle.add_to_group(&"puzzles")
	hints.advance(0.0)
	hints.advance(170.0)
	notebook.objective_key = "OBJ_NEW"
	hints.advance(1.0)
	assert_eq(hints.waited, 0.0, "a new objective is progress")
	hints.advance(170.0)
	assert_eq(hints.rung(), 0)
	var item: WorldItem = _item("res://game/items/data/battery.tres", Vector3(0.0, 0.2, -1.0))
	await wait_physics_frames(2)
	_player.inventory.pick_up(item)
	await wait_physics_frames(2)
	hints.advance(1.0)
	assert_eq(hints.waited, 0.0, "a picked-up item is progress")
	hints.advance(170.0)
	var other: FakePuzzle = add_child_autofree(FakePuzzle.new())
	other.puzzle_id = &"other"
	other.add_to_group(&"puzzles")
	hints.advance(1.0)
	other.is_solved = true
	hints.advance(1.0)
	assert_eq(hints.waited, 0.0, "a solved puzzle is progress")
	hints.advance(170.0)
	hints.note_progress()
	assert_eq(hints.waited, 0.0, "a checkpoint calls this")
	assert_eq(notebook.entries.size(), 0, "and no hint was written meanwhile")


func test_a_checkpoint_resets_the_clock() -> void:
	add_child_autofree(Notebook.new())
	var service: CheckpointService = add_child_autofree(CheckpointService.new())
	var hints: HintDirector = add_child_autofree(HintDirector.new())
	hints.advance(0.0)
	hints.advance(100.0)
	service.reached.emit("cp1_0")
	assert_eq(hints.waited, 0.0)


func test_a_dropped_item_picked_up_again_is_no_progress() -> void:
	add_child_autofree(Notebook.new())
	var hints: HintDirector = add_child_autofree(HintDirector.new())
	hints.set_process(false)
	var item: WorldItem = _item("res://game/items/data/battery.tres", Vector3(0.0, 0.2, -1.0))
	await wait_physics_frames(2)
	hints.advance(0.0)
	_player.inventory.pick_up(item)
	await wait_physics_frames(2)
	hints.advance(1.0)
	hints.advance(50.0)
	_player.inventory.model.remove(String(item.get_path()))
	hints.advance(1.0)
	_player.inventory.model.add(String(item.get_path()), false)
	hints.advance(1.0)
	assert_gt(hints.waited, 50.0)


func test_a_puzzle_of_another_objective_is_not_hinted() -> void:
	var notebook: Notebook = add_child_autofree(Notebook.new())
	notebook.objective_key = "OBJ_A"
	var hints: HintDirector = add_child_autofree(HintDirector.new())
	var later: FakePuzzle = add_child_autofree(FakePuzzle.new())
	later.puzzle_id = &"later"
	later.hint_keys = ["HINT_BARN_1", "HINT_BARN_2", "HINT_BARN_3"]
	later.objective_key = "OBJ_B"
	later.add_to_group(&"puzzles")
	hints.advance(0.0)
	hints.advance(700.0)
	assert_eq(hints.rung(), 0, "the team is not at that puzzle yet")
	assert_eq(notebook.entries.size(), 0)


func test_the_third_rung_calls_the_puzzles_own_nudge_and_a_default_exists() -> void:
	var notebook: Notebook = add_child_autofree(Notebook.new())
	var hints: HintDirector = add_child_autofree(HintDirector.new())
	var puzzle: NudgingPuzzle = add_child_autofree(NudgingPuzzle.new())
	puzzle.add_to_group(&"puzzles")
	hints.advance(0.0)
	hints.advance(601.0)
	assert_eq(hints.rung(), 3)
	assert_eq(puzzle.nudged, 1, "the puzzle's own nudge, once")
	var spot: Node3D = add_child_autofree(Node3D.new())
	spot.position = Vector3(3.0, 0.0, 4.0)
	var light: OmniLight3D = HintNudge.flicker_at(spot, spot.global_position)
	assert_not_null(light, "the default nudge makes a light")
	assert_null(HintNudge.spot(add_child_autofree(FakePuzzle.new())), "a puzzle with no place gets only a sound")
	assert_eq(HintNudge.spot(spot), Vector3(3.0, 0.0, 4.0))
	assert_true(notebook.has_note("HINT_LOCK_3"))


func test_every_hint_key_of_the_chapters_has_english_and_russian_text() -> void:
	var keys: PackedStringArray = []
	for tag: String in ["C1_HINT_FIRE", "C2_HINT_KEY", "C2_HINT_RADIO", "C2_HINT_LOCKER", "C3_HINT_FENCE", "C4_HINT_GEN", "C4_HINT_LOFT", "C4_HINT_WINDOW", "C4_HINT_DESK", "C4_HINT_BOX", "C4_HINT_HOIST", "HINT_BARN", "HINT_LOCK"]:
		for rung: int in [1, 2, 3]:
			keys.append("%s_%d" % [tag, rung])
	var old: String = TranslationServer.get_locale()
	for locale: String in ["en", "ru"]:
		TranslationServer.set_locale(locale)
		for key: String in keys:
			assert_ne(TranslationServer.translate(key), key, "%s in %s" % [key, locale])
	TranslationServer.set_locale(old)


func test_a_reload_starts_the_waiting_again() -> void:
	add_child_autofree(Notebook.new())
	var hints: HintDirector = add_child_autofree(HintDirector.new())
	var puzzle: FakePuzzle = add_child_autofree(FakePuzzle.new())
	puzzle.add_to_group(&"puzzles")
	hints.advance(0.0)
	hints.advance(170.0)
	hints.reset()
	hints.advance(0.0)
	hints.advance(170.0)
	assert_eq(hints.rung(), 0)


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
	cracker.throw(Vector3(3.0, 0.3, 3.0), Vector3.ZERO)
	await wait_seconds(1.0)
	assert_eq(cracker.state, WorldItem.State.IN_WORLD, "the fuse is still burning")
	await wait_seconds(1.5)
	assert_eq(cracker.state, WorldItem.State.CONSUMED)
	var found: bool = false
	for i: int in get_signal_emit_count(_noise, "noise_made"):
		if get_signal_parameters(_noise, "noise_made", i)[1] == 35.0:
			found = true
	assert_true(found, "a 35 m bang was heard")


func test_a_fuse_lit_after_the_checkpoint_does_not_go_off_after_the_restore() -> void:
	var cracker: WorldItem = _item("res://game/items/data/firecrackers.tres", Vector3(3.0, 0.3, 3.0))
	await wait_physics_frames(2)
	var snapshot: Dictionary = cracker.get_state()
	watch_signals(_noise)
	cracker.throw(Vector3(5.0, 0.3, 5.0), Vector3.ZERO)
	await wait_seconds(0.5)
	cracker.set_state(snapshot)
	await wait_seconds(2.0)
	assert_eq(cracker.state, WorldItem.State.IN_WORLD, "the restored firecracker is whole")
	for i: int in get_signal_emit_count(_noise, "noise_made"):
		assert_ne(get_signal_parameters(_noise, "noise_made", i)[1], 35.0, "no bang")


func test_a_bottle_smash_is_heard_by_monsters() -> void:
	var bottle: WorldItem = _item("res://game/items/data/bottle.tres", Vector3(2.0, 3.0, 2.0))
	await wait_physics_frames(2)
	watch_signals(_noise)
	bottle.release(Vector3(2.0, 3.0, 2.0), Vector3(0.0, -9.0, 0.0))
	await wait_seconds(1.5)
	assert_signal_emitted(_noise, "noise_made")
