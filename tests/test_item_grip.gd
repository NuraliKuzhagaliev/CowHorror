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
	for kind: StringName in [&"bottle", &"flashlight", &"shotgun", &"phone", &"walkie_talkie", &"camcorder", &"canister"]:
		var data: ItemData = load("res://game/items/data/%s.tres" % kind) as ItemData
		var grip: ItemGrip = ItemGrip.make(kind, _bounds(data))
		var key: String = "%s|%s|%s|%d" % [grip.hold, grip.turn, grip.palm, grip.style]
		assert_false(seen.has(key), "%s holds like %s" % [kind, seen.get(key, &"")])
		seen[key] = kind
	var gun: ItemGrip = ItemGrip.make(&"shotgun", _bounds(load("res://game/items/data/shotgun.tres") as ItemData))
	assert_eq(gun.style, ItemGrip.Style.TWO_HANDS)
	assert_true(gun.aims, "a gun points where the eyes look")


func test_small_flat_things_are_held_face_up_towards_the_eyes() -> void:
	var key: ItemData = load("res://game/items/data/desk_key.tres") as ItemData
	var grip: ItemGrip = ItemGrip.make(ItemGrip.kind_of(key), _bounds(key))
	assert_gt(grip.turn.get_euler(EULER_ORDER_YXZ).x, deg_to_rad(30.0))


func test_the_kind_is_the_data_file_name() -> void:
	assert_eq(ItemGrip.kind_of(load("res://game/items/data/bottle.tres") as ItemData), &"bottle")
	assert_eq(ItemGrip.kind_of(null), &"")
