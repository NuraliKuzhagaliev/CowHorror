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


func _grip(kind: String) -> ItemGrip:
	var data: ItemData = load("res://game/items/data/%s.tres" % kind) as ItemData
	return ItemGrip.make(ItemGrip.kind_of(data), _bounds(data))


func test_the_fingers_close_the_way_the_shape_asks() -> void:
	assert_eq(_grip("bottle").fingers, ItemGrip.Fingers.FIST, "a bottle in a fist")
	assert_eq(_grip("flashlight").fingers, ItemGrip.Fingers.FIST, "a torch in a fist")
	assert_eq(_grip("phone").fingers, ItemGrip.Fingers.FLAT, "a phone lies on the palm")
	assert_eq(_grip("note").fingers, ItemGrip.Fingers.FLAT, "a note lies on the palm")
	assert_eq(_grip("canister").fingers, ItemGrip.Fingers.HOOK, "a canister hangs from hooked fingers")
	var fist: Vector2 = _grip("bottle").curl()
	var flat: Vector2 = _grip("phone").curl()
	assert_gt(fist.x, flat.x + deg_to_rad(30.0), "a fist closes much more than a flat hand")


## The palm touches the thing's surface on the palm's side, a skin away, not its middle.
func test_the_palm_touches_the_surface_on_its_own_side() -> void:
	for kind: String in ["bottle", "flashlight", "phone", "walkie_talkie", "battery", "matches"]:
		var grip: ItemGrip = _grip(kind)
		var view: Basis = Basis.IDENTITY
		var axes: Array[Vector3] = grip.hand_axes(RigMeasure.RIGHT, grip.turn, view)
		var normal: Vector3 = grip.turn.inverse() * axes[0]
		assert_almost_eq(axes[0].dot(axes[1]), 0.0, 0.001, "%s: the thumb lies across the palm" % kind)
		var touch: Vector3 = grip.contact(grip.palm, normal)
		var surface: Vector3 = touch + normal * ItemGrip.SKIN
		var gap: float = (surface - surface.clamp(grip.bounds.position, grip.bounds.end)).length()
		assert_lt(gap, 0.002, "%s: a skin away from its box" % kind)
		assert_lt((touch - grip.bounds.get_center()).dot(normal), 0.0, "%s: on the palm's side of the middle" % kind)


func test_a_fist_comes_from_the_hands_own_side() -> void:
	var grip: ItemGrip = _grip("bottle")
	var right: Array[Vector3] = grip.hand_axes(RigMeasure.RIGHT, grip.turn, Basis.IDENTITY)
	var left: Array[Vector3] = grip.hand_axes(RigMeasure.LEFT, grip.turn, Basis.IDENTITY)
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
