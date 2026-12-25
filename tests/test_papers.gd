extends GutTest
## The newspapers and the farmer's diary (Papers, Diary, PaperReader): what lies on the maps, what is the whole team's,
## and that reading never holds anybody.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")
const FARM_PAPERS: int = 2 + 1 + Diary.SHEETS

var _level: Node3D
var _papers: Papers
var _reader: PaperReader
var _player: Player


func before_each() -> void:
	add_child_autofree(Notebook.new())
	_level = add_child_autofree(Node3D.new()) as Node3D
	for id: String in ["news_01", "diary_book", "diary_03", "diary_09"]:
		var mark: Marker3D = Marker3D.new()
		mark.name = "paper_" + id
		_level.add_child(mark)
	_papers = Papers.create(_level, _level)
	_reader = add_child_autofree(PaperReader.new()) as PaperReader
	_player = add_child_autofree(PLAYER.instantiate()) as Player
	_player.set_physics_process(false)


func _press(id: String) -> void:
	for node: Node in _papers.sheets[id].get_children():
		if node is Interactable:
			(node as Interactable).interacted.emit(_player)


func test_every_mark_of_the_maps_has_its_paper() -> void:
	var farm: Node3D = autofree(FarmsteadKit.MODEL.instantiate()) as Node3D
	var ids: Array[String] = []
	for node: Node in farm.find_children(Papers.PREFIX + "*", "Node3D", true, false):
		if not node is MeshInstance3D:
			ids.append(String(node.name).trim_prefix(Papers.PREFIX))
	assert_eq(ids.size(), FARM_PAPERS)
	for id: String in ids + ["news_01", "news_02", "news_03", "news_04"] as Array[String]:
		var look: Node3D = PaperMesh.of(id)
		assert_not_null(look, id)
		if look != null:
			look.free()


func test_all_words_are_translated() -> void:
	for locale: String in ["en", "ru"]:
		var words: Translation = load("res://localization/n2.%s.translation" % locale) as Translation
		for number: int in range(1, Diary.SHEETS + 1):
			for key: String in [Diary.top_key(number), Diary.bottom_key(number)]:
				assert_ne(String(words.get_message(key)), "", "%s %s" % [locale, key])
		for number: int in range(1, 7):
			assert_ne(String(words.get_message("PAPER_NEWS_%02d" % number)), "", locale)


func test_a_newspaper_stays_and_has_two_sides() -> void:
	_press("news_01")
	assert_true(PaperReader.is_open())
	assert_true(_papers.sheets["news_01"].visible)
	_reader.turn(1)
	assert_eq(_reader.spread, 1)
	_reader.turn(1)
	assert_eq(_reader.spread, 0)


func test_a_half_is_the_teams_and_goes_into_its_page() -> void:
	_press("diary_03")
	assert_eq(_reader.mode, PaperReader.Mode.SHEET, "without the book it is a loose half")
	assert_eq(Diary.found(), [3] as Array[int])
	assert_false(_papers.sheets["diary_03"].visible)
	assert_eq(_papers.sheets["diary_03"].collision_layer, 0)
	_press("diary_book")
	assert_eq(_reader.mode, PaperReader.Mode.DIARY)
	assert_eq(_reader.spread, -1, "its cover first")
	_press("diary_09")
	assert_eq(_reader.pages(), [9, 10] as Array[int])
	assert_eq(Notebook.current.entries.size(), 1, "one page of the notebook")


func test_a_checkpoint_brings_a_half_back_to_its_place() -> void:
	var before: Dictionary = Notebook.current.snapshot()
	_press("diary_03")
	Notebook.current.restore(before)
	assert_true(Diary.is_empty())
	assert_true(_papers.sheets["diary_03"].visible)


func test_the_second_part_waits_for_the_ways_under_the_ground() -> void:
	_papers.is_below_open = false
	assert_false(_papers.sheets["diary_09"].visible)
	assert_true(_papers.sheets["diary_03"].visible)
	_press("diary_09")
	assert_true(Diary.found().is_empty())
	_papers.is_below_open = true
	assert_true(_papers.sheets["diary_09"].visible)


func test_nobody_takes_a_half_from_afar() -> void:
	_player.global_position = Vector3(9.0, 0.0, 0.0)
	_press("diary_03")
	assert_true(Diary.found().is_empty())


func test_bad_numbers_are_refused() -> void:
	assert_false(Diary.find_sheet(0))
	assert_false(Diary.find_sheet(Diary.SHEETS + 1))
	assert_true(Diary.find_sheet(1))
	assert_false(Diary.find_sheet(1))


func test_print_says_what_is_missing() -> void:
	Diary.find_book()
	Diary.find_sheet(4)
	PaperReader.open(_player, "diary_04")
	assert_string_contains(_reader.printed(), tr("PAPER_DIARY_04_BOTTOM"))
	assert_string_contains(_reader.printed(), tr("PAPER_TORN_OFF"))


func test_a_step_a_blow_or_a_hunter_puts_it_away() -> void:
	_press("news_01")
	_reader._process(0.1)
	Input.action_press(&"move_forward")
	_reader._process(0.1)
	Input.action_release(&"move_forward")
	assert_false(PaperReader.is_open(), "a step")
	_press("news_01")
	_player.input_locked = true
	_reader._process(0.1)
	_player.input_locked = false
	assert_false(PaperReader.is_open(), "taken away")
	_press("news_01")
	var hunter: Hunter = add_child_autofree(Hunter.new()) as Hunter
	hunter.add_to_group(&"monsters")
	_reader._process(0.1)
	assert_false(PaperReader.is_open(), "a hunter")
	_press("news_01")
	assert_false(PaperReader.is_open(), "and it does not open while hunted")


class Hunter:
	extends Node3D

	func is_hunting() -> bool:
		return true
