extends GutTest
## Every translation key chapter 3 uses exists in n3.csv (or the shared files) with English and Russian text.

const SOURCES: Array[String] = [
	"res://game/story/n3/n3_rules.gd", "res://game/story/n3/n3_story.gd", "res://game/story/n3/n3_attack.gd",
	"res://game/story/n3/n3_scenes.gd", "res://game/story/n3/n3_village.gd", "res://game/story/n3/n3_post.gd",
	"res://game/story/n3/n3_officer.gd", "res://levels/n3_village/n3_village.gd",
]
const SHARED_CSVS: Array[String] = ["res://localization/n3.csv", "res://localization/flow.csv", "res://localization/strings.csv"]


func _csv_keys() -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for path: String in SHARED_CSVS:
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		file.get_csv_line()
		while not file.eof_reached():
			var row: PackedStringArray = file.get_csv_line()
			if row.size() >= 3:
				found[row[0]] = not row[1].is_empty() and not row[2].is_empty()
	return found


func test_every_key_in_the_code_has_english_and_russian_text() -> void:
	var keys: Dictionary[String, bool] = _csv_keys()
	var pattern: RegEx = RegEx.create_from_string("\"((?:N3|MSG|PROMPT|NOTE)_[A-Z0-9_]+)\"")
	var checked: int = 0
	for path: String in SOURCES:
		for hit: RegExMatch in pattern.search_all(FileAccess.get_file_as_string(path)):
			var key: String = hit.get_string(1)
			var variants: Array[String] = [key, key + "_S", key + "_G", key + "_TIM", key + "_ALI", key + "_DAN", key + "_KIR"]
			var ok: bool = false
			for variant: String in variants:
				ok = ok or keys.get(variant, false)
			assert_true(ok, "%s: no text for %s" % [path, key])
			checked += 1
	assert_gt(checked, 30, "the scan found the keys")


func test_bark_and_group_lines_exist_for_solo_group_and_every_character() -> void:
	var keys: Dictionary[String, bool] = _csv_keys()
	for base: String in ["N3_GRP_001", "N3_GRP_002", "N3_GRP_010"]:
		assert_true(keys.get(base + "_S", false) and keys.get(base + "_G", false), base)
	for base: String in ["N3_BARK_FUEL_OK", "N3_HINT_FUEL_1"]:
		for suffix: String in DialogueDirector.SUFFIXES:
			assert_true(keys.get(base + suffix, false), base + suffix)
