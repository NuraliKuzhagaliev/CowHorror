class_name ChapterStrings
extends RefCounted
## Checks the text of a chapter: reads the CSV files and finds the translation keys that source
## files name, so that a test can prove every key has an English and a Russian text.

const PREFIXES: Array[String] = ["C1_", "C2_", "PROMPT_", "MSG_", "ITEM_", "OBJ_", "DOC_", "HINT_", "BARK_", "NOTE_", "CHAR_"]
const SUFFIXES: Array[String] = ["_TIM", "_ALI", "_DAN", "_KIR", "_S", "_G"]


## key -> [en, ru] of a CSV file with the header keys,en,ru.
static func read_csv(path: String) -> Dictionary:
	var rows: Dictionary = {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return rows
	file.get_csv_line()
	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() >= 3 and line[0] != "":
			rows[line[0]] = [line[1], line[2]]
	return rows


## True if the key has both texts, or is a line id whose variants (character, solo, group) have them.
static func is_defined(key: String, rows: Dictionary) -> bool:
	if rows.has(key):
		return _has_text(rows[key] as Array)
	var found: bool = false
	for suffix: String in SUFFIXES:
		if rows.has(key + suffix):
			found = true
			if not _has_text(rows[key + suffix] as Array):
				return false
	return found


static func _has_text(row: Array) -> bool:
	return String(row[0]).strip_edges() != "" and String(row[1]).strip_edges() != ""


## Every quoted upper-case key with a known prefix in the .gd files under the folders.
static func keys_used(folders: Array[String]) -> Array[String]:
	var pattern: RegEx = RegEx.new()
	pattern.compile("\"((?:%s)[A-Z0-9_]+)\"" % "|".join(PREFIXES))
	var found: Dictionary[String, bool] = {}
	for folder: String in folders:
		for file_name: String in _gd_files(folder):
			var text: String = FileAccess.get_file_as_string(file_name)
			for hit: RegExMatch in pattern.search_all(text):
				found[hit.get_string(1)] = true
	var keys: Array[String] = []
	keys.assign(found.keys())
	keys.sort()
	return keys


static func _gd_files(folder: String) -> Array[String]:
	var files: Array[String] = []
	for entry: String in DirAccess.get_files_at(folder):
		if entry.ends_with(".gd"):
			files.append(folder.path_join(entry))
	for sub: String in DirAccess.get_directories_at(folder):
		files.append_array(_gd_files(folder.path_join(sub)))
	return files
