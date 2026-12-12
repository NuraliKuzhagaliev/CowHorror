extends GutTest
## The item bar shows what is carried and which slot is chosen.


func _bar() -> Hotbar:
	var bar: Hotbar = Hotbar.new()
	bar.size = Vector2(800.0, 80.0)
	add_child_autofree(bar)
	return bar


func test_names_and_the_chosen_slot_are_shown() -> void:
	var bar: Hotbar = _bar()
	bar.show_slots(PackedStringArray(["Flashlight", "", "Key", ""]), 2, "")
	assert_eq(bar.chosen_slot(), 2)
	assert_true(bar.is_lifted(2))
	assert_false(bar.is_lifted(0))
	assert_string_contains((bar.get_child(0) as PanelContainer).get_child(0).text, "Flashlight")
	assert_string_contains((bar.get_child(1) as PanelContainer).get_child(0).text, "—")


func test_a_heavy_item_replaces_the_four_slots() -> void:
	var bar: Hotbar = _bar()
	bar.show_slots(PackedStringArray(["", "", "", ""]), 0, "Ladder")
	assert_true(bar.get_child(0).visible)
	assert_false(bar.get_child(1).visible)
	assert_string_contains((bar.get_child(0) as PanelContainer).get_child(0).text, "Ladder")
	bar.show_slots(PackedStringArray(["", "", "", ""]), 1, "")
	assert_true(bar.get_child(1).visible)
