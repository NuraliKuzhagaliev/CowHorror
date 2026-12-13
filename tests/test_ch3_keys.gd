extends GutTest
## Every translation key chapter 3 code refers to exists with an English and a Russian text, and
## nothing in the chapter's code is a hard-coded player-facing sentence.

const SOURCES: Array[String] = ["res://game/ch3", "res://levels/ch3_hunt"]
const TABLES: Array[String] = ["res://localization/strings.csv", "res://localization/ch3.csv"]
## Barks resolve base + _G / _S (+ a character suffix) and fall back to the base key.
const BARK_SUFFIXES: Array[String] = ["_G", "_S", "_TIM", "_ALI", "_DAN", "_KIR"]


func _table() -> Dictionary:
	var rows: Dictionary = {}
	for path: String in TABLES:
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		assert_not_null(file, path)
		file.get_csv_line()
		while not file.eof_reached():
			var line: PackedStringArray = file.get_csv_line()
			if line.size() >= 3 and not line[0].is_empty():
				rows[line[0]] = {"en": line[1], "ru": line[2]}
	return rows


func _scripts(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	for file_name: String in DirAccess.get_files_at(dir_path):
		if file_name.ends_with(".gd"):
			found.append(dir_path.path_join(file_name))
	return found


func _keys_in(path: String) -> Array[String]:
	var regex: RegEx = RegEx.new()
	regex.compile("\"([A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+)\"")
	var keys: Array[String] = []
	for hit: RegExMatch in regex.search_all(FileAccess.get_file_as_string(path)):
		keys.append(hit.get_string(1))
	return keys


func _has_text(rows: Dictionary, key: String) -> bool:
	if rows.has(key):
		return not String(rows[key]["en"]).is_empty() and not String(rows[key]["ru"]).is_empty()
	return false


func test_every_referenced_key_has_english_and_russian_text() -> void:
	var rows: Dictionary = _table()
	var checked: int = 0
	for dir_path: String in SOURCES:
		for path: String in _scripts(dir_path):
			for key: String in _keys_in(path):
				var found: bool = _has_text(rows, key)
				if not found:
					# A bark base: some suffixed variant must exist.
					for suffix: String in BARK_SUFFIXES:
						found = found or _has_text(rows, key + suffix)
				assert_true(found, "%s uses the key %s" % [path, key])
				checked += 1
	assert_gt(checked, 25, "the scan really found the keys")


func test_the_chapter_file_keys_all_carry_the_prefix_and_both_languages() -> void:
	var file: FileAccess = FileAccess.open("res://localization/ch3.csv", FileAccess.READ)
	file.get_csv_line()
	var count: int = 0
	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() < 3 or line[0].is_empty():
			continue
		count += 1
		assert_true(line[0].begins_with("C3_"), line[0])
		assert_false(line[1].strip_edges().is_empty(), line[0] + " en")
		assert_false(line[2].strip_edges().is_empty(), line[0] + " ru")
	assert_gt(count, 25)


func test_no_player_facing_literal_is_passed_to_the_ui() -> void:
	var regex: RegEx = RegEx.new()
	regex.compile("(show_message|set_objective|bark|prompt_key\\s*=)\\(?\\s*\"[^\"]*[a-z ]{4,}[^\"]*\"")
	for dir_path: String in SOURCES:
		for path: String in _scripts(dir_path):
			var text: String = FileAccess.get_file_as_string(path)
			assert_null(regex.search(text), "%s passes a literal text" % path)
