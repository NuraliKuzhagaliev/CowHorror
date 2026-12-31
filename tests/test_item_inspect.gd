extends GutTest
## Looking a thing over (ItemInspect) and the rim of what can be taken (ItemAura).

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")
const DIR: String = "res://game/items/data/"

var _player: Player


func before_each() -> void:
	var ground: StaticBody3D = add_child_autofree(StaticBody3D.new())
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(20.0, 1.0, 20.0)
	shape.shape = box
	ground.add_child(shape)
	ground.position.y = -0.5
	_player = PLAYER.instantiate()
	_player.name = "1"
	_player.position.y = 0.05
	add_child_autofree(_player)
	await wait_physics_frames(5)


func _item(file_name: String) -> WorldItem:
	var item: WorldItem = ITEM.instantiate()
	item.data = load(DIR + file_name + ".tres") as ItemData
	item.position = Vector3(0.0, 0.3, -1.0)
	add_child_autofree(item)
	return item


func test_a_thing_taken_with_e_comes_before_the_eyes_once() -> void:
	var tape: WorldItem = _item("tape")
	_player.inspect.expect(tape)
	assert_false(_player.inspect.is_open(), "not before the host gave it")
	_player.inventory.pick_up(tape)
	await wait_seconds(0.3)
	assert_true(_player.inspect.is_open(), "once the hand has it")
	assert_true(_player.inspect.shows(tape))
	assert_true(_player.inspect.blocks_interaction())
	_player.inspect.close()
	assert_eq(_player.inventory.held_item(), tape, "it stays in the hand")
	var second: WorldItem = _item("tape")
	_player.inspect.expect(second)
	_player.inventory.pick_up(second)
	await wait_seconds(0.3)
	assert_false(_player.inspect.is_open(), "a second roll of the same tape does not get in the way")


func test_the_label_must_be_turned_to_the_eye_before_it_is_read() -> void:
	var tape: WorldItem = _item("tape")
	_player.inventory.pick_up(tape)
	_player.inspect.open_item(tape)
	assert_false(_player.inspect.is_readable(), "turned away at first")
	_player.look(Vector2(-ItemInspect.FIRST_TURN / (Settings.mouse_sensitivity * Player.MOUSE_RADIANS_PER_PIXEL), 0.0))
	assert_gt(_player.inspect.facing(), 0.95)
	assert_almost_eq(_player.rotation.y, 0.0, 0.001, "the player does not turn with it")
	_player.inspect.press()
	assert_true(_player.inspect.is_reading)
	assert_true(_player.inspect.is_open())
	_player.inspect.press()
	assert_false(_player.inspect.is_open(), "the second press puts it away")


func test_what_is_looked_over_lies_on_the_open_hand_however_it_is_turned() -> void:
	for file_name: String in ["pickup_keys", "wrench", "water"]:
		var item: WorldItem = _item(file_name)
		_player.inventory.pick_up(item)
		await wait_seconds(0.4)
		_player.inspect.open_item(item)
		await wait_seconds(0.6)
		for turn: Vector2 in [Vector2.ZERO, Vector2(1.2, 0.0), Vector2(0.0, 0.9)]:
			_player.inspect.turn(turn)
			await wait_seconds(0.7)
			var pose: InteractionPose = _player.animator.pose_modifier()
			var palm: Vector3 = RigMeasure.shown(pose.get_skeleton()) * pose.rig.to_skeleton(pose.hand_position[RigMeasure.RIGHT])
			var under: Transform3D = _player.inspect.underside(HeldHands.STUDY_PALM.normalized())
			assert_lt(palm.distance_to(under.origin), 0.03, "%s turned %s" % [file_name, turn])
		_player.inspect.close()
		await wait_seconds(0.4)
		item.use_up()


func test_nobody_turns_a_canister_before_the_eyes() -> void:
	var fuel: WorldItem = _item("pickup_fuel")
	_player.inventory.pick_up(fuel)
	_player.inspect.open_item(fuel)
	assert_false(_player.inspect.is_open())


func test_the_first_step_puts_it_away() -> void:
	var tape: WorldItem = _item("tape")
	_player.inventory.pick_up(tape)
	_player.inspect.open_item(tape)
	Input.action_press(&"move_forward")
	await wait_physics_frames(3)
	Input.action_release(&"move_forward")
	assert_false(_player.inspect.is_open())


func test_with_the_hand_full_it_is_looked_over_all_the_same() -> void:
	_player.inventory.pick_up(_item("tape"))
	var water: WorldItem = _item("water")
	_player.inspect.expect(water)
	_player.inventory.pick_up(water)
	await wait_seconds(0.3)
	assert_ne(_player.inventory.held_item(), water)
	assert_true(_player.inspect.shows(water))


func test_a_thing_that_leaves_the_hand_closes_it() -> void:
	var tape: WorldItem = _item("tape")
	_player.inventory.pick_up(tape)
	_player.inspect.open_item(tape)
	tape.use_up()
	await wait_physics_frames(2)
	assert_false(_player.inspect.is_open())


func test_a_note_stays_where_it_lay() -> void:
	var note: WorldItem = _item("note_cashier")
	var use: Interactable = note.get_node(^"Interactable") as Interactable
	assert_true(use.is_local)
	use.interact(_player)
	assert_true(_player.inspect.is_open())
	assert_true(_player.inspect.is_readable(), "a note begins with its face to the reader")
	assert_false(note.visible)
	assert_null(_player.inventory.held_item())
	_player.inspect.close()
	await wait_seconds(ItemInspect.GO_SECONDS + 0.1)
	assert_true(note.visible, "back where it lay")
	assert_eq(note.state, WorldItem.State.IN_WORLD)


func test_every_item_can_be_turned_until_its_label_reads() -> void:
	for file_name: String in ["tape", "bike_pump", "flashlight", "chocolate", "energy_drink", "water", "dog_food", "note_arman", "note_missing"]:
		var item: WorldItem = _item(file_name)
		_player.inspect.open_item(item)
		assert_not_null(_player.inspect._label, file_name)
		var turned: float = ItemInspect.FIRST_TURN_LORE if item.data.is_lore else ItemInspect.FIRST_TURN
		_player.inspect.turn(Vector2(-turned, 0.0))
		assert_gt(_player.inspect.facing(), 0.95, file_name)
		assert_true(_player.inspect.is_readable(), file_name)
		_player.inspect.close()


func test_the_rim_is_on_what_lies_and_not_on_what_is_held() -> void:
	var tape: WorldItem = _item("tape")
	assert_true(ItemAura.has(tape))
	_player.inventory.pick_up(tape)
	assert_false(ItemAura.has(tape))
	tape.release(Vector3(0.0, 1.0, -1.0), Vector3.ZERO)
	assert_true(ItemAura.has(tape))


func test_the_panel_shows_the_words_in_the_language_of_the_game() -> void:
	var panel: InspectPanel = add_child_autofree(InspectPanel.new())
	panel.bind(_player)
	assert_false(panel.visible)
	_player.inspect.open_item(_item("note_cashier"))
	assert_true(panel.visible)
	_player.inspect.press()
	assert_eq((panel.find_child("Text", true, false) as Label).text, tr("ITEM_TEXT_NOTE_CASHIER"))
	_player.inspect.close()
	assert_false(panel.visible)


## A scare while the thing is still on its way to the hand: it must not open before a face a moment later.
func test_what_a_scare_has_put_down_does_not_open_by_itself() -> void:
	var tape: WorldItem = _item("tape")
	_player.inspect.expect(tape)
	_player.inspect.drop_from_eyes()
	_player.inventory.pick_up(tape)
	await wait_seconds(0.4)
	assert_eq(_player.inventory.held_item(), tape)
	assert_false(_player.inspect.is_open())
	_player.inspect.open_item(tape)
	assert_true(_player.inspect.is_open(), "whoever wants to see it still can")
