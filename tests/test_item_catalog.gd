extends GutTest
## The items of the script of 2026-12-22 and the ids the locations use for them (ItemCatalog).

const ARTIST_IDS: Array[StringName] = [
	&"tape", &"phone", &"bike_pump", &"flashlight", &"energy", &"bar", &"water", &"dogfood", &"camera",
	&"note_cashier", &"note_missing", &"note_arman", &"backpack", &"kurt",
]


func test_every_item_of_the_artists_list_is_ours() -> void:
	for id: StringName in ARTIST_IDS:
		var data: ItemData = ItemCatalog.data(id)
		assert_not_null(data, id)
		assert_not_null(data.model, id)
		assert_ne(tr(data.name_key), data.name_key, id)
		if ItemCatalog.ALIASES.get(id, id) != ItemCatalog.CAMERA:
			assert_ne(data.text_key, "", id)
			assert_ne(tr(data.text_key), data.text_key, id)


func test_an_id_and_its_alias_are_the_same_item() -> void:
	assert_eq(ItemCatalog.data(&"bar"), ItemCatalog.data(ItemCatalog.BAR))
	assert_eq(ItemCatalog.id_of(ItemCatalog.data(&"camera")), ItemCatalog.CAMERA)


func test_unknown_and_hostile_ids_give_nothing() -> void:
	for id: StringName in [&"", &"nothing_here", &"../secret", &"a/b"]:
		assert_null(ItemCatalog.data(id))


func test_what_the_story_needs_cannot_be_thrown_away() -> void:
	for id: StringName in [ItemCatalog.TAPE, ItemCatalog.BIKE_PUMP]:
		assert_true(ItemCatalog.data(id).is_key, id)
		assert_false(ItemCatalog.data(id).is_throwable, id)


func test_lore_is_only_looked_at() -> void:
	for id: StringName in [&"note_cashier", &"note_missing", &"note_arman", &"backpack"]:
		assert_true(ItemCatalog.data(id).is_lore, id)
	assert_false(ItemCatalog.data(&"tape").is_lore)


## The labels are found by the node the artist put on them.
## The phone has none: it is nobody's goods, its screen is alive.
func test_labels_have_their_anchor() -> void:
	for id: StringName in [&"tape", &"bike_pump", &"flashlight", &"energy", &"bar", &"water", &"dogfood", &"note_arman", &"kurt"]:
		var model: Node = autofree(ItemCatalog.data(id).model.instantiate())
		assert_eq(model.find_children("*_label_anchor", "", true, false).size(), 1, id)
