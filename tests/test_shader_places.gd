extends GutTest
## Values that belong to one mesh (`instance uniform`) are kept in numbered places, counted by their order in the shader. A mesh with two
## materials (its own and an overlay) has the places of both: two values in one place are read as one another. The rim of a thing in the
## crosshair once stood where the angle of view of a held thing is, and the water of a bottle that was put down filled half the picture.

const GLOW: String = "res://game/items/item_glow.gdshader"
## What the game itself may put on one mesh besides: the held thing and the own body (HeldLook, OwnBodyLook).
const COUNTED: int = 8


func test_the_rim_has_a_place_of_its_own() -> void:
	var code: String = FileAccess.get_file_as_string(GLOW)
	var found: RegExMatch = RegEx.create_from_string("instance uniform[^;]*focus[^;]*instance_index\\((\\d+)\\)").search(code)
	assert_not_null(found, "counted by order it would be the first")
	if found == null:
		return
	var place: int = found.get_string(1).to_int()
	assert_gt(place, COUNTED)
	assert_lt(place, 16, "there are sixteen")
	for declared: String in [HeldLook.DECLARE, OwnBodyLook.DECLARE] as Array[String]:
		assert_lte(declared.count("instance uniform"), COUNTED)
