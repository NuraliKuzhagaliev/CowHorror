extends GutTest
## The bottom of the screen shows what is in the hand and how full the backpack is.


func _bar() -> Hotbar:
	var bar: Hotbar = Hotbar.new()
	bar.size = Vector2(800.0, 80.0)
	add_child_autofree(bar)
	return bar


func test_the_hand_and_the_backpack_line_are_shown() -> void:
	var bar: Hotbar = _bar()
	bar.show_hand("Flashlight", false, "[I] Backpack 2/6")
	assert_eq(bar.hand_text(), "Flashlight")
	assert_eq(bar.backpack_text(), "[I] Backpack 2/6")
	bar.show_hand("", false, "")
	assert_eq(bar.hand_text(), "—")


func test_a_heavy_item_shows_wider() -> void:
	var bar: Hotbar = _bar()
	bar.show_hand("Ladder", true, "")
	var heavy: float = (bar.get_node(^"Hand") as Control).size.x
	bar.show_hand("Key", false, "")
	assert_gt(heavy, (bar.get_node(^"Hand") as Control).size.x)
