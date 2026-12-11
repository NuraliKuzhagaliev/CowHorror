extends GutTest
## Notebook entries and the rules of barks.

const PLAYER: PackedScene = preload("res://game/player/player.tscn")


func test_a_note_shows_its_code() -> void:
	var entry: Dictionary = {"title": "DOC_SANDBOX_NOTE_TITLE", "text": "DOC_SANDBOX_NOTE", "codes": {"code": "4321"}}
	assert_string_contains(Notebook.render(entry), "4321")
	assert_false(Notebook.render(entry).contains("{code}"))


func test_reading_a_note_keeps_it_once() -> void:
	var book: Notebook = add_child_autofree(Notebook.new())
	var player: Player = PLAYER.instantiate()
	player.name = "1"
	add_child_autofree(player)
	watch_signals(book)
	book.read_note(player, "DOC_SANDBOX_NOTE_TITLE", "DOC_SANDBOX_NOTE", {"code": "1111"})
	book.read_note(player, "DOC_SANDBOX_NOTE_TITLE", "DOC_SANDBOX_NOTE", {"code": "1111"})
	assert_eq(book.entries.size(), 1)
	assert_signal_emit_count(book, "reader_requested", 2)


func test_barks_are_rate_limited() -> void:
	var limiter: BarkLimiter = BarkLimiter.new()
	assert_true(limiter.try(0, 100.0))
	assert_false(limiter.try(1, 101.0), "the team waits 3 s")
	assert_true(limiter.try(1, 103.5))
	assert_false(limiter.try(0, 106.0), "the same character waits 8 s")
	assert_true(limiter.try(0, 111.0))


func test_a_line_id_finds_the_variant_that_exists() -> void:
	assert_eq(DialogueDirector.resolve("BARK_SANDBOX_TEST", 0, true), "BARK_SANDBOX_TEST_TIM")
	assert_eq(DialogueDirector.resolve("BARK_SANDBOX_TEST", 3, false), "BARK_SANDBOX_TEST_KIR")
	assert_eq(DialogueDirector.resolve("BARK_NOTHING_HERE", 0, true), "")


func test_a_bark_is_said_by_someone_near() -> void:
	var director: DialogueDirector = add_child_autofree(DialogueDirector.new())
	var player: Player = PLAYER.instantiate()
	player.name = "1"
	add_child_autofree(player)
	watch_signals(director)
	director.bark("BARK_SANDBOX_TEST", player)
	assert_signal_emitted(director, "line_played")
	director.bark("BARK_SANDBOX_TEST", player)
	assert_signal_emit_count(director, "line_played", 1)
