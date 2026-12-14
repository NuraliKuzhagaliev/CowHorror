extends GutTest
## Every translation key chapter 1 uses must exist with English and Russian text.

const SOURCES: Array[String] = ["res://game/story/n1", "res://levels/n1_station"]
const TABLES: Array[String] = ["res://localization/n1.csv", "res://localization/flow.csv", "res://localization/strings.csv"]


func _scripts(dir: String) -> Array[String]:
	var out: Array[String] = []
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			out.append("%s/%s" % [dir, file])
	return out


func _rows() -> Dictionary:
	var rows: Dictionary = {}
	for path: String in TABLES:
		var file: FileAccess = FileAccess.open(path, FileAccess.READ)
		assert_not_null(file, path)
		if file == null:
			continue
		var header: PackedStringArray = file.get_csv_line()
		var en: int = header.find("en")
		var ru: int = header.find("ru")
		while not file.eof_reached():
			var line: PackedStringArray = file.get_csv_line()
			if line.size() > maxi(en, ru) and line[0] != "":
				rows[line[0]] = [line[en], line[ru]]
	return rows


func test_every_n1_key_in_the_code_has_both_languages() -> void:
	var rows: Dictionary = _rows()
	var pattern: RegEx = RegEx.create_from_string("\"(N1_[A-Z0-9_]+)\"")
	var seen: int = 0
	for dir: String in SOURCES:
		for path: String in _scripts(dir):
			var text: String = FileAccess.get_file_as_string(path)
			for hit: RegExMatch in pattern.search_all(text):
				var key: String = hit.get_string(1)
				seen += 1
				# Group lines are looked up with a _S (solo) or _G (group) suffix by the narrator.
				var variants: Array[String] = [key, key + "_S", key + "_G"]
				var found: int = 0
				for variant: String in variants:
					if not rows.has(variant):
						continue
					found += 1
					var texts: Array = rows[variant]
					assert_ne(String(texts[0]), "", "%s has no English" % variant)
					assert_ne(String(texts[1]), "", "%s has no Russian" % variant)
				assert_gt(found, 0, "%s uses %s but no table has it" % [path, key])
	assert_gt(seen, 40, "the scan found the keys")
