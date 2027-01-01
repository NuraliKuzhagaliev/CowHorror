extends GutTest
## Every item has its own grip: a palm point on the model, a turn in the hand, one hand or two.


func _all_items() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for file: String in DirAccess.get_files_at("res://game/items/data"):
		if file.ends_with(".tres"):
			out.append(load("res://game/items/data/" + file) as ItemData)
	return out


func _bounds(data: ItemData) -> AABB:
	var model: Node3D = data.model.instantiate() as Node3D
	var bounds: AABB = ItemGrip.bounds_of(model)
	model.free()
	return bounds


func test_every_item_has_a_grip_with_the_palm_on_its_model() -> void:
	var items: Array[ItemData] = _all_items()
	assert_gt(items.size(), 30)
	for data: ItemData in items:
		var kind: StringName = ItemGrip.kind_of(data)
		var bounds: AABB = _bounds(data)
		var grip: ItemGrip = ItemGrip.make(kind, bounds)
		assert_true(bounds.grow(0.005).has_point(grip.palm), "%s palm on the model" % kind)
		if grip.two_handed():
			assert_true(grip.palm_left.is_finite(), "%s has a place for the left hand" % kind)
			assert_true(bounds.grow(0.005).has_point(grip.palm_left), "%s left palm on the model" % kind)


func test_heavy_things_are_hung_or_hugged_never_held_up_to_the_eyes() -> void:
	for data: ItemData in _all_items():
		if not data.is_heavy:
			continue
		var grip: ItemGrip = ItemGrip.make(ItemGrip.kind_of(data), _bounds(data))
		assert_false(grip.in_view(), "%s is carried low" % ItemGrip.kind_of(data))


func test_the_grips_differ_by_item() -> void:
	var seen: Dictionary[String, StringName] = {}
	for kind: StringName in [&"bottle", &"flashlight", &"phone", &"walkie_talkie", &"camcorder", &"canister"]:
		var data: ItemData = load("res://game/items/data/%s.tres" % kind) as ItemData
		var grip: ItemGrip = ItemGrip.make(kind, _bounds(data))
		var key: String = "%s|%s|%s|%d" % [grip.hold, grip.turn, grip.palm, grip.style]
		assert_false(seen.has(key), "%s holds like %s" % [kind, seen.get(key, &"")])
		seen[key] = kind
	assert_true(ItemGrip.make(&"flare_pistol", _bounds(load("res://game/items/data/flare_pistol.tres") as ItemData)).aims, "the pistol points where the eyes look")


func test_small_flat_things_are_held_face_up_towards_the_eyes() -> void:
	var key: ItemData = load("res://game/items/data/desk_key.tres") as ItemData
	var grip: ItemGrip = ItemGrip.make(ItemGrip.kind_of(key), _bounds(key))
	assert_gt(grip.turn.get_euler(EULER_ORDER_YXZ).x, deg_to_rad(30.0))


func test_the_kind_is_the_data_file_name() -> void:
	assert_eq(ItemGrip.kind_of(load("res://game/items/data/bottle.tres") as ItemData), &"bottle")
	assert_eq(ItemGrip.kind_of(null), &"")


func _grip(kind: String) -> ItemGrip:
	var data: ItemData = load("res://game/items/data/%s.tres" % kind) as ItemData
	return ItemGrip.make(ItemGrip.kind_of(data), _bounds(data))


func test_the_fingers_close_the_way_the_shape_asks() -> void:
	assert_eq(_grip("bottle").fingers, ItemGrip.Fingers.FIST, "a bottle in a fist")
	assert_eq(_grip("flashlight").fingers, ItemGrip.Fingers.FIST, "a torch in a fist")
	assert_eq(_grip("phone").fingers, ItemGrip.Fingers.FIST, "a phone stands upright in the fist, its lamp free")
	assert_eq(_grip("note").fingers, ItemGrip.Fingers.FLAT, "a note lies on the palm")
	assert_eq(_grip("canister").fingers, ItemGrip.Fingers.HOOK, "a canister hangs from hooked fingers")


## Every item that is carried has a hand worked out on its real model, for each hand that holds it.
func test_every_item_has_a_baked_hand() -> void:
	for data: ItemData in _all_items():
		if data.is_lore:
			# Looked over where it lies, never carried.
			continue
		var kind: StringName = ItemGrip.kind_of(data)
		var grip: ItemGrip = ItemGrip.make(kind, _bounds(data))
		for side: int in ([0, 1] if grip.two_handed() else [1]):
			var hand: HandGrip = HandGrip.of(kind, side)
			assert_not_null(hand, "%s side %d: run tools/hands/bake_grips.tscn" % [kind, side])
			if hand == null:
				continue
			assert_eq(hand.shape.size(), HandRig.COUNT)
			assert_almost_eq(hand.normal.dot(hand.thumb), 0.0, 0.01, "%s: the thumb lies across the palm" % kind)
			for angle: float in hand.shape:
				assert_between(angle, deg_to_rad(-40.0), deg_to_rad(125.0), "%s: no joint bends the wrong way" % kind)


func test_bars_rims_and_grips_have_baked_hands() -> void:
	for thing: StringName in [DoorHandle.LEVEL_BAR, DoorHandle.UPRIGHT_BAR, RideMarkers.BAR, RideMarkers.RIM]:
		for side: int in 2:
			assert_not_null(HandGrip.of(thing, side), "%s side %d" % [thing, side])


## The palm touches the thing itself, not the air next to it.
func test_the_palm_lies_on_the_item() -> void:
	for data: ItemData in _all_items():
		var kind: StringName = ItemGrip.kind_of(data)
		var lift: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0.0, data.model_lift(), 0.0))
		var grip: ItemGrip = ItemGrip.make(kind, lift * _bounds(data))
		var hand: HandGrip = grip.hand_grip(RigMeasure.RIGHT)
		# What is pinched is between the finger tips, the palm behind it.
		var most: float = 0.06 if grip.fingers == ItemGrip.Fingers.PINCH else 0.045
		assert_lt(grip.surface_distance(hand.contact), most, "%s: the palm is at its box" % kind)


func test_a_fist_closes_more_than_a_flat_hand() -> void:
	assert_gt(_closed("flashlight"), _closed("note") + deg_to_rad(40.0))


## How far the four fingers are closed on average (radians over the three joints of each).
func _closed(kind: String) -> float:
	var shape: PackedFloat32Array = _grip(kind).hand_grip(RigMeasure.RIGHT).shape
	var sum: float = 0.0
	for joint: int in range(3, HandRig.THUMB_SWING):
		sum += shape[joint]
	return sum / 4.0


## The owner's picture: the can beside an open hand, the thumb standing up behind it.
func test_the_thumb_goes_round_what_is_drunk_and_thrown() -> void:
	for kind: String in ["soda", "water", "bottle", "dog_food", "energy_drink"]:
		var shape: PackedFloat32Array = _grip(kind).hand_grip(RigMeasure.RIGHT).shape
		assert_gt(shape[0], 0.0, "%s: the thumb is over the near side, not open beside it" % kind)


func test_a_fist_comes_from_the_hands_own_side() -> void:
	var grip: ItemGrip = _grip("bottle")
	var right: Array[Vector3] = grip.hand_axes(RigMeasure.RIGHT)
	var left: Array[Vector3] = grip.hand_axes(RigMeasure.LEFT)
	assert_lt(right[0].x, -0.5, "the right palm pushes left, from the right side")
	assert_gt(left[0].x, 0.5, "the left palm pushes right")
	assert_gt(right[1].y, 0.5, "the thumb is at the top of an upright bottle")


func test_a_handle_is_held_where_the_table_says() -> void:
	for kind: String in ["canister", "canister_empty", "ladder"]:
		var grip: ItemGrip = _grip(kind)
		assert_eq(grip.style, ItemGrip.Style.HANG, "%s hangs from the hand" % kind)
		assert_eq(grip.contact(grip.palm, Vector3.LEFT), grip.palm, "%s: the hand closes on its handle, not its side" % kind)


func test_the_surface_distance_is_signed() -> void:
	var grip: ItemGrip = _grip("battery")
	var centre: Vector3 = grip.bounds.get_center()
	var half: Vector3 = grip.bounds.size / 2.0
	assert_lt(grip.surface_distance(centre), 0.0, "inside is negative")
	assert_almost_eq(grip.surface_distance(centre + Vector3(half.x + 0.02, 0.0, 0.0)), 0.02, 0.0001, "outside is the gap")
	assert_almost_eq(grip.surface_distance(centre + Vector3(half.x - 0.01, 0.0, 0.0)), -0.01, 0.0001, "just inside is the depth")
