extends GutTest
## The two hands of a player (docs/UPGRADE_PLAN.md, stage 1): a thing is seen only in the palm, the last wish counts, F is
## the button of a flashlight that stays in the hand, and nothing is used up before the last bite.

const STEP: float = 1.0 / 60.0
const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const ITEM: PackedScene = preload("res://game/items/world_item.tscn")

var _player: Player
var _stage: Node3D


func _stand(character: int = 1) -> void:
	_stage = add_child_autofree(Node3D.new()) as Node3D
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	_stage.add_child(ground)
	_player = PLAYER.instantiate() as Player
	_player.name = "1"
	_player.character = character
	_player.position.y = 0.05
	_stage.add_child(_player)
	await wait_physics_frames(5)


func _item(id: String, at: Vector3 = Vector3(0.1, 1.1, -0.7)) -> WorldItem:
	var item: WorldItem = ITEM.instantiate() as WorldItem
	item.data = load("res://game/items/data/%s.tres" % id) as ItemData
	item.name = "%s%d" % [id.to_pascal_case(), _stage.get_child_count()]
	item.position = at
	_stage.add_child(item)
	item.freeze = true
	return item


func _run(slot: HandSlot, seconds: float) -> void:
	for _tick: int in roundi(seconds / STEP):
		slot.step(STEP)


func test_a_hand_brings_a_thing_in_a_third_of_a_second_and_takes_it_away_sooner() -> void:
	var slot: HandSlot = HandSlot.new()
	slot.wanted = &"flashlight"
	slot.step(STEP)
	assert_eq(slot.thing, &"flashlight")
	_run(slot, 0.32)
	assert_gt(slot.amount, 0.99)
	slot.wanted = null
	_run(slot, 0.12)
	assert_between(slot.amount, 0.02, 0.5, "on its way down")
	assert_eq(slot.thing, &"flashlight", "still in the hand until it is out of sight")
	_run(slot, 0.2)
	assert_null(slot.thing)
	assert_eq(slot.amount, 0.0)


func test_a_wish_that_changes_half_way_turns_the_hand_round_without_a_jump() -> void:
	var slot: HandSlot = HandSlot.new()
	var last: float = 0.0
	for tick: int in 120:
		slot.wanted = &"lighter" if (tick / 5) % 2 == 0 else null
		slot.step(STEP)
		assert_lt(absf(slot.amount - last), 0.25, "tick %d" % tick)
		last = slot.amount
	slot.wanted = &"lighter"
	_run(slot, 0.4)
	assert_eq(slot.amount, 1.0, "the last wish counts")


func test_another_thing_is_changed_only_out_of_sight() -> void:
	var slot: HandSlot = HandSlot.new()
	slot.wanted = &"flashlight"
	_run(slot, 0.4)
	slot.wanted = &"phone"
	var changed_at: float = -1.0
	var seconds: float = 0.0
	while changed_at < 0.0 and seconds < 1.0:
		var before: float = slot.amount
		if slot.step(STEP):
			changed_at = before
		seconds += STEP
	assert_between(changed_at, 0.0, HandSlot.HIDDEN)
	assert_lt(seconds, 0.2, "quickly")
	_run(slot, 0.32)
	assert_eq(slot.thing, &"phone")
	assert_gt(slot.amount, 0.99)


func test_an_open_hand_sinks_empty() -> void:
	var slot: HandSlot = HandSlot.new()
	slot.seize(&"flashlight")
	assert_eq(slot.amount, 1.0)
	slot.let_go()
	slot.wanted = null
	slot.step(STEP)
	assert_null(slot.thing)
	assert_true(slot.is_letting_go)
	assert_gt(slot.amount, 0.5)
	_run(slot, 0.3)
	assert_false(slot.is_letting_go)
	assert_eq(slot.amount, 0.0)


func test_the_way_ends_where_the_thing_is_held_and_begins_out_of_the_owners_picture() -> void:
	var eyes: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.0, 1.6, 0.0))
	var hold: Transform3D = Transform3D(Basis.IDENTITY, eyes * Vector3(-0.2, -0.25, -0.4))
	assert_true(HandPath.on_the_way(hold, eyes, true, RigMeasure.LEFT, 1.0, true).is_equal_approx(hold))
	var start: Vector3 = eyes.affine_inverse() * HandPath.on_the_way(hold, eyes, true, RigMeasure.LEFT, 0.0, true).origin
	assert_lt(start.x, 0.0, "the left hand comes from the left")
	assert_gt(-start.y / -start.z, tan(deg_to_rad(75.0) * 0.5) * 1.2, "under the lower edge")
	var seen: Vector3 = eyes.affine_inverse() * HandPath.on_the_way(hold, eyes, true, RigMeasure.LEFT, 0.0, false).origin
	assert_lt(seen.y, -0.7, "others see it come from the pocket")


func test_pressing_the_key_many_times_moves_nothing_but_the_light() -> void:
	await _stand()
	var torch: WorldItem = _item("flashlight")
	_player.inventory.pick_up(torch)
	await wait_seconds(0.6)
	assert_true(_player.flashlight.is_out, "in the hand at once, dark")
	assert_false(_player.flashlight.is_on)
	assert_null(_player.inventory.held_item(), "the other hand stays free")
	var changes: Array[int] = []
	var was: bool = false
	for press: int in 11:
		_player.flashlight.toggle()
		for _tick: int in 2:
			await wait_physics_frames(1)
			if _player.flashlight.is_on != was:
				was = not was
				changes.append(Engine.get_physics_frames())
			assert_eq(_player.animator.light_amount(ItemCatalog.FLASHLIGHT), 1.0, "the hand stays where it is")
	await wait_seconds(0.3)
	assert_true(_player.flashlight.is_on, "an odd number of presses: lit")
	assert_gt(changes.size(), 1)
	for index: int in range(1, changes.size()):
		assert_gt((changes[index] - changes[index - 1]) * STEP, Flashlight.CLICK_EVERY - 3.0 * STEP, "no faster than three flashes a second")
	_player.flashlight.stow()
	await wait_seconds(0.4)
	assert_eq(_player.animator.light_amount(ItemCatalog.FLASHLIGHT), 0.0)
	assert_false(_player.flashlight.is_on)


func test_the_phone_borrows_the_hand_and_the_light_comes_back() -> void:
	await _stand()
	_player.inventory.pick_up(_item("flashlight"))
	await wait_seconds(0.5)
	_player.flashlight.toggle()
	await wait_seconds(0.2)
	assert_true(_player.flashlight.is_on)
	_player.pocket_light.read(true)
	assert_false(_player.flashlight.is_on, "one light at a time")
	await wait_seconds(0.8)
	assert_eq(_player.pocket_light.lift, 1.0)
	_player.pocket_light.read(false)
	await wait_seconds(0.7)
	assert_true(_player.flashlight.is_on, "lit as before")
	assert_true(_player.animator.torch_in_hand())


func test_something_heavy_takes_the_hand_and_gives_the_flashlight_back_dark() -> void:
	await _stand()
	_player.inventory.pick_up(_item("flashlight"))
	await wait_seconds(0.4)
	_player.flashlight.toggle()
	var battery: WorldItem = _item("pickup_battery", Vector3(0.0, 0.2, -0.8))
	_player.inventory.pick_up(battery)
	await wait_seconds(0.5)
	assert_false(_player.flashlight.is_on)
	assert_false(_player.flashlight.is_out)
	battery.release(Vector3(0.0, 0.3, -1.0), Vector3.ZERO)
	await wait_seconds(0.5)
	assert_true(_player.flashlight.is_out)
	assert_false(_player.flashlight.is_on)


func test_what_is_taken_stays_where_it_lies_until_the_hand_is_there() -> void:
	await _stand()
	var can: WorldItem = _item("energy_drink")
	var lay: Vector3 = can.global_position
	var sync: PlayerSync = _player.get_node(^"Sync") as PlayerSync
	sync.gesture(&"take", lay)
	_player.inventory.pick_up(can)
	await wait_physics_frames(4)
	assert_true(can.visible, "nothing vanishes")
	assert_lt(can.global_position.distance_to(lay), 0.001)
	var skeleton: Skeleton3D = _player.animator.pose_modifier().get_skeleton()
	var pose: InteractionPose = _player.animator.pose_modifier()
	var gaps: Array[float] = []
	var last: Array[Vector3] = [lay]
	var jumps: Array[float] = []
	var measure: Callable = func() -> void:
		var palm: Vector3 = RigMeasure.shown(skeleton) * pose.rig.to_skeleton(pose.hand_position[RigMeasure.RIGHT])
		gaps.append(palm.distance_to(can.global_position))
		jumps.append(can.global_position.distance_to(last[0]))
		last[0] = can.global_position
	skeleton.skeleton_updated.connect(measure)
	await wait_seconds(0.9)
	skeleton.skeleton_updated.disconnect(measure)
	assert_true(can.visible)
	assert_eq(can.draw_amount(), 1.0)
	assert_lt(gaps[-1], 0.1, "in the palm")
	assert_lt(jumps.max(), 0.16, "it comes along, it does not jump")


func test_a_thing_put_down_leaves_the_palm_as_it_was_held() -> void:
	await _stand()
	var can: WorldItem = _item("energy_drink")
	_player.inventory.pick_up(can)
	await wait_seconds(0.6)
	var eyes: Vector3 = _player.view_transform().origin
	# As while walking: whoever stands lays it down (test_put_down.gd).
	(_player.get_node(^"Sync") as PlayerSync).gesture(&"put_down")
	_player.inventory._request_drop.rpc_id(1)
	while can.state == WorldItem.State.HELD:
		await wait_physics_frames(1)
	assert_between(can.global_position.distance_to(eyes), 0.2, 0.9, "from the hand")
	assert_gt(can.angular_velocity.length(), 0.5, "turning a little")
	await wait_seconds(0.3)
	assert_eq(_player.animator.item_amount(can), 0.0)


func test_putting_down_with_an_empty_right_hand_puts_down_the_flashlight() -> void:
	await _stand()
	var torch: WorldItem = _item("flashlight")
	_player.inventory.pick_up(torch)
	await wait_seconds(0.5)
	_player.inventory.put_down()
	await wait_seconds(0.2)
	assert_eq(torch.state, WorldItem.State.IN_WORLD)
	assert_false(_player.flashlight.is_out)


func test_a_meal_that_is_broken_off_costs_nothing() -> void:
	await _stand()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var bar: WorldItem = _item("chocolate")
	_player.inventory.pick_up(bar)
	await wait_seconds(0.6)
	_player.inventory.eat_held()
	assert_true(_player.inventory.is_eating())
	for _tick: int in 20:
		_player.inventory.call(&"_go_on_eating", STEP)
	_player.down_left = 0.5
	_player.inventory.call(&"_go_on_eating", STEP)
	assert_false(_player.inventory.is_eating())
	assert_eq(bar.state, WorldItem.State.HELD, "nothing eaten")
	_player.down_left = 0.0


func test_what_stands_is_drunk_and_what_lies_is_eaten() -> void:
	for id: String in ["water", "energy_drink"]:
		assert_eq(MouthPose.way_of((load("res://game/items/data/%s.tres" % id) as ItemData).size), MouthPose.Way.DRINK, id)
	assert_eq(MouthPose.way_of((load("res://game/items/data/chocolate.tres") as ItemData).size), MouthPose.Way.EAT)
	for way: MouthPose.Way in [MouthPose.Way.EAT, MouthPose.Way.DRINK]:
		assert_lt(MouthPose.DONE[way], 1.5, "short enough for a chase")
		for bite: float in MouthPose.BITES[way]:
			assert_between(bite, MouthPose.UP[way], MouthPose.DONE[way])


func test_the_left_grip_of_every_light_is_the_right_one_in_a_mirror() -> void:
	for kind: StringName in [ItemCatalog.FLASHLIGHT, ItemCatalog.FLASHLIGHT_YELLOW, ItemCatalog.FLASHLIGHT_ARMY, ItemCatalog.LIGHTER, ItemCatalog.PHONE]:
		var right: HandGrip = HandGrip.of(kind, RigMeasure.RIGHT)
		var left: HandGrip = HandGrip.of(kind, RigMeasure.LEFT)
		assert_almost_eq(left.thumb.x, -right.thumb.x, 0.02, "%s: the thumb" % kind)
		assert_almost_eq(left.normal.x, -right.normal.x, 0.02, "%s: the palm" % kind)


func test_the_phones_letters_are_whole_pixels_in_the_usual_windows() -> void:
	for height: float in [720.0, 1080.0, 1440.0, 2160.0]:
		var corners: PackedVector2Array = PhonePose.glass_in(Vector2(height * 16.0 / 9.0, height), PhonePose.angle_for(height))
		var tall: float = corners[3].y - corners[0].y
		assert_almost_eq(fmod(tall / PhoneUi.SIZE.y + 0.5, 1.0), 0.5, 0.01, "%d: %.2f pixels" % [height, tall / PhoneUi.SIZE.y])


func test_the_weak_beam_never_flashes_faster_than_three_times_a_second() -> void:
	await _stand()
	var light: Flashlight = _player.flashlight
	var dips: Array[float] = []
	var was_low: bool = false
	for tick: int in 60 * 60:
		light.set(&"_flicker_time", tick * STEP)
		var is_low: bool = (light.call(&"_flicker") as float) < 0.9
		if is_low and not was_low:
			dips.append(tick * STEP)
		was_low = is_low
	assert_gt(dips.size(), 60, "it does flicker")
	for index: int in range(3, dips.size()):
		assert_gt(dips[index] - dips[index - 3], 0.9, "at %.2f s" % dips[index])


func test_held_things_are_drawn_with_the_games_own_shaders() -> void:
	var code: String = HeldLook.variant_code(PsxMaterial.SHADER.code)
	assert_true(code.contains("Z_CLIP_SCALE = held_near"))
	assert_eq(code.replace(HeldLook.DECLARE, "").replace(HeldLook.IN_VERTEX, ""), PsxMaterial.SHADER.code, "nothing else changes")
	assert_true(HeldLook.variant_code("shader_type spatial;\nvoid fragment() {}\n").contains("void vertex() {"))
